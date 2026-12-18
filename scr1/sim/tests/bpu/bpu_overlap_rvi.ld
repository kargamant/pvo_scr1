OUTPUT_ARCH( "riscv" )
ENTRY(_start)
MEMORY { RAM (rwx) : ORIGIN = 0x0, LENGTH = 1M }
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
    . = ALIGN(32);
    PROVIDE(__TEXT_END__ = .);
  } >RAM
  .pair_cond_rvi 0x2000 : { *(.pair_cond_rvi) } >RAM
  .pair_jal      0x2100 : { *(.pair_jal) } >RAM
  .pair_call     0x2200 : { *(.pair_call) } >RAM
  .data : { *(.data .data.*) } >RAM
  .sdata : { __global_pointer$ = . + 0x800; *(.sdata .sdata.*) } >RAM
  .bss : { PROVIDE(__BSS_START__ = .); *(.bss .bss.*); . = ALIGN(32); PROVIDE(__BSS_END__ = .); } >RAM
  PROVIDE(__C_STACK_TOP__ = 0x10000);
  .stack 0x10000 (NOLOAD) : { . = . + 1024; } >RAM
}
