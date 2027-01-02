# CLAUDE.md

rubyrtos is an RTOS for the ESP32-C3 whose kernel is Ruby, compiled to C by Spinel.
Read `README.md` first: it has the directory layout, the commands, the rules for
kernel code and what is not supported yet.

## Conventions

- Everything in the repository is in English: code, comments, docs and commit messages.
- Tooling is Ruby and Rake. Do not add Python, Makefiles or shell scripts.
- Keep `.rubocop.yml` as close to RuboCop's defaults as possible; fix the code instead.
- Pinned tool versions live only in `rakelib/toolchain.rb`.
- `build/` and `.deps/` are generated and git-ignored. Never edit or commit them.

## Checking a change

1. `bundle exec rake lint`
2. `bundle exec rake qemu` builds, boots the flash image in QEMU and checks the log.
   CI runs these two.
3. For changes in `port/` or to timing, also check a real board, as QEMU does not model
   all of the hardware. `rake flash` overwrites the board's flash: ask before running it,
   unless the user has already agreed. `rake board` only resets the board.

The log check needs the demo's output format (`hw_log` in `app/main.c`); change it
together with `rakelib/console_log.rb`.

Do not run two builds at once: they share `build/`.

## How the pieces fit

- Spinel compiles `app/main.rb` and what it requires into `build/app.c`. `Kern.tick`
  becomes the C function `sp_Kern_s_tick`, declared in `build/app.h`.
- `port/esp32c3/start.S` saves the registers on every trap and calls `trap_c` in
  `port.c`, which runs `Kern.tick` (timer) and `Kern.schedule`, and switches tasks.
- Ruby reaches the hardware through `ffi_func` declarations: `kernel/hw.rb` for the
  kernel, `app/log.rb` for the demo.

To call a new Ruby method from C, add it to `ENTRIES` in `rakelib/firmware.rb`.
To add a task, do that for its method and start it with `port_task` in `app/main.c`.
Its id must be below both `PORT_TASKS` (`port/esp32c3/port.h`) and `Kern::MAX`; id 0 is
the idle task. A larger priority number wins.

## Pitfalls

- `Kern` methods can run in the timer interrupt, so they must not allocate. After
  changing one, look in `build/app.c` for new `sp_RbVal` or `sp_poly_*` in the kernel.
- Change kernel tables only between `HW.hw_irq_save` and `HW.hw_irq_restore`, except in
  `Kern.tick` and `Kern.schedule`, which already run with interrupts off.
- The console is a ring buffer drained by the tick. Do not write to the UART directly
  from a task: waiting for it with interrupts off loses ticks.
- QEMU does not model GPIO: registers read 0 and no interrupt comes. Check GPIO changes
  on a board.
- Set the SYSTIMER period before enabling its comparator; a zero period hangs QEMU.
- Code and data all live in RAM. The linker script fails the build when they do not fit.
