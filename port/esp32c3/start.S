/* Reset entry, vector table and the register save/restore of a task switch. */
.section .text.start,"ax"
.globl _start
_start:
  .option push
  .option norelax
  la gp, __global_pointer$
  .option pop
  la sp, _stack_top
  la t0, __bss_start
  la t1, _end
1: sw zero,0(t0)
  addi t0,t0,4
  bltu t0,t1,1b
  la t0, vectors
  ori t0,t0,1
  csrw mtvec,t0
  call main
2: j 2b
.balign 256
vectors:
  .option push
  .option norvc
  .rept 32
  j trap
  .endr
  .option pop
.balign 4
.globl trap
trap:
  addi sp,sp,-128
  .irp r,1,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31
  sw x\r,(\r*4)(sp)
  .endr
  csrr t0,mepc
  sw t0,0(sp)
  csrr t0,mstatus
  sw t0,8(sp)
  mv a0,sp
  csrr a1,mcause
  la sp,_isr_top
  call trap_c
  mv sp,a0
.globl resume
resume:
  lw t0,0(sp)
  csrw mepc,t0
  lw t0,8(sp)
  csrw mstatus,t0
  .irp r,1,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31
  lw x\r,(\r*4)(sp)
  .endr
  addi sp,sp,128
  mret
.globl port_resume
port_resume:
  mv sp,a0
  j resume
