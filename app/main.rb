# frozen_string_literal: true

require_relative '../kernel/kern'
require_relative 'log'

# Demo tasks. app/main.c gives each one an id and a priority.
module Tasks
  POSTED = 0 # semaphores
  PRESSED = 1
  BUTTON = 9 # the pin of the BOOT button
  DEBOUNCE = 20 # ticks
  POLL = 5 # ticks
  PERIOD = 10 # ticks
  REPORT = 1000 # ticks between timing reports
  PRESS_AT = 500 # ticks into each of these periods
  KEEP = 64 # strings the text task holds
  STRINGS = 10_000 # between its reports

  #: () -> Integer
  def self.consumer
    n = 0
    loop do
      Kern.sem_wait(POSTED)
      n += PERIOD
      Log.hw_log(1, n, Kern.now)
    end
    0
  end

  #: () -> Integer
  def self.producer
    due = 0
    loop do
      due += PERIOD
      Kern.sleep_until(due)
      Log.hw_log(2, due, Kern.now)
      Kern.sem_post(POSTED)
      simulate_button((due % REPORT) - PRESS_AT)
      Log.hw_log_timing if (due % REPORT).zero?
    end
    0
  end

  # Holds the button for 100 ticks. Its contact bounces once in the meantime, and
  # for 40 ticks after the release.
  #: (Integer) -> void
  def self.simulate_button(tick)
    case tick
    when 0 then HW.hw_button_drive(BUTTON, 1)
    when 50
      HW.hw_button_drive(BUTTON, 0)
      HW.hw_button_drive(BUTTON, 1)
    when 100 then HW.hw_button_drive(BUTTON, 0)
    when 110, 120, 130, 140
      HW.hw_button_drive(BUTTON, 1)
      HW.hw_button_drive(BUTTON, 0)
    end
  end

  # Handles a press of the button, which the GPIO interrupt reports.
  #: () -> Integer
  def self.button
    n = 0
    loop do
      wait_release
      HW.hw_button_arm(BUTTON)
      Kern.sem_wait(PRESSED)
      n += 1
      Log.hw_log_button(n)
    end
    0
  end

  # Returns once the button has been up, without bouncing, for DEBOUNCE ticks. It
  # looks only now and then: waking every tick would keep restarting the round
  # robin of the tasks below.
  #: () -> void
  def self.wait_release
    quiet = -POLL # the first quiet look only starts the time
    while quiet < DEBOUNCE
      Kern.sleep_ticks(POLL)
      quiet = HW.hw_button_quiet(BUTTON) == 1 ? quiet + POLL : -POLL
    end
  end

  # Never yields: only the timer interrupt can take the CPU from it.
  #: () -> Integer
  def self.hog
    n = 0
    loop do
      n = (n + 1) & 0xffff
      Log.hw_log(3, 0, 0) if n.zero?
    end
    0
  end

  # The one task that uses the heap. A collection must not free or change the
  # strings it keeps.
  #: () -> Integer
  def self.text
    kept = Array.new(KEEP) { |i| "text #{i}" }
    n = KEEP
    broken = 0
    loop do
      broken += 1 unless replace(kept, n)
      n += 1
      Log.hw_log_gc(GC.count, n, broken) if (n % STRINGS).zero?
    end
    0
  end

  # Puts string number in the place of the oldest one; false if that one had changed.
  #: (Array[String], Integer) -> bool
  def self.replace(kept, number)
    slot = number % KEEP
    intact = kept[slot] == "text #{number - KEEP}"
    kept[slot] = "text #{number}"
    intact
  end
end
