/* bpu_ras_early_trained.ld: no-crt reset-vector test.
 * 0xF4 SIM_EXIT, 0xF8 SIM_STOP; .nocrt (reset entry) at 0x200; crt.S is linked
 * at 0x500 but never executed (kept only so build_bpu_tests.sh needs no special
 * case and common symbols resolve). */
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
  .nocrt 0x200 : { *(.nocrt) } >RAM
  .text 0x500 : {
    *crt.o(.text .text.*)
    *(.text .text.*)
    *(sc_test_section)
    . = ALIGN(CL_SIZE);
    PROVIDE(__TEXT_END__ = .);
  } >RAM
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
  /DISCARD/ : { *(.eh_frame .eh_frame.*) }
}
