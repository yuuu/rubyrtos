ENTRY(_start)
MEMORY
{
  iram (rwx) : ORIGIN = 0x40380000, LENGTH = 0x2C000
  dram (rw)  : ORIGIN = 0x3FCAC000, LENGTH = 0x34000
}
SECTIONS
{
 .text : { KEEP(*(.text.start)) *(.text .text.*) *(.rodata .rodata.* .srodata .srodata.*) *(.eh_frame*) } > iram
 .data : ALIGN(16) { *(.init_array*) *(.data .data.*) __global_pointer$ = . + 0x800; *(.sdata .sdata.*) } > dram
 .bss (NOLOAD) : ALIGN(16) { __bss_start = .; *(.sbss .sbss.* .bss .bss.* COMMON) . = ALIGN(16); _end = .; end = .; } > dram
 .stk (NOLOAD) : ALIGN(16) { . = . + 0x8000; . = . + 0x2000; _stack_top = .; . = . + 0x1000; _isr_top = .; } > dram
}
ASSERT(_isr_top <= 0x3FCE0000, "stacks run past the end of SRAM")
