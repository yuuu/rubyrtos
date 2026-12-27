# frozen_string_literal: true

require 'esp_flash'

# An ESP32-C3 on a serial port.
class Board
  CHIP = 'esp32c3'
  CONSOLE_BAUD = 115_200
  FLASH_BAUD = 460_800

  # +path+ nil: the one connected board.
  def self.open(path)
    port = EspFlash::SerialPort.open(EspFlash::SerialPort.resolve(path), CONSOLE_BAUD)
    yield new(port)
  rescue EspFlash::Error => e
    abort e.message
  ensure
    port&.close
  end

  def initialize(port)
    @port = port
  end

  def flash(image)
    loader = connect
    loader.run_stub
    loader.attach_flash(EspFlash.parse_size('4MB'))
    loader.change_baud(FLASH_BAUD)
    loader.write_flash(0, File.binread(image), name: File.basename(image))
    @port.baud = CONSOLE_BAUD
  end

  # Resets the board and saves what it prints.
  def record(seconds, log)
    @port.discard_input
    EspFlash.hard_reset(@port)
    data = ''.b
    ticks = []
    read_for(seconds) do |bytes|
      data << bytes
      ticks << [now, last_tick(data)]
    end
    File.binwrite(log, data)
    report_rate(ticks.select(&:last).drop(5))
  end

  private

  def connect
    loader = EspFlash::Loader.new(@port)
    loader.connect
    loader.check_chip(CHIP)
    raise EspFlash::Error, "The connected chip was not recognized as #{CHIP}." unless loader.chip == CHIP

    loader.disable_watchdogs
    loader
  end

  def read_for(seconds)
    finish = now + seconds
    yield @port.read(4096, 0.05) while now < finish
  end

  def last_tick(data)
    tail = data.byteslice(-400..) || data
    tail.scan(/prod (\d+) at=/n).flatten.last&.to_i
  end

  def report_rate(ticks)
    return if ticks.size < 2

    (start, first), (stop, last) = ticks.values_at(0, -1)
    puts format('tick rate against the PC clock: %.1f Hz', (last - first) / (stop - start))
  end

  def now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
end
