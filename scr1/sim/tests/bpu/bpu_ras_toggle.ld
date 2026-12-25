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

  /* RAS chain blocks: bits 6..19 walked as 0 and 1 */
  .r0 0x7e000 : { *(.r0) } >RAM
  .r1 0x7f040 : { *(.r1) } >RAM
  .r2 0x7f0c0 : { *(.r2) } >RAM
  .r3 0x7f140 : { *(.r3) } >RAM
  .r4 0x7f200 : { *(.r4) } >RAM
  .r5 0x7f400 : { *(.r5) } >RAM
  .r6 0x7f800 : { *(.r6) } >RAM
  .r7 0x80000 : { *(.r7) } >RAM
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
