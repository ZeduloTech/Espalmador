#define ZERO_REGS 1

.global main
.global isr
.global _start

_start:
  j crt_init
  nop
  nop
  nop
  nop
  nop
  nop
  nop

.global  trap_entry
trap_entry:
  sw x1,  - 1*4(sp)
  sw x5,  - 2*4(sp)
  sw x6,  - 3*4(sp)
  sw x7,  - 4*4(sp)
  sw x10, - 5*4(sp)
  sw x11, - 6*4(sp)
  sw x12, - 7*4(sp)
  sw x13, - 8*4(sp)
  sw x14, - 9*4(sp)
  sw x15, -10*4(sp)
  sw x16, -11*4(sp)
  sw x17, -12*4(sp)
  sw x28, -13*4(sp)
  sw x29, -14*4(sp)
  sw x30, -15*4(sp)
  sw x31, -16*4(sp)
  addi sp,sp,-16*4
  call isr
  lw x1 , 15*4(sp)
  lw x5,  14*4(sp)
  lw x6,  13*4(sp)
  lw x7,  12*4(sp)
  lw x10, 11*4(sp)
  lw x11, 10*4(sp)
  lw x12,  9*4(sp)
  lw x13,  8*4(sp)
  lw x14,  7*4(sp)
  lw x15,  6*4(sp)
  lw x16,  5*4(sp)
  lw x17,  4*4(sp)
  lw x28,  3*4(sp)
  lw x29,  2*4(sp)
  lw x30,  1*4(sp)
  lw x31,  0*4(sp)
  addi sp,sp,16*4
  mret
  .text


crt_init:
#if ZERO_REGS == 1
  // helps GL sim
reg_zero:
  add x1,x0,0
  add x2,x0,0
  add x3,x0,0
  add x4,x0,0
  add x5,x0,0
  add x6,x0,0
  add x7,x0,0
  add x8,x0,0
  add x9,x0,0
  add x10,x0,0
  add x11,x0,0
  add x12,x0,0
  add x13,x0,0
  add x14,x0,0
  add x15,x0,0
  add x16,x0,0
  add x17,x0,0
  add x18,x0,0
  add x19,x0,0
  add x20,x0,0
  add x21,x0,0
  add x22,x0,0
  add x23,x0,0
  add x24,x0,0
  add x25,x0,0
  add x26,x0,0
  add x27,x0,0
  add x28,x0,0
  add x29,x0,0
  add x30,x0,0
  add x31,x0,0
#endif

  la sp, _fstack
  la a0, trap_entry
  csrw mtvec, a0
  
data_init:
  la a0, _fdata
  la a1, _edata
  la a2, _fdata_rom
data_loop:
  beq a0,a1,data_done
  lw a3,0(a2)
  sw a3,0(a0)
  add a0,a0,4
  add a2,a2,4
  j data_loop
data_done:

bss_init:
  la a0, _fbss
  la a1, _ebss
bss_loop:
  beq a0,a1,bss_done
  sw zero,0(a0)
  add a0,a0,4
#ifndef SIM
  j bss_loop
#endif
bss_done:

  li a0, 0x880  //880 enable timer + external interrupt sources (until mstatus.MIE is set, they will never trigger an interrupt)
  csrw mie,a0

  call main
infinit_loop:
  j infinit_loop
