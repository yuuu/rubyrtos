# frozen_string_literal: true

require 'timeout'
require_relative 'toolchain'

# QEMU's ESP32-C3. Its ROM boots the same image as the board's, from a file
# standing for the 4 MB flash.
module Emulator
  FLASH = 'build/qemu-flash.bin'
  FLASH_SIZE = 4 * 1024 * 1024

  module_function

  # -icount ties the chip's time to the instructions it runs, so a busy PC does
  # not make ticks late.
  def record(image, seconds, log)
    FileUtils.cp(image, FLASH)
    File.truncate(FLASH, FLASH_SIZE)
    pid = spawn(Toolchain::QEMU, '-M', 'esp32c3', '-icount', 'shift=3', '-display', 'none', '-monitor', 'none',
                '-serial', "file:#{log}", '-drive', "file=#{FLASH},if=mtd,format=raw",
                in: File::NULL, %i[out err] => 'build/qemu.err')
    sleep seconds
  ensure
    stop(pid) if pid
  end

  def stop(pid)
    Process.kill('TERM', pid)
    Timeout.timeout(1) { Process.wait(pid) }
  rescue Timeout::Error
    Process.kill('KILL', pid)
    Process.wait(pid)
  end
end
