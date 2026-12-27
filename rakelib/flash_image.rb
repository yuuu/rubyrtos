# frozen_string_literal: true

require 'digest'
require_relative 'elf_file'

# The flash image of an ELF that lives in RAM. It is written at offset 0, where
# a second-stage bootloader usually is: the chip's ROM copies the segments to
# RAM, checks them and jumps to the entry point.
class FlashImage
  MAGIC = 0xE9
  CHECKSUM_SEED = 0xEF
  CHIP_ID = 5 # ESP32-C3
  SPI_MODE_DIO = 2
  FLASH_4MB_40MHZ = 0x20
  WP_PIN_NONE = 0xEE
  ANY_REVISION = 0xFFFF
  # Internal RAM, by the data bus and by the instruction bus. The ROM's own data
  # and stack are at the top of it while it loads.
  RAM = [0x3FC80000...0x3FCD0000, 0x40380000...0x403D0000].freeze

  def initialize(elf)
    @entry = elf.entry
    @segments = elf.segments.each { |address, data| check_range(address, data.bytesize) }
  end

  def write(path)
    File.binwrite(path, to_bytes)
    puts "#{path}: #{File.size(path)} bytes, #{@segments.size} segments"
  end

  def to_bytes
    image = header + body
    image << ("\0".b * (15 - (image.bytesize % 16))) << [checksum].pack('C')
    image + Digest::SHA256.digest(image)
  end

  private

  def header
    [MAGIC, @segments.size, SPI_MODE_DIO, FLASH_4MB_40MHZ, @entry].pack('C4V') +
      [WP_PIN_NONE, 0, 0, 0, CHIP_ID, 0, 0, ANY_REVISION, 0, 1].pack('C4vCvvVC') # last byte: a SHA-256 follows
  end

  def body
    @segments.map { |address, data| [address, data.bytesize].pack('VV') + data }.join
  end

  def checksum
    @segments.reduce(CHECKSUM_SEED) { |sum, (_address, data)| data.each_byte.reduce(sum, :^) }
  end

  def check_range(address, size)
    return if RAM.any? { |range| range.cover?(address) && range.cover?(address + size - 1) }

    raise "segment 0x#{address.to_s(16)} (#{size} bytes) is outside the RAM the ROM can load"
  end
end
