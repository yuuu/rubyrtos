# frozen_string_literal: true

# Checks a console log of the demo in app/.
class ConsoleLog
  LINE = /^(prod|cons) (\d+) at=(\d+) hog=(\d+) sw=\d+\r?$/
  # The worst values since boot, in microseconds, and the ticks lost.
  TIMING = /^time prod=(\d+) cons=(\d+) irqoff=(\d+) lost=(\d+)\r?$/
  GC = /^gc runs=(\d+) strings=\d+ broken=(\d+)\r?$/
  BUTTON = /^button (\d+) wake=(\d+)\r?$/
  PERIOD = 10
  PRESSES = 1000 # ticks between the presses the demo simulates
  FIRST_PRESS = 500
  MIN_PERIODS = 200 # enough for a timing report
  MAX_LATE = 500 # microseconds

  # +button+: false for QEMU, which has no GPIO.
  def self.check(path, button: true)
    log = new(File.binread(path), button:)
    puts log.summary
    abort "FAIL: #{log.errors.join('; ')}" if log.errors.any?
    puts 'PASS'
  end

  def initialize(bytes, button: true)
    @text = bytes.dup.force_encoding('UTF-8').scrub
    rows = @text.scan(LINE)
    @prod = wakes(rows, 'prod')
    @cons = wakes(rows, 'cons')
    @hog = rows.map { |row| row[3].to_i }
    *@late, @irq_off, @lost = numbers(TIMING).last
    @gc = numbers(GC)
    @button = button
  end

  def summary
    ["#{@prod.size} periods, #{@prod.count { |due, at| due == at }} on the exact tick, worst #{worst} tick(s) late",
     "worst wake-up of prod and cons #{@late.inspect} us",
     "interrupts off #{@irq_off.inspect} us, #{@lost.inspect} tick(s) lost",
     "hog #{@hog.last.inspect}, #{@gc.last&.first.inspect} collections",
     button_summary].join("\n")
  end

  def errors = @errors ||= boot_errors + (enough? ? task_errors : ["only #{@prod.size} producer lines"])

  private

  def button_summary
    return 'button not checked' unless @button

    "#{presses.size} button presses, worst wake-up #{presses.last&.last.inspect} us"
  end

  # [number, worst wake-up so far] of each press
  def presses = @presses ||= numbers(BUTTON)

  def numbers(pattern) = @text.scan(pattern).map { |row| row.map(&:to_i) }

  # { due tick => actual tick } of a task
  def wakes(rows, name)
    rows.select { |row| row[0] == name }.to_h { |row| [row[1].to_i, row[2].to_i] }
  end

  def enough? = @prod.size >= MIN_PERIODS

  def worst = [@prod, @cons].flat_map { |task| task.map { |due, at| at - due } }.max || '-'

  def boot_errors
    boots = @text.scan('rubyrtos: boot').size
    errors = []
    errors << "panic: #{@text[@text.index('PANIC'), 80].chomp}" if @text.include?('PANIC')
    errors << 'log lines were dropped' if @text.include?('DROPPED')
    errors << "#{boots} boots seen, expected 1" if boots != 1
    errors
  end

  def period_errors
    due = @prod.keys.sort
    errors = []
    errors << 'a producer period is missing' if due != PERIOD.step(due.last, PERIOD).to_a
    errors << 'the consumer missed a post' if (due[0...-1] - @cons.keys).any?
    errors
  end

  def timing_errors
    return ['no timing report'] if @late.empty?

    errors = []
    errors << "a task woke #{@late.max} us late" if @late.max >= MAX_LATE
    errors << "#{@lost} ticks were lost" if @lost.positive?
    errors
  end

  def gc_errors
    return ['fewer than two garbage collector reports'] if @gc.size < 2

    errors = []
    errors << 'the garbage collector did not keep running' if @gc.last.first <= @gc.first.first
    errors << "#{@gc.last.last} strings were broken" if @gc.last.last.positive?
    errors
  end

  def button_errors
    return [] unless @button

    # The last press may come too late for the log. More presses than that mean
    # that the button's bouncing was counted.
    expected = (@prod.keys.max - FIRST_PRESS) / PRESSES
    errors = []
    unless presses.size.between?(expected, expected + 1)
      errors << "#{presses.size} button presses, expected #{expected} or #{expected + 1}"
    end
    errors << 'the button task woke late' if presses.any? { |_, wake| wake >= MAX_LATE }
    errors
  end

  def task_errors
    errors = period_errors + timing_errors + gc_errors + button_errors
    errors << "a task woke #{worst} ticks late" if worst > 1
    errors << 'the low-priority hog made no progress' if @hog.last <= @hog.first
    errors
  end
end
