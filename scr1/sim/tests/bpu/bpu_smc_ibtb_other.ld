/* bpu_smc_ibtb_other.ld: pre 0x1FFC; W (indirect jalr -> direct jal) 0x2000;
 * old target 0x2240; new target 0x2340; new_word template 0x2400. */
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
  .pre      0x1FFC : { *(.pre) } >RAM
  .indirect 0x2000 : { *(.indirect) } >RAM
  .old      0x2240 : { *(.old) } >RAM
  .new      0x2340 : { *(.new) } >RAM
  .newcode  0x2400 : { *(.newcode) } >RAM
  .data : { *(.data .data.*)  . = ALIGN(CL_SIZE); } >RAM
  .sdata : {
    __global_pointer$ = . + 0x800;
    *(.srodata.cst16) *(.srodata.cst8) *(.srodata.cst4) *(.srodata.cst2) *(.srodata*)
    *(.sdata .sdata.* .gnu.linkonce.s.*)
    . = ALIGN(CL_SIZE);
  } >RAM
  .sbss : { *(.sbss .sbss.*) *(.gnu.linkonce.sb.*) *(.scommon) } >RAM
  .bss : { PROVIDE(__BSS_START__ = .); *(.bss .bss.*) . = ALIGN(CL_SIZE); PROVIDE(__BSS_END__ = .); } >RAM
  PROVIDE(__C_STACK_TOP__ = 0x10000);
  .stack 0x10000 (NOLOAD) : { . = . + STACK_SIZE; } >RAM
}
