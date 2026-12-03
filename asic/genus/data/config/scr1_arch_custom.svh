`ifndef SCR1_ARCH_CUSTOM_SVH
`define SCR1_ARCH_CUSTOM_SVH

// Start from the Nexys RV32IMC_MAX configuration and its software memory map.
// SystemVerilog sources under scr1/src provide all hardware for this profile.
`define SCR1_TRGT_ASIC
`define SCR1_CFG_RV32IMC_MAX

// Select the predictor configuration for this synthesis run.
`define SCR1_BP_CUSTOM
`define SCR1_BPRED_EN       // Static backward-taken / forward-not-taken prediction
`define SCR1_BP_RAS_EN      // Return address stack
`define SCR1_BP_DYNAMIC     // BHT direction prediction
`define SCR1_BP_BTB         // Fetch-side BTB uses the BHT for conditional branches

parameter int unsigned SCR1_RAS_DEPTH   = 4;
parameter int unsigned SCR1_BP_BHT_SIZE = 1024;
parameter int unsigned SCR1_BP_BTB_SIZE = 256;

parameter bit [`SCR1_XLEN-1:0] SCR1_ARCH_RST_VECTOR = 32'hFFFF_FF00;
parameter bit [`SCR1_XLEN-1:0] SCR1_ARCH_MTVEC_BASE = 32'hFFFF_FF80;

parameter bit [`SCR1_DMEM_AWIDTH-1:0] SCR1_TCM_ADDR_MASK    = 32'hFFFF_0000;
parameter bit [`SCR1_DMEM_AWIDTH-1:0] SCR1_TCM_ADDR_PATTERN = 32'hF000_0000;
parameter bit [`SCR1_DMEM_AWIDTH-1:0] SCR1_TIMER_ADDR_MASK    = 32'hFFFF_FFE0;
parameter bit [`SCR1_DMEM_AWIDTH-1:0] SCR1_TIMER_ADDR_PATTERN = 32'hF004_0000;

parameter int unsigned SCR1_ICACHE_NUM_LINES  = 64;
parameter int unsigned SCR1_ICACHE_LINE_WORDS = 4;
parameter int unsigned SCR1_DCACHE_NUM_LINES  = 64;
parameter int unsigned SCR1_DCACHE_LINE_WORDS = 4;

`endif // SCR1_ARCH_CUSTOM_SVH
