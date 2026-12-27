# frozen_string_literal: true

require_relative 'firmware'
require_relative 'flash_image'

task(:toolchain) { Toolchain.check }

file Firmware::APP_C => [*FileList['app/*.rb', 'kernel/*.rb'], 'rakelib/firmware.rb'] do
  Firmware.generate_c
end

# Runs on every build: Rake compares times through indirect prerequisites too,
# so a file task on app/main.rb would rebuild the whole runtime with each edit.
task(:cflags) { Firmware.update_flags }

Firmware::SOURCES.each do |source|
  headers = source.start_with?('port/esp32c3/', 'app/') ? [Firmware::APP_C, *FileList['port/esp32c3/*.h']] : []
  file Firmware.object(source) => [source, Firmware::FLAGS, *headers] do |t|
    Firmware.compile(source, t.name)
  end
end

multitask objects: Firmware.objects

file Firmware::ELF => [*Firmware.objects, Firmware::LINKER_SCRIPT, 'rakelib/firmware.rb'] do
  Firmware.link
end

file Firmware::IMAGE => [Firmware::ELF, 'rakelib/flash_image.rb', 'rakelib/elf_file.rb'] do |t|
  FlashImage.new(ElfFile.new(Firmware::ELF)).write(t.name)
end

desc 'Build the firmware and its flash image (the default)'
task build: [:toolchain, :cflags, :objects, Firmware::IMAGE]
