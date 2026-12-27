# frozen_string_literal: true

require_relative 'board'
require_relative 'console_log'
require_relative 'emulator'

desc 'Boot the flash image in QEMU for 5 seconds and check the log'
task qemu: :build do
  Emulator.record(Firmware::IMAGE, 5, 'build/qemu.log')
  ConsoleLog.check('build/qemu.log')
end

desc "Write the board's flash, run for 10 seconds and check the log (PORT=/dev/ttyACM0)"
task flash: :build do
  Board.open(ENV.fetch('PORT', nil)) do |board|
    board.flash(Firmware::IMAGE)
    board.record(10, 'build/board.log')
  end
  ConsoleLog.check('build/board.log')
end

desc 'Reset the board and check again, without writing'
task :board do
  mkdir_p 'build', verbose: false
  Board.open(ENV.fetch('PORT', nil)) { |board| board.record(10, 'build/board.log') }
  ConsoleLog.check('build/board.log')
end
