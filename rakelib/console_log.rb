# frozen_string_literal: true

# Checks a console log of the demo in app/.
class ConsoleLog
  LINE = /^(prod|cons) (\d+) at=(\d+) hog=(\d+) sw=\d+\r?$/
  # The worst values since boot, in microseconds, and the ticks lost.
  TIMING = /^time late=(\d+) irqoff=(\d+) lost=(\d+)\r?$/
  PERIOD = 10
  MIN_PERIODS = 200 # enough for a timing report
  MAX_LATE = 1000 # microseconds

  def self.check(path)
    log = new(File.binread(path))
    puts log.summary
    abort "FAIL: #{log.errors.join('; ')}" if log.errors.any?
    puts 'PASS'
  end

  def initialize(bytes)
    @text = bytes.dup.force_encoding('UTF-8').scrub
    rows = @text.scan(LINE)
    @prod = wakes(rows, 'prod')
    @cons = wakes(rows, 'cons')
    @hog = rows.map { |row| row[3].to_i }
    @late, @irq_off, @lost = @text.scan(TIMING).last&.map(&:to_i)
  end

  def summary
    "#{@prod.size} periods, #{@prod.count { |due, at| due == at }} on the exact tick, " \
      "worst #{worst} tick(s) late, hog #{@hog.last || '-'}; " \
      "worst wake-up #{@late || '-'} us, interrupts off #{@irq_off || '-'} us, #{@lost || '-'} tick(s) lost"
  end

  def errors = @errors ||= boot_errors + (enough? ? task_errors : ["only #{@prod.size} producer lines"])

  private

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
    return ['no timing report'] unless @late

    errors = []
    errors << "a task woke #{@late} us late" if @late >= MAX_LATE
    errors << "#{@lost} ticks were lost" if @lost.positive?
    errors
  end

  def task_errors
    errors = period_errors + timing_errors
    errors << "a task woke #{worst} ticks late" if worst > 1
    errors << 'the low-priority hog made no progress' if @hog.last <= @hog.first
    errors
  end
end
