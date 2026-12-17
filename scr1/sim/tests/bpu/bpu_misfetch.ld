/* bpu_misfetch.ld - place the overlapping trick word and its helper blocks.
 *
 *   0x1E00 (.tgt)  : nop word, then J (RVI JAL target 0x2002) at 0x1E04
 *   0x2000 (.trick): T/A overlapping word, then the pass/fail continuation
 *
 * T = RVI beq s2,x0,-512 at 0x2000 branches to 0x1E00 (offset -0x200).
 * J at 0x1E04 targets 0x2002 (offset +0x1FE), the high half of T's word.
 */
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

  .tgt  0x1E00 : { *(.tgt) } >RAM
  .trick 0x2000 : { *(.trick) } >RAM

  .data : { *(.data .data.*)  . = ALIGN(CL_SIZE); } >RAM
  .sdata : {
    __global_pointer$ = . + 0x800;
    *(.srodata.cst16) *(.srodata.cst8) *(.srodata.cst4) *(.srodata.cst2) *(.srodata*)
    *(.sdata .sdata.*) *(.gnu.linkonce.s.*)
    . = ALIGN(CL_SIZE);
  } >RAM
  .sbss : { *(.sbss .sbss.*) *(.gnu.linkonce.sb.*) *(.scommon) } >RAM
  .bss : {
    PROVIDE(__BSS_START__ = .);
    *(.bss .bss.*)
    . = ALIGN(CL_SIZE);
    PROVIDE(__BSS_END__ = .);
  } >RAM

  PROVIDE(__C_STACK_TOP__ = 0x10000);
  .stack 0x10000 (NOLOAD) : { . = . + STACK_SIZE; } >RAM
}
