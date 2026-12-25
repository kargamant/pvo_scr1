/* bpu_btb_toggle.ld - BTB fill blocks at 0x7FC00/0x80010/0x80410 covering all 256 indices and the pc[10..19] bits. */
OUTPUT_ARCH( "riscv" )
ENTRY(_start)

MEMORY {
  RAM (rwx) : ORIGIN = 0x0, LENGTH = 1M
}

STACK_SIZE = 1024;
CL_SIZE = 32;

SECTIONS {
  .text.init 0 : {
    FILL(0);
    . = 0x100 - 12;
    SIM_EXIT = .;
    LONG(0x13);
    SIM_STOP = .;
    LONG(0x6F);
    LONG(-1);
    . = 0x100;
    PROVIDE(__TEXT_START__ = .);
    *(.text.init)
  } >RAM

  .text : {
    *crt.o(.text .text.*)
    *(.text .text.*)
    *(sc_test_section)
    . = ALIGN(CL_SIZE);
    PROVIDE(__TEXT_END__ = .);
  } >RAM

  /* 1 KiB BTB fill blocks: P1 covers all indices with pc[10..18]=1,pc[19]=0;
     P2 (at 0x80010, indices 4..3) covers pc[19]=1,pc[10..18]=0; P3 repeats P1. */
  .p1    0x7FC00 : { *(.p1) } >RAM
  .stub  0x80000 : { *(.stub) } >RAM
  .p2    0x80010 : { *(.p2) } >RAM
  .p3    0x80410 : { *(.p3) } >RAM
  .stub2 0x80810 : { *(.stub2) } >RAM

  .data : { *(.data .data.*)  . = ALIGN(CL_SIZE); } >RAM
  .sdata : {
    __global_pointer$ = . + 0x800;
    *(.srodata.cst16) *(.srodata.cst8) *(.srodata.cst4) *(.srodata.cst2) *(.srodata*)
    *(.sdata .sdata.* .gnu.linkonce.s.*)
    . = ALIGN(CL_SIZE);
  } >RAM
  .sbss : { *(.sbss .sbss.* .gnu.linkonce.sb.*) *(.scommon) } >RAM
  .bss : {
    PROVIDE(__BSS_START__ = .);
    *(.bss .bss.*)
    . = ALIGN(CL_SIZE);
    PROVIDE(__BSS_END__ = .);
  } >RAM

  PROVIDE(__C_STACK_TOP__ = 0x10000);
  .stack 0x10000 (NOLOAD) : { . = . + STACK_SIZE; } >RAM
}
