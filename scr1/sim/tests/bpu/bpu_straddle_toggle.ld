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

  /* straddle loop targets: walking-zero/one address bits 2..19 */
  .t_70000 0x70000 : { *(.t_70000) } >RAM
  .t_74004 0x74004 : { *(.t_74004) } >RAM
  .t_74028 0x74028 : { *(.t_74028) } >RAM
  .t_74050 0x74050 : { *(.t_74050) } >RAM
  .t_74080 0x74080 : { *(.t_74080) } >RAM
  .t_70020 0x70020 : { *(.t_70020) } >RAM
  .t_70040 0x70040 : { *(.t_70040) } >RAM
  .t_70080 0x70080 : { *(.t_70080) } >RAM
  .t_70100 0x70100 : { *(.t_70100) } >RAM
  .t_70200 0x70200 : { *(.t_70200) } >RAM
  .t_70400 0x70400 : { *(.t_70400) } >RAM
  .t_70800 0x70800 : { *(.t_70800) } >RAM
  .t_71000 0x71000 : { *(.t_71000) } >RAM
  .t_72000 0x72000 : { *(.t_72000) } >RAM
  .t_78000 0x78000 : { *(.t_78000) } >RAM
  .t_80000 0x80000 : { *(.t_80000) } >RAM
  .t_60000 0x60000 : { *(.t_60000) } >RAM
  .t_50000 0x50000 : { *(.t_50000) } >RAM
  .t_30000 0x30000 : { *(.t_30000) } >RAM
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
