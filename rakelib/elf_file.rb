# frozen_string_literal: true

# The entry point and the loadable segments of a 32-bit little-endian ELF.
class ElfFile
  PT_LOAD = 1

  attr_reader :entry

  def initialize(path)
    @data = File.binread(path)
    raise "#{path} is not a 32-bit little-endian ELF" unless @data.start_with?("\x7FELF\x01\x01".b)

    @entry, @phoff = @data.unpack('@24VV')
    @phentsize, @phnum = @data.unpack('@42vv')
  end

  # [address, bytes] of each segment with contents, padded to whole words.
  def segments
    @phnum.times.filter_map do |i|
      type, offset, _vaddr, paddr, filesz = @data.unpack("@#{@phoff + (i * @phentsize)}V5")
      next if type != PT_LOAD || filesz.zero?

      [paddr, @data.byteslice(offset, filesz) + ("\0".b * (-filesz % 4))]
    end
  end
end
