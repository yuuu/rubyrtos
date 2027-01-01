ENTRY(_start)
MEMORY
{
  iram (rwx) : ORIGIN = 0x40380000, LENGTH = 0x30000
  dram (rw)  : ORIGIN = 0x3FCB0000, LENGTH = 0x30000
}
SECTIONS
{
 .text : { KEEP(*(.text.start)) *(.text .text.*) *(.rodata .rodata.* .srodata .srodata.*) *(.eh_frame*) } > iram
 .data : ALIGN(16) { *(.init_array*) *(.data .data.*) __global_pointer$ = . + 0x800; *(.sdata .sdata.*) } > dram
 .bss (NOLOAD) : ALIGN(16) { __bss_start = .; *(.sbss .sbss.* .bss .bss.* COMMON) . = ALIGN(16); _end = .; end = .; } > dram
 .stk (NOLOAD) : ALIGN(16) { . = . + 0x2000; _stack_top = .; . = . + 0x1000; _isr_top = .; } > dram
}
/* Functions of the chip's ROM. */
rom_i2c_writeReg = 0x4000195C;
rom_i2c_writeReg_Mask = 0x40001960;
/* The heap is what is left of the data RAM; _sbrk in port.c stops at its end. */
_heap_start = _isr_top;
_heap_end = ORIGIN(dram) + LENGTH(dram);
ASSERT(_heap_end - _heap_start >= 0x8000, "less than 32 KB of RAM is left for the heap")
