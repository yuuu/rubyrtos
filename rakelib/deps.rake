# frozen_string_literal: true

require_relative 'toolchain'

namespace :deps do
  task(:gcc) { Toolchain.unpack('gcc') }
  task(:qemu) { Toolchain.unpack('qemu') }
  task(:spinel) { Toolchain.build_spinel }
end

desc 'Fetch Spinel, GCC and QEMU into .deps (about 1.6 GB)'
multitask deps: %w[deps:gcc deps:qemu deps:spinel]
