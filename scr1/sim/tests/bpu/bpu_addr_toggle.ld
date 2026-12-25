/* bpu_addr_toggle.ld - walking-1 PC blocks 0x800..0x80000 plus a 2 KiB sled at 0x1000. */
OUTPUT_ARCH( "riscv" )
ENTRY(_start)
MEMORY { RAM (rwx) : ORIGIN = 0x0, LENGTH = 1M }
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
  .blk800   0x800   : { *(.blk800) } >RAM
  .sled     0x1000  : { *(.sled) } >RAM
  .acont    0x1800  : { *(.acont) } >RAM
  .blk2000  0x2000  : { *(.blk2000) } >RAM
  .blk4000  0x4000  : { *(.blk4000) } >RAM
  .blk8000  0x8000  : { *(.blk8000) } >RAM
  .blk10000 0x10000 : { *(.blk10000) } >RAM
  .blk20000 0x20000 : { *(.blk20000) } >RAM
  .blk40000 0x40000 : { *(.blk40000) } >RAM
  .blk80000 0x80000 : { *(.blk80000) } >RAM
  .data : { *(.data .data.*)  . = ALIGN(CL_SIZE); } >RAM
  .sdata : {
    __global_pointer$ = . + 0x800;
    *(.srodata.cst16) *(.srodata.cst8) *(.srodata.cst4) *(.srodata.cst2) *(.srodata*)
    *(.sdata .sdata.*) *(.gnu.linkonce.s.*)
    . = ALIGN(CL_SIZE);
  } >RAM
  .sbss : { *(.sbss .sbss.* .gnu.linkonce.sb.*) *(.scommon) } >RAM
  .bss : { PROVIDE(__BSS_START__ = .); *(.bss .bss.*) . = ALIGN(CL_SIZE); PROVIDE(__BSS_END__ = .); } >RAM
  PROVIDE(__C_STACK_TOP__ = 0x10000);
  .stack 0x10000 (NOLOAD) : { . = . + STACK_SIZE; } >RAM
}
