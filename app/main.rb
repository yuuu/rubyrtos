# frozen_string_literal: true

require_relative '../kernel/kern'
require_relative 'log'

# Demo tasks. app/main.c gives each one an id and a priority.
module Tasks
  PERIOD = 10 # ticks
  REPORT = 1000 # ticks between timing reports
  KEEP = 64 # strings the text task holds
  STRINGS = 10_000 # between its reports

  #: () -> Integer
  def self.consumer
    n = 0
    loop do
      Kern.sem_wait(0)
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
      Kern.sem_post(0)
      Log.hw_log_timing if (due % REPORT).zero?
    end
    0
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
