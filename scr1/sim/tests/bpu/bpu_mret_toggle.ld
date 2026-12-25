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

  /* MRET new-PC continuation blocks (bits 1..19 walked) */
  .tr00 0x70000 : { *(.tr00) } >RAM
  .tr02 0x70004 : { *(.tr02) } >RAM
  .tr03 0x70008 : { *(.tr03) } >RAM
  .tr04 0x70010 : { *(.tr04) } >RAM
  .tr05 0x70020 : { *(.tr05) } >RAM
  .tr06 0x70040 : { *(.tr06) } >RAM
  .tr07 0x70080 : { *(.tr07) } >RAM
  .tr08 0x70100 : { *(.tr08) } >RAM
  .tr09 0x70200 : { *(.tr09) } >RAM
  .tr10 0x70400 : { *(.tr10) } >RAM
  .tr11 0x70800 : { *(.tr11) } >RAM
  .tr12 0x71000 : { *(.tr12) } >RAM
  .tr13 0x72000 : { *(.tr13) } >RAM
  .tr14 0x74000 : { *(.tr14) } >RAM
  .tr15 0x78000 : { *(.tr15) } >RAM
  .tr16 0x60000 : { *(.tr16) } >RAM
  .tr17 0x50000 : { *(.tr17) } >RAM
  .tr18 0x30000 : { *(.tr18) } >RAM
  .tr19 0x80000 : { *(.tr19) } >RAM
  .trb1 0x70016 : { *(.trb1) } >RAM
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
