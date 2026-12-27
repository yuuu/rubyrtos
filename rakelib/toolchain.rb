# frozen_string_literal: true

require 'etc'

# The pinned Spinel, GCC and QEMU, kept in .deps (Linux x86_64).
module Toolchain
  extend Rake::FileUtilsExt

  DIR = '.deps'
  GITHUB = 'https://github.com'
  SPINEL_REV = '46f6509a80cfd43513b41ed0f8cb1dc6e377485a'
  SPINEL_TARGETS = %w[bin/spinel lib/libspinel_rt.a lib/spinel_rt_responds_generated.h].freeze
  ARCHIVES = {
    'gcc' => "#{GITHUB}/espressif/crosstool-NG/releases/download/esp-16.2.0_20261109/" \
             'riscv32-esp-elf-16.2.0_20261109-x86_64-linux-gnu.tar.xz',
    'qemu' => "#{GITHUB}/espressif/qemu/releases/download/esp-develop-9.2.2-20261109/" \
              'qemu-riscv32-softmmu-esp_develop_9.2.2_20261109-x86_64-linux-gnu.tar.xz'
  }.freeze

  SPINEL_DIR = "#{DIR}/spinel".freeze
  SPINEL = "#{SPINEL_DIR}/bin/spinel".freeze
  CC = File.expand_path("#{DIR}/gcc/riscv32-esp-elf/bin/riscv32-esp-elf-gcc")
  QEMU = "#{DIR}/qemu/qemu/bin/qemu-system-riscv32".freeze

  module_function

  def check
    missing = [SPINEL, CC, QEMU].reject { |path| File.exist?(path) }
    abort "Not found: #{missing.join(', ')}. Run `bundle exec rake deps` first." if missing.any?
  end

  def unpack(name)
    url = ARCHIVES.fetch(name)
    install(name, url) do |dir|
      archive = "#{dir}.tar.xz"
      rm_rf dir
      mkdir_p dir
      sh 'curl', '-sSL', '--fail', '-o', archive, url
      sh 'tar', '-xJf', archive, '-C', dir
      rm archive
    end
  end

  def build_spinel
    install('spinel', SPINEL_REV) do |dir|
      sh 'git', 'init', '-q', dir
      sh 'git', '-C', dir, 'fetch', '-q', '--depth', '1', "#{GITHUB}/matz/spinel", SPINEL_REV
      sh 'git', '-C', dir, 'checkout', '-q', SPINEL_REV
      make(dir, 'deps')
      make(dir, "-j#{Etc.nprocessors}", *SPINEL_TARGETS)
    end
  end

  # Runs the block unless the directory already holds this version.
  def install(name, version)
    dir = "#{DIR}/#{name}"
    stamp = "#{dir}/.version"
    return if File.exist?(stamp) && File.read(stamp).chomp == version

    yield dir
    File.write(stamp, "#{version}\n")
  end

  # Spinel's own build; its long output is only shown when it fails.
  def make(dir, *)
    log = "#{dir}-build.log"
    sh('make', '-C', dir, *, %i[out err] => log) do |ok, _status|
      abort "#{File.readlines(log).last(20).join}Building Spinel failed, see #{log}" unless ok
    end
  end
end
