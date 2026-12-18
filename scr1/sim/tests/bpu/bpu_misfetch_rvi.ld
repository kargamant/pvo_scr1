/* bpu_misfetch_rvi.ld - word 0x2000 holds the overlapping T/A pair; 0x1FFC is the
 * NOP word before it (sequential pre-fetch), 0x2004 the continuation / misfetch
 * sequential PC, 0x3000 the BHT[0] not-taken branch. */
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
  .pre  0x1FFC : { *(.pre) } >RAM
  .ov   0x2000 : { *(.ov) } >RAM
  .post 0x2004 : { *(.post) } >RAM
  .ntb  0x3000 : { *(.ntb) } >RAM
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
