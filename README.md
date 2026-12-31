# rubyrtos

An experimental RTOS for the ESP32-C3. The kernel logic is written in Ruby,
compiled to C with [Spinel](https://github.com/matz/spinel), and runs directly
on the chip, without FreeRTOS or ESP-IDF.

| Path | Contents |
|---|---|
| `kernel/` | Scheduler, tick, sleep and semaphores (Ruby) |
| `app/` | Demo tasks (Ruby) and boot code (C) |
| `port/esp32c3/` | Startup, interrupts, context switch and console (C / assembly) |
| `port/compat/` | Functions the Spinel runtime needs that the toolchain does not provide |
| `rakelib/` | Build, flash image, QEMU, board and log checks (Rake) |

## Usage

Requires Linux x86_64, Ruby 4.1 (`.ruby-version`), and git, curl, tar, xz, make and a C
compiler to fetch and build Spinel.

```sh
bundle install             # gems go to .deps/gems
bundle exec rake deps      # fetch Spinel, GCC and QEMU into .deps/ (about 1.6 GB)
bundle exec rake           # build/rubyrtos.elf and the flash image build/rubyrtos.bin
bundle exec rake qemu      # run in QEMU for 5 seconds and check the log
bundle exec rake flash     # write the board's flash, run for 10 seconds and check the log
bundle exec rake board     # reset the board and check again, without writing
bundle exec rake lint      # RuboCop; lint:autocorrect applies its safe corrections
```

`flash` and `board` use the one connected board; set `PORT` if there are several.

`rake flash` overwrites the start of the flash, including any bootloader and
partition table there. The chip's ROM copies the image to RAM and starts it, so
there is no second-stage bootloader, and code and data must fit in RAM together.
The board is driven with the [esp_flash](https://github.com/yuuu/esp_flash) gem.
The console is UART0 at 115200 bps.

The demo has three tasks. `prod` posts a semaphore every 10 ms, `cons` waits for
it, and `hog` spins without ever yielding the CPU.

Every second the demo also prints the worst values since boot, in microseconds:

```
time late=29 irqoff=18 lost=0
```

`late` is how long after its tick `prod` or `cons` got to run, `irqoff` the longest
time with interrupts off, and `lost` the number of ticks that never reached the kernel.
The log check fails on a lost tick or a `late` of 1 ms or more.

The heap is the data RAM left after the stacks, about 130 KB. An allocation that does
not fit makes Spinel collect garbage; if that is not enough, the firmware stops with
`PANIC exit`.

## Rules for kernel code

Methods of `Kern` also run inside interrupts, so they must not allocate memory.

- Keep tables in constant arrays. An array in an instance variable can be
  inferred as the slow, boxed type.
- Check the generated `build/app.c` for new uses of `sp_RbVal` or `sp_poly_*`.
- Write type signatures as `#: (Integer) -> Integer`: with a space after the `#`,
  Spinel ignores them.

## Not supported yet

- GC with multiple tasks. GC roots are switched per task, but collection itself
  is untested.
- `rescue` inside a task. All tasks still share one exception stack.
- Running code in place from flash (XIP), priority inheritance, Wi-Fi/BLE, and
  chips other than the ESP32-C3.
- Integers are 32 bits wide and wrap on overflow.

## License

[MIT](LICENSE)
