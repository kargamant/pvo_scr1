/* bpu_straddle_pair.ld - phase A word 0x2000 (RVC low + RVI-odd JAL T1a),
 * pre 0x1FFC; phase B pre 0x20FC, word 0x2100 (RVI low + RVI-odd JAL T1b),
 * finish at 0x2108; T1 target/phase dispatcher 0x2200; BHT trainer 0x2900. */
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
  .pre_rvc 0x1FFC : { *(.pre_rvc) } >RAM
  .ov_rvc  0x2000 : { *(.ov_rvc) } >RAM
  .mid_rvc 0x2004 : { *(.mid_rvc) } >RAM
  .pre_rvi 0x20FC : { *(.pre_rvi) } >RAM
  .ov_rvi  0x2100 : { *(.ov_rvi) } >RAM
  .mid_rvi 0x2104 : { *(.mid_rvi) } >RAM
  .fin     0x2108 : { *(.fin) } >RAM
  .hdl     0x2200 : { *(.hdl) } >RAM
  .btrain  0x2900 : { *(.btrain) } >RAM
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
