// bp_cov_pkg.sv - functional coverage model for the SCR1 branch predictor core harness.
//
// Implements the 13 covergroups of verification_plan.md Rev. 1.1 Appendix B
// (CG-01..CG-13) with coverpoints/crosses and event-qualified sampling.  The model is
// sampled by bp_pred_monitor at the negedge, i.e. on the values the DUT presents to the
// coming posedge, while RM-01 still holds the pre-edge state.  Every sample() call is
// qualified by a real predictor/pipeline event (fetch handshake, head consumption,
// retired control transfer, steer outcome, redirect, RAS event, reset, trap/stall,
// IBTB query/training); no covergroup is sampled on idle clock ticks.
//
// Appendix B deviations (also documented in docs/tb/bp_coverage.md):
//  * cp_head_src has an added `ibtb` bin (Appendix B lists 5 bins without an IBTB source;
//    F-027 makes IBTB a head source).  Bin count 6, cross cp_head_src x cp_head_dir 12.
//  * cp_bht_next has added `inc_00_01` and `dec_11_10` transitions (reachable per the
//    BHT saturating-counter contract, omitted from Appendix B).
//  * cp_class in CG-03 is a partition: RVI ABI call/return (jal/jalr with rd x1/x5,
//    jalr x1/x5 -> x0) are `call`/`ret`; compressed calls/returns stay in `cjal`/`cjalr`/
//    `cjr`; remaining RVI jal/jalr are `jal`/`jalr`.
//  * cp_head_src mapping: btf_static = direct jumps and untrained conditional fallback;
//    bht = trained conditional without an active steer; btb_cond = conditional predicted
//    taken while its word carries an active BTB steer flag; ras = return with RAS valid;
//    ibtb = non-return indirect with IBTB hit; none = unpredicted return/indirect.
//  * cp_mispred `target` is implemented (direction match on a retired taken/mispredict)
//    but is not reachable in this RTL because direct targets are PC+imm and always match.
//  * cp_queue_occ = ceil(q_ocpd_h / 2) words, capped at 4 (plan reports queue occupancy in
//    words for a 4-word queue, RTL q_ocpd_h is in halfwords).
//  * cp_btb_safe is the observed BTB entry safe bit, including on a miss (entry at the
//    same index with a different tag), which is what makes miss x safe reachable.
//  * cp_mispred/ras/ibtb classification uses observed EXU resolution + carried predictions.
//  * CG-07 alias counts use a TB-side table of observed retired control-transfer PCs
//    (distinct sites per BTB/BHT index/word); addr_dist is the nearest other site.
//  * CG-08 fetch_state: data = imem_resp_vd; wait_imem = fetch active, no handshake and no
//    response; idle = otherwise.  stall_imem/dmem from observed waits.
//  * CG-09 is sampled once from the build configuration (one build = one config point).
//  * CG-10 is sampled once per run in report_phase: workload from +BPU_WORKLOAD (default
//    `isa`), mpki/ipc from observed instret/mispredict/cycles, delta from
//    +BPU_BASE_CYCLES when supplied (otherwise the delta bin is not hit).
//  * CG-11 samples the reset-release event; mid-run reset injection (T-C32) is not part
//    of the current core flow so only POR/early/clean are expected until that test exists.
//  * CG-12 illegal_class is an approximation from the trapped instruction bits
//    (raw_zero/raw_all1/known-opcode-funct3/unknown-opcode).
//  * CG-13 target_var counts distinct resolved targets per indirect site seen in training
//    events; query samples before the first training carry no target-var hit.

`include "scr1_arch_description.svh"
package bp_cov_pkg;
    import bp_ref_pkg::*;

    class bp_pred_cov;
        // ---------------- configuration / counters / state
        bp_cfg       cfg;
        int unsigned n_cycles, n_instret, n_mispred;
        int unsigned n_samp01, n_samp02, n_samp03, n_samp04, n_samp05, n_samp06;
        int unsigned n_samp07, n_samp08, n_samp09, n_samp10, n_samp11, n_samp12, n_samp13;
        bit          prev_rst;
        bit          in_reset;
        bit          first_reset_done;
        int          reset_kind_s, reset_stage_s, reset_before_s;
        bit          in_trap;
        bit          ever_steered;
        bit          prog_done;

        // pending RAS updates (for wrong-path re-sample)
        typedef struct {
            bit [31:0] pc;
            int        ev_kind;
            int        db, da;
            int        call_k, ret_k;
            bit        ovf, udf;
        } ras_pend_t;
        ras_pend_t ras_pend[$];

        // pending steers (for commit/misfetch/abort outcomes)
        typedef struct {
            int cls;
            bit safe;
            bit rvc;
            bit pc1;
            int occ;
            bit stalled;
            bit high;
        } steer_pend_t;
        steer_pend_t steer_pend[$];

        // observed branch sites / IBTB sites / target history
        bit [31:0] sites[$];
        bit [31:0] ibtb_sites[$];
        bit [31:0] tgt_pc[$];
        bit [31:0] tgt_val[$];
        // instruction history: head-consumed PC -> instruction bits (for trap/illegal)
        bit [31:0] pc2instr[bit [31:0]];
        bit [31:0] last_fetch_pc;
        int        cg01_class_cache;
        int        cg01_off_cache;
        bit        cg01_rvc_cache;
        bit        cg01_found_cache;

        // ================================================================ CG-01
        int f1_class, f1_off, f1_dir, f1_hit, f1_safe, f1_gate, f1_steer;
        covergroup cg_pred_fetch;
            option.per_instance = 1;
            cp_instr_class: coverpoint f1_class {
                bins cond_rvi = {0}; bins cond_rvc = {1}; bins jal = {2}; bins cjal = {3};
                bins cj = {4}; bins jalr = {5}; bins cjr = {6}; bins cjalr = {7};
                bins non_ctrl = {8};
            }
            cp_pc_offset: coverpoint f1_off { bins aligned4 = {0}; bins halfword2 = {2}; }
            cp_dir_pred: coverpoint f1_dir { bins not_taken = {0}; bins taken = {1}; }
            cp_btb_hit: coverpoint f1_hit { bins miss = {0}; bins hit = {1}; }
            cp_btb_safe: coverpoint f1_safe { bins unsafe = {0}; bins safe = {1}; }
            cp_dir_gate: coverpoint f1_gate {
                bins cond_bht_taken = {0}; bins cond_bht_not_taken = {1};
                bins cond_bht_untrained = {2}; bins jump = {3}; bins not_applicable = {4};
            }
            cp_steer: coverpoint f1_steer { bins no_steer = {0}; bins steer = {1}; }
            x_instr_dir: cross cp_instr_class, cp_dir_pred;
            x_btb_hit_safe: cross cp_btb_hit, cp_btb_safe;
            x_steer_dir: cross cp_steer, cp_dir_pred;
            x_pc_off_instr: cross cp_pc_offset, cp_instr_class;
        endgroup

        // ================================================================ CG-02
        int f2_class, f2_dir, f2_src, f2_steered, f2_high, f2_action;
        covergroup cg_head_predict;
            option.per_instance = 1;
            cp_head_class: coverpoint f2_class {
                bins cond_rvi = {0}; bins cond_rvc = {1}; bins jal = {2}; bins cjal = {3};
                bins cj = {4}; bins jalr = {5}; bins cjr = {6}; bins cjalr = {7};
            }
            cp_head_dir: coverpoint f2_dir { bins not_taken = {0}; bins taken = {1}; }
            cp_head_src: coverpoint f2_src {
                bins btf_static = {0}; bins bht = {1}; bins ras = {2}; bins btb_cond = {3};
                bins none = {4}; bins ibtb = {5};
            }
            cp_steered: coverpoint f2_steered { bins no = {0}; bins yes = {1}; }
            cp_entered_high: coverpoint f2_high { bins no = {0}; bins yes = {1}; }
            cp_head_action: coverpoint f2_action {
                bins no_redirect = {0}; bins redirect_taken = {1};
                bins steer_commit = {2}; bins steer_misfetch = {3};
            }
            x_head_class_action: cross cp_head_class, cp_head_action;
            x_steered_action: cross cp_steered, cp_head_action;
            x_high_class: cross cp_entered_high, cp_head_class;
            x_src_dir: cross cp_head_src, cp_head_dir;
        endgroup

        // ================================================================ CG-03
        int f3_class, f3_actual, f3_pred, f3_bht_state, f3_bht_next, f3_btb_action;
        int f3_mispred, f3_ras_hit;
        covergroup cg_resolve_train;
            option.per_instance = 1;
            cp_class: coverpoint f3_class {
                bins cond_rvi = {0}; bins cond_rvc = {1}; bins jal = {2}; bins cjal = {3};
                bins cj = {4}; bins jalr = {5}; bins cjr = {6}; bins cjalr = {7};
                bins call = {8}; bins ret = {9};
            }
            cp_actual: coverpoint f3_actual { bins not_taken = {0}; bins taken = {1}; }
            cp_pred: coverpoint f3_pred { bins not_taken = {0}; bins taken = {1}; }
            cp_bht_state: coverpoint f3_bht_state {
                bins untrained = {0}; bins s00 = {1}; bins s01 = {2}; bins s10 = {3};
                bins s11 = {4};
            }
            cp_bht_next: coverpoint f3_bht_next {
                bins warm_taken = {0}; bins warm_nt = {1}; bins inc_01_10 = {2};
                bins inc_10_11 = {3}; bins dec_10_01 = {4}; bins dec_01_00 = {5};
                bins sat_11_taken = {6}; bins sat_00_nt = {7};
                bins inc_00_01 = {8}; bins dec_11_10 = {9};
            }
            cp_btb_action: coverpoint f3_btb_action {
                bins none = {0}; bins allocate = {1}; bins update = {2}; bins keep = {3};
            }
            cp_mispred: coverpoint f3_mispred {
                bins none = {0}; bins direction = {1}; bins target = {2};
                bins return_m = {3}; bins indirect = {4};
            }
            cp_ras_hit: coverpoint f3_ras_hit { bins na = {0}; bins hit = {1}; bins miss = {2}; }
            x_class_actual: cross cp_class, cp_actual;
            x_class_pred: cross cp_class, cp_pred;
            x_class_mispred: cross cp_class, cp_mispred;
            x_bht_state_actual: cross cp_bht_state, cp_actual;
            x_btb_action_class: cross cp_btb_action, cp_class;
        endgroup

        // ================================================================ CG-04
        int f4_issued, f4_class, f4_outcome, f4_safe, f4_rvc, f4_pc1, f4_occ, f4_stall, f4_high;
        covergroup cg_steer;
            option.per_instance = 1;
            cp_steer_issued: coverpoint f4_issued { bins no = {0}; bins yes = {1}; }
            cp_steer_class: coverpoint f4_class {
                bins btb_safe = {0}; bins rviun_straddle = {1}; bins rvclo_low = {2};
                bins none = {3};
            }
            cp_outcome: coverpoint f4_outcome {
                bins commit = {0}; bins misfetch = {1}; bins aborted = {2};
            }
            cp_safe: coverpoint f4_safe { bins unsafe = {0}; bins safe = {1}; }
            cp_rvc: coverpoint f4_rvc { bins rvi = {0}; bins rvc = {1}; }
            cp_pc1: coverpoint f4_pc1 { bins p0 = {0}; bins p1 = {1}; }
            cp_queue_occ: coverpoint f4_occ {
                bins q0 = {0}; bins q1 = {1}; bins q2 = {2}; bins q3 = {3}; bins q4 = {4};
            }
            cp_stall: coverpoint f4_stall { bins none = {0}; bins imem_wait = {1}; }
            cp_entered_high: coverpoint f4_high { bins no = {0}; bins yes = {1}; }
            x_class_outcome: cross cp_steer_class, cp_outcome;
            x_rvc_pc1_class: cross cp_rvc, cp_pc1, cp_steer_class;
            x_occ_issued: cross cp_queue_occ, cp_steer_issued;
            x_stall_issued: cross cp_stall, cp_steer_issued;
            x_high_class: cross cp_entered_high, cp_steer_class;
        endgroup

        // ================================================================ CG-05
        int f5_event, f5_db, f5_da, f5_call, f5_ret, f5_ovf, f5_udf, f5_wp;
        covergroup cg_ras;
            option.per_instance = 1;
            cp_event: coverpoint f5_event {
                bins none = {0}; bins push = {1}; bins pop = {2}; bins push_and_pop = {3};
            }
            cp_depth_before: coverpoint f5_db {
                bins d0 = {0}; bins d1 = {1}; bins d2 = {2}; bins d3 = {3}; bins d4 = {4};
            }
            cp_depth_after: coverpoint f5_da {
                bins d0 = {0}; bins d1 = {1}; bins d2 = {2}; bins d3 = {3}; bins d4 = {4};
            }
            cp_call_kind: coverpoint f5_call {
                bins jal_x1 = {0}; bins jal_x5 = {1}; bins jalr_x1 = {2};
                bins jalr_x5 = {3}; bins cjal = {4}; bins cjalr = {5};
            }
            cp_ret_kind: coverpoint f5_ret {
                bins jalr_x1 = {0}; bins jalr_x5 = {1}; bins cjr_x1 = {2}; bins cjr_x5 = {3};
            }
            cp_overflow: coverpoint f5_ovf { bins no = {0}; bins yes = {1}; }
            cp_underflow: coverpoint f5_udf { bins no = {0}; bins yes = {1}; }
            cp_wrong_path_update: coverpoint f5_wp { bins no = {0}; bins yes = {1}; }
            x_call_depth: cross cp_call_kind, cp_depth_before;
            x_ret_depth: cross cp_ret_kind, cp_depth_before;
            x_event_depth: cross cp_event, cp_depth_before;
        endgroup

        // ================================================================ CG-06
        int f6_reason, f6_prio, f6_align, f6_dist, f6_pcoff, f6_occ, f6_intrap;
        covergroup cg_redirect;
            option.per_instance = 1;
            cp_reason: coverpoint f6_reason {
                bins exu_dir = {0}; bins exu_target = {1}; bins exu_ret = {2};
                bins exu_indirect = {3}; bins pred_head_taken = {4};
                bins steer_misfetch = {5}; bins trap = {6}; bins flush = {7};
            }
            cp_priority: coverpoint f6_prio {
                bins only_bpu = {0}; bins only_exu = {1}; bins exu_and_bpu = {2};
            }
            cp_target_align: coverpoint f6_align { bins halfword = {0}; bins word = {1}; }
            cp_dist: coverpoint f6_dist {
                bins lt16 = {0}; bins d16_255 = {1}; bins d256_4095 = {2};
                bins ge4096 = {3};
            }
            cp_pc_offset: coverpoint f6_pcoff { bins p0 = {0}; bins p2 = {2}; }
            cp_queue_occ: coverpoint f6_occ {
                bins q0 = {0}; bins q1 = {1}; bins q2 = {2}; bins q3 = {3}; bins q4 = {4};
            }
            cp_in_trap: coverpoint f6_intrap { bins no = {0}; bins yes = {1}; }
            x_reason_prio: cross cp_reason, cp_priority;
            x_reason_align: cross cp_reason, cp_target_align;
            x_reason_pcoff: cross cp_reason, cp_pc_offset;
            x_reason_occ: cross cp_reason, cp_queue_occ;
        endgroup

        // ================================================================ CG-07
        int f7_btb_n, f7_tag, f7_bht_n, f7_word, f7_dist;
        covergroup cg_alias;
            option.per_instance = 1;
            cp_btb_same_idx_branches: coverpoint f7_btb_n {
                bins n1 = {1}; bins n2 = {2}; bins n3 = {3}; bins n4plus = {4};
            }
            cp_btb_hit_miss_by_tag: coverpoint f7_tag { bins hit_tag = {0}; bins miss_tag = {1}; }
            cp_bht_same_idx: coverpoint f7_bht_n {
                bins n1 = {1}; bins n2 = {2}; bins n3_4 = {3}; bins n5plus = {4};
            }
            cp_same_word_branches: coverpoint f7_word { bins n1 = {1}; bins n2 = {2}; }
            cp_addr_dist: coverpoint f7_dist {
                bins lt256 = {0}; bins d256_1k = {1}; bins d1k_4k = {2}; bins ge4k = {3};
            }
            x_btb_n_tag: cross cp_btb_same_idx_branches, cp_btb_hit_miss_by_tag;
            x_bht_n_btb_n: cross cp_bht_same_idx, cp_btb_same_idx_branches;
        endgroup

        // ================================================================ CG-08
        int f8_occ, f8_fstate, f8_stall, f8_high, f8_cross, f8_pcoff, f8_flush_full;
        covergroup cg_ifu_if;
            option.per_instance = 1;
            cp_queue_occ: coverpoint f8_occ {
                bins q0 = {0}; bins q1 = {1}; bins q2 = {2}; bins q3 = {3}; bins q4 = {4};
            }
            cp_fetch_state: coverpoint f8_fstate {
                bins idle = {0}; bins wait_imem = {1}; bins data = {2};
            }
            cp_stall: coverpoint f8_stall {
                bins none = {0}; bins imem = {1}; bins dmem = {2};
            }
            cp_entered_high: coverpoint f8_high { bins h0 = {0}; bins h1 = {1}; }
            cp_cross_word: coverpoint f8_cross { bins no = {0}; bins yes = {1}; }
            cp_pc_offset: coverpoint f8_pcoff { bins p0 = {0}; bins p2 = {2}; }
            cp_flush_while_full: coverpoint f8_flush_full { bins no = {0}; bins yes = {1}; }
            x_occ_high: cross cp_queue_occ, cp_entered_high;
            x_stall_flush: cross cp_stall, cp_flush_while_full;
            x_pcoff_cross: cross cp_pc_offset, cp_cross_word;
        endgroup

        // ================================================================ CG-09
        int f9_bpred, f9_dynamic, f9_ras, f9_btb, f9_ibtb;
        int f9_bht_size, f9_btb_size, f9_ras_depth, f9_queue_depth;
        covergroup cg_config;
            option.per_instance = 1;
            cp_bpred: coverpoint f9_bpred { bins off = {0}; bins on = {1}; }
            cp_dynamic: coverpoint f9_dynamic { bins off = {0}; bins on = {1}; }
            cp_ras: coverpoint f9_ras { bins off = {0}; bins on = {1}; }
            cp_btb: coverpoint f9_btb { bins off = {0}; bins on = {1}; }
            cp_bht_size: coverpoint f9_bht_size {
                bins s16 = {16}; bins s128 = {128}; bins s1024 = {1024}; bins s4096 = {4096};
            }
            cp_btb_size: coverpoint f9_btb_size {
                bins s16 = {16}; bins s64 = {64}; bins s256 = {256};
            }
            cp_ras_depth: coverpoint f9_ras_depth {
                bins d2 = {2}; bins d4 = {4}; bins d8 = {8};
            }
            cp_queue_depth: coverpoint f9_queue_depth { bins q2 = {2}; bins q4 = {4}; }
            cp_ibtb: coverpoint f9_ibtb { bins off = {0}; bins on = {1}; }
            x_bpred_dynamic: cross cp_bpred, cp_dynamic;
            x_bpred_btb: cross cp_bpred, cp_btb;
            x_bpred_ras: cross cp_bpred, cp_ras;
        endgroup

        // ================================================================ CG-10
        int f10_workload, f10_mpki, f10_delta, f10_ipc;
        covergroup cg_perf;
            option.per_instance = 1;
            cp_workload: coverpoint f10_workload {
                bins loops = {0}; bins pattern = {1}; bins callret = {2}; bins sort = {3};
                bins mix = {4}; bins lfsr = {5}; bins stress = {6}; bins coremark = {7};
                bins embench = {8}; bins isa = {9};
            }
            cp_mpki: coverpoint f10_mpki {
                bins m0_5 = {0}; bins m5_10 = {1}; bins m10_25 = {2}; bins m25_50 = {3};
                bins m50_100 = {4}; bins m100p = {5};
            }
            cp_delta_cycles: coverpoint f10_delta {
                bins lt_m10 = {0}; bins m10_m5 = {1}; bins m5_0 = {2}; bins p0_5 = {3};
                bins gt_p5 = {4};
            }
            cp_ipc: coverpoint f10_ipc {
                bins lt_0p5 = {0}; bins i0p5_0p7 = {1}; bins i0p7_0p9 = {2};
                bins i0p9_1p0 = {3}; bins gt_1p0 = {4};
            }
            x_workload_delta: cross cp_workload, cp_delta_cycles;
            x_workload_mpki: cross cp_workload, cp_mpki;
        endgroup

        // ================================================================ CG-11
        int f11_kind, f11_stage, f11_before, f11_after;
        covergroup cg_reset_init;
            option.per_instance = 1;
            cp_reset_kind: coverpoint f11_kind { bins por = {0}; bins warm = {1}; }
            cp_stage: coverpoint f11_stage { bins early = {0}; bins mid = {1}; bins late = {2}; }
            cp_state_before: coverpoint f11_before {
                bins clean = {0}; bins trained = {1}; bins steered = {2};
            }
            cp_after: coverpoint f11_after { bins clean = {0}; bins x_free = {1}; }
            x_kind_stage: cross cp_reset_kind, cp_stage;
            x_stage_before: cross cp_stage, cp_state_before;
        endgroup

        // ================================================================ CG-12
        int f12_illegal, f12_misalign, f12_stall, f12_trap;
        covergroup cg_err_neg;
            option.per_instance = 1;
            cp_illegal_class: coverpoint f12_illegal {
                bins raw_zero = {0}; bins raw_all1 = {1}; bins illegal_funct3 = {2};
                bins illegal_opcode = {3};
            }
            cp_misaligned: coverpoint f12_misalign { bins target_2 = {0}; bins other = {1}; }
            cp_stall_kind: coverpoint f12_stall {
                bins imem_stall = {0}; bins dmem_stall = {1}; bins both = {2};
            }
            cp_trap_kind: coverpoint f12_trap {
                bins ecall = {0}; bins ebreak = {1}; bins illegal = {2}; bins fence_i = {3};
            }
        endgroup

        // ================================================================ CG-13
        int f13_class, f13_hit, f13_prio, f13_alias, f13_tvar, f13_half;
        covergroup cg_ibtb;
            option.per_instance = 1;
            cp_ibtb_class: coverpoint f13_class {
                bins indirect_jalr = {0}; bins indirect_cjr = {1}; bins indirect_cjalr = {2};
                bins return_k = {3}; bins other = {4};
            }
            cp_ibtb_hit: coverpoint f13_hit { bins miss = {0}; bins hit = {1}; }
            cp_ibtb_priority: coverpoint f13_prio {
                bins ras_wins = {0}; bins ibtb_wins = {1}; bins btb_wins = {2};
                bins none = {3};
            }
            cp_ibtb_index_alias: coverpoint f13_alias {
                bins a1 = {1}; bins a2 = {2}; bins a3_4 = {3}; bins a5plus = {4};
            }
            cp_ibtb_target_var: coverpoint f13_tvar {
                bins v1 = {1}; bins v2 = {2}; bins v3plus = {3};
            }
            cp_ibtb_halfword_pc: coverpoint f13_half {
                bins aligned4 = {0}; bins halfword2 = {1};
            }
            x_class_hit: cross cp_ibtb_class, cp_ibtb_hit;
            x_hit_prio: cross cp_ibtb_hit, cp_ibtb_priority;
        endgroup

        // ================================================================ new
        function new(bp_cfg c);
            cfg = c;
            cg_pred_fetch   = new();
            cg_head_predict = new();
            cg_resolve_train= new();
            cg_steer        = new();
            cg_ras          = new();
            cg_redirect     = new();
            cg_alias        = new();
            cg_ifu_if       = new();
            cg_config       = new();
            cg_perf         = new();
            cg_reset_init   = new();
            cg_err_neg      = new();
            cg_ibtb         = new();
            prev_rst = 1'b0; in_reset = 1'b0; first_reset_done = 1'b0;
            in_trap = 1'b0; ever_steered = 1'b0; prog_done = 1'b0;
            reset_kind_s = 0; reset_stage_s = 0; reset_before_s = 0;
            sample_config();
        endfunction

        // ================================================================ helpers
        function automatic int ctrl9(bit [31:0] instr, bit rvc);
            // returns 0 cond_rvi,1 cond_rvc,2 jal,3 cjal,4 cj,5 jalr,6 cjr,7 cjalr,8 non_ctrl
            if (!rvc) begin
                case (instr[6:0])
                    7'b1100011: return 0;
                    7'b1101111: return 2;
                    7'b1100111: return 5;
                    default:    return 8;
                endcase
            end else begin
                if (instr[1:0] == 2'b01) begin
                    case (instr[15:13])
                        3'b110, 3'b111: return 1;
                        3'b001: return 3;
                        3'b101: return 4;
                        default: return 8;
                    endcase
                end else if (instr[1:0] == 2'b10) begin
                    if (instr[15:13] == 3'b100 && instr[6:2] == 5'd0 && instr[11:7] != 5'd0) begin
                        if (instr[12]) return 7; else return 6;
                    end
                    return 8;
                end
                return 8;
            end
        endfunction

        function automatic int ctrl10_exu(bit br, bit jm, bit sum2, bit rvc,
                                          bit [4:0] rd, bit [4:0] rs1);
            bit rd_link  = (rd == 5'd1) || (rd == 5'd5);
            bit rs1_link = (rs1 == 5'd1) || (rs1 == 5'd5);
            if (br) return rvc ? 1 : 0;
            if (!jm) return -1;
            if (sum2) begin // REG_IMM -> indirect
                if (rvc) begin
                    if (rd == 5'd1) return 7;              // c.jalr
                    return 6;                              // c.jr
                end else begin
                    if (rd_link) return 8;                 // call
                    if (rs1_link) return 9;                // ret
                    return 5;                              // jalr
                end
            end else begin // PC_IMM direct
                if (rvc) return (rd == 5'd1) ? 3 : 4;      // c.jal / c.j
                return rd_link ? 8 : 2;                    // call / jal
            end
        endfunction

        function automatic bit exu_is_return(bit jm, bit sum2, bit rvc,
                                             bit [4:0] rd, bit [4:0] rs1);
            bit rd_link  = (rd == 5'd1) || (rd == 5'd5);
            bit rs1_link = (rs1 == 5'd1) || (rs1 == 5'd5);
            if (!jm || !sum2) return 1'b0;
            if (!rvc) return rs1_link && !rd_link;
            return (rd != 5'd1) && rs1_link; // c.jr x1/x5 (c.jalr has rd=1)
        endfunction

        function automatic int call_kind(bit [31:0] instr);
            bit rvc = (instr[1:0] != 2'b11);
            bit [4:0] rd = instr[11:7], rs1 = instr[19:15];
            if (!rvc) begin
                if (instr[6:0] == 7'b1101111 && (rd == 5'd1 || rd == 5'd5))
                    return (rd == 5'd1) ? 0 : 1;
                if (instr[6:0] == 7'b1100111 && (rd == 5'd1 || rd == 5'd5))
                    return (rd == 5'd1) ? 2 : 3;
            end else begin
                if (instr[1:0] == 2'b01 && instr[15:13] == 3'b001) return 4; // c.jal
                if (instr[1:0] == 2'b10 && instr[15:13] == 3'b100 && instr[12] == 1'b1 &&
                    instr[11:7] != 5'd0 && instr[6:2] == 5'd0) return 5;      // c.jalr
            end
            return 99;
        endfunction

        function automatic int ret_kind(bit [31:0] instr);
            bit rvc = (instr[1:0] != 2'b11);
            bit [4:0] rd = instr[11:7], rs1 = instr[19:15];
            if (!rvc) begin
                if (instr[6:0] == 7'b1100111 && !(rd == 5'd1 || rd == 5'd5) &&
                    (rs1 == 5'd1 || rs1 == 5'd5))
                    return (rs1 == 5'd1) ? 0 : 1;
            end else begin
                if (instr[1:0] == 2'b10 && instr[15:13] == 3'b100 && instr[12] == 1'b0 &&
                    instr[11:7] != 5'd0 && instr[6:2] == 5'd0) begin
                    if (instr[11:7] == 5'd1) return 2;
                    if (instr[11:7] == 5'd5) return 3;
                end
            end
            return 99;
        endfunction

        function automatic int ibtb_class_head(bit [31:0] instr);
            bit rvc = (instr[1:0] != 2'b11);
            bit [4:0] rd = instr[11:7], rs1 = instr[19:15];
            if (!rvc) begin
                if (instr[6:0] == 7'b1100111) begin
                    if ((rs1 == 5'd1 || rs1 == 5'd5) && !(rd == 5'd1 || rd == 5'd5))
                        return 3; // return
                    return 0;     // indirect jalr (incl. call)
                end
            end else if (instr[1:0] == 2'b10 && instr[15:13] == 3'b100 &&
                         instr[11:7] != 5'd0 && instr[6:2] == 5'd0) begin
                if (instr[12]) return 2; // c.jalr
                if (instr[11:7] == 5'd1 || instr[11:7] == 5'd5) return 3; // return
                return 1; // indirect c.jr
            end
            return 4; // other
        endfunction

        function automatic int ibtb_class_exu(bit jm, bit sum2, bit rvc,
                                              bit [4:0] rd, bit [4:0] rs1);
            bit rd_link  = (rd == 5'd1) || (rd == 5'd5);
            bit rs1_link = (rs1 == 5'd1) || (rs1 == 5'd5);
            if (!jm || !sum2) return 4;
            if (rvc) begin
                if (rd == 5'd1) return 2;           // c.jalr
                if (rs1_link) return 3;             // c.jr x1/x5 return
                return 1;                           // indirect c.jr
            end
            if (rs1_link && !rd_link) return 3;     // return
            return 0;                               // indirect jalr
        endfunction

        function automatic int illegal_enc_class(bit [31:0] instr);
            bit rvc = (instr[1:0] != 2'b11);
            bit [6:0] op = instr[6:0];
            // raw all-zero / all-one patterns
            if (instr == 32'h0000_0000) return 0;
            if (instr == 32'hFFFF_FFFF) return 1;
            if (rvc && (instr[15:0] == 16'h0000)) return 0;
            if (rvc && (instr[15:0] == 16'hFFFF)) return 1;
            if (!rvc) begin
                case (op)
                    7'b0000011, 7'b0001111, 7'b0010011, 7'b0010111, 7'b0100011,
                    7'b0110011, 7'b0110111, 7'b1100011, 7'b1100111, 7'b1101111,
                    7'b1110011, 7'b0101111: return 2; // known opcode, illegal funct3/funct7
                    default: return 3;                // unknown opcode
                endcase
            end else begin
                if (instr[1:0] == 2'b00 || instr[1:0] == 2'b01 || instr[1:0] == 2'b10)
                    return 2;
                return 3;
            end
        endfunction

        function automatic int q_occ(bit [4:0] ocpd_h);
            int w = (ocpd_h + 1) >> 1;
            if (w > 4) w = 4;
            return w;
        endfunction

        function automatic int ras_depth(bp_ref_model m);
            int d = 0;
            for (int i = 0; i < m.ras_d; i++) if (m.ras_valid[i]) d++;
            return d;
        endfunction

        function automatic bit model_clean(bp_ref_model m);
            for (int i = 0; i < m.bht_n; i++) if (m.bht_valid[i]) return 1'b0;
            for (int i = 0; i < m.btb_n; i++) if (m.btb_valid[i]) return 1'b0;
            for (int i = 0; i < m.ibtb_n; i++) if (m.ibtb_valid[i]) return 1'b0;
            for (int i = 0; i < m.ras_d; i++) if (m.ras_valid[i]) return 1'b0;
            return 1'b1;
        endfunction

        function automatic int state_before_class(bp_ref_model m);
            bit trained = 1'b0;
            for (int i = 0; i < m.bht_n; i++) if (m.bht_valid[i]) trained = 1'b1;
            for (int i = 0; i < m.btb_n; i++) if (m.btb_valid[i]) trained = 1'b1;
            for (int i = 0; i < m.ras_d; i++) if (m.ras_valid[i]) trained = 1'b1;
            if (ever_steered) return 2;
            if (trained) return 1;
            return 0;
        endfunction

        function automatic int ibtb_alias_count(bp_ref_model m, bit [31:0] pc);
            int idx = m.ibtb_idx(pc);
            int n = 0;
            for (int i = 0; i < ibtb_sites.size(); i++)
                if (m.ibtb_idx(ibtb_sites[i]) == idx) n++;
            return (n == 0) ? 1 : n;
        endfunction

        function automatic void note_ibtb_site(bp_ref_model m, bit [31:0] pc);
            bit found = 0;
            for (int i = 0; i < ibtb_sites.size(); i++)
                if (ibtb_sites[i] == pc) begin found = 1; break; end
            if (!found) ibtb_sites.push_back(pc);
        endfunction

        function automatic int tgt_var_count(bit [31:0] pc, bit add, bit [31:0] tgt);
            int n = 0;
            bit found = 0;
            if (add) begin
                for (int i = 0; i < tgt_pc.size(); i++)
                    if (tgt_pc[i] == pc && tgt_val[i] == tgt) begin found = 1; break; end
                if (!found) begin tgt_pc.push_back(pc); tgt_val.push_back(tgt); end
            end
            for (int i = 0; i < tgt_pc.size(); i++)
                if (tgt_pc[i] == pc) n++;
            return n;
        endfunction

        function automatic void note_branch_site(bit [31:0] pc);
            bit found = 0;
            for (int i = 0; i < sites.size(); i++)
                if (sites[i] == pc) begin found = 1; break; end
            if (!found) sites.push_back(pc);
        endfunction

        // fetch instruction assembly and search for the control transfer in the word
        function automatic void fetch_decode(bit [31:0] w0, bit [31:0] w1,
                                             bit entered_high,
                                             output int cls, output int off,
                                             output bit rvc, output bit found);
            bit [31:0] ins;
            bit r;
            int c;
            found = 1'b0; cls = 8; off = entered_high ? 2 : 0; rvc = 1'b0;
            if (entered_high) begin
                r = (w0[17:16] != 2'b11);
                ins = r ? {16'd0, w0[31:16]} : {w1[15:0], w0[31:16]};
                c = ctrl9(ins, r);
                off = 2; rvc = r;
                if (c != 8) begin found = 1'b1; cls = c; end
                return;
            end
            // low halfword first
            if (w0[1:0] != 2'b11) begin
                c = ctrl9(w0, 1'b1);
                if (c != 8) begin found = 1'b1; cls = c; off = 0; rvc = 1'b1; return; end
                // second instruction in the same word at offset 2
                r = (w0[17:16] != 2'b11);
                ins = r ? {16'd0, w0[31:16]} : {w1[15:0], w0[31:16]};
                c = ctrl9(ins, r);
                if (c != 8) begin found = 1'b1; cls = c; off = 2; rvc = r; return; end
                cls = 8; off = 0; rvc = 1'b1; return;
            end else begin
                c = ctrl9(w0, 1'b0);
                off = 0; rvc = 1'b0;
                if (c != 8) begin found = 1'b1; cls = c; return; end
                return;
            end
        endfunction

        // ================================================================ config
        function void sample_config();
            f9_bpred = 0; f9_dynamic = 0; f9_ras = 0; f9_btb = 0; f9_ibtb = 0;
`ifdef SCR1_BPRED_EN
            f9_bpred = 1;
`endif
`ifdef SCR1_BP_DYNAMIC
            f9_dynamic = 1;
`endif
`ifdef SCR1_BP_RAS_EN
            f9_ras = 1;
`endif
`ifdef SCR1_BP_BTB
            f9_btb = 1;
`endif
`ifdef SCR1_BP_IBTB
            f9_ibtb = 1;
`endif
            f9_bht_size = cfg.bht_size;
            f9_btb_size = cfg.btb_size;
            f9_ras_depth = cfg.ras_depth;
            f9_queue_depth = cfg.queue_depth;
            n_samp09++;
            cg_config.sample();
        endfunction

        // ================================================================ reset
        bit clean_after_reset_flag, x_free_after_reset_flag;
        function void sample_reset();
            f11_kind = reset_kind_s; f11_stage = reset_stage_s; f11_before = reset_before_s;
            // after=clean only if the post-reset clean state holds (expected)
            if (clean_after_reset_flag) begin
                f11_after = 0; n_samp11++; cg_reset_init.sample();
            end
            if (x_free_after_reset_flag) begin
                f11_after = 1; n_samp11++; cg_reset_init.sample();
            end
        endfunction

        // ================================================================ main negedge sampler
        function void sample_cycle(virtual pred_if vif, bp_ref_model m);
            int occ;
            bit rst;
            logic rst_l;
            // ---------------- reset handling
            rst_l = vif.rst_n;
            rst = (rst_l === 1'b1);
            if (!rst) begin
                if (!in_reset) begin
                    in_reset = 1'b1;
                    reset_before_s = state_before_class(m);
                    reset_stage_s = (n_instret == 0) ? 0 : (prog_done ? 2 : 1);
                    reset_kind_s = first_reset_done ? 1 : 0;
                end
                prev_rst = rst;
                return;
            end else if (in_reset) begin
                // reset release: sample the reset event before clearing run-local state
                clean_after_reset_flag = model_clean(m);
                // BTB data arrays (safe/is_cond/rvclo/target) are intentionally
                // unreset in the RTL; X-free after reset is checked on valid-gated
                // outputs and the architectural control context instead.
                x_free_after_reset_flag = !$isunknown({vif.head_pc, vif.head_vd,
                    vif.head_consumed, vif.btb_hit, vif.btb_steer_req,
                    vif.bht_valid, vif.ras_valid, vif.ibtb_hit,
                    vif.bp_any_taken, vif.bp_redirect_req});
                sample_reset();
                in_reset = 1'b0; first_reset_done = 1'b1;
                ras_pend.delete(); steer_pend.delete();
                in_trap = 1'b0;
            end
            prev_rst = rst;

            if (vif.instret === 1'b1) n_instret++;
            if (vif.instret === 1'b1 && vif.mispredict === 1'b1) n_mispred++;
            n_cycles++;
            occ = q_occ(vif.q_ocpd_h);

            // capture instruction history for trap/illegal classification
            if (vif.head_consumed === 1'b1)
                pc2instr[vif.head_pc] = vif.head_instr;
            // program-completion marker: the architectural SIM_EXIT self-loop at PC 0xF8
            // retires as a jump.  Used only to classify a following reset as CG-11 `late`.
            if (vif.instret === 1'b1 && vif.exu_pc === 32'h0000_00F8)
                prog_done = 1'b1;

            // ---------------- CG-01 fetch prediction / steer decision
            // (a fetch handshake without a simultaneous architectural/predictor redirect;
            //  redirect cycles issue no steer and are counted by CG-06)
            if (vif.handshake === 1'b1 && vif.fsm_fetch === 1'b1 &&
                vif.pc_new_req_i2 !== 1'b1) begin
                int cls, off; bit rvc, found;
                bit btb_hit, btb_safe, btb_cond, btb_rvclo, dir_pred;
                int gate;
                bit steer_issue;
                fetch_decode(vif.fetch_instr, vif.fetch_instr_next, vif.entered_high,
                             cls, off, rvc, found);
                btb_hit  = (vif.btb_hit === 1'b1);
                btb_safe = (vif.btb_safe === 1'b1);
                btb_cond = (vif.btb_is_cond === 1'b1);
                btb_rvclo= (vif.btb_rvclo === 1'b1);
                if (btb_hit) begin
                    if (btb_cond) dir_pred = ((vif.bht_valid2 === 1'b1) && (vif.bht_taken2 === 1'b1));
                    else          dir_pred = 1'b1;
                end else dir_pred = 1'b0;
                if (btb_hit) begin
                    if (btb_cond) begin
                        if (vif.bht_valid2 !== 1'b1) gate = 2;
                        else if (vif.bht_taken2 === 1'b1) gate = 0;
                        else gate = 1;
                    end else gate = 3;
                end else gate = 4;
                steer_issue = ((vif.btb_steer_req === 1'b1) || (vif.btb_straddle_arm === 1'b1));
                f1_class = found ? cls : 8;
                f1_off   = found ? off : (vif.entered_high ? 2 : 0);
                f1_dir   = dir_pred;
                f1_hit   = btb_hit;
                f1_safe  = btb_safe;
                f1_gate  = gate;
                f1_steer = steer_issue;
                n_samp01++; cg_pred_fetch.sample();
                if (steer_issue) ever_steered = 1'b1;

                // CG-04 issue / no-steer decision and pending tracker
                begin
                    int sclass;
                    bit srvc, spc1;
                    if (btb_hit) begin
                        if (btb_safe) sclass = 0;
                        else if (btb_rvclo) sclass = 2;
                        else if (vif.btb_straddle_steerable === 1'b1) sclass = 1;
                        else sclass = 3;
                    end else sclass = 3;
                    srvc = rvc; spc1 = off[1];
                    if (steer_issue) begin
                        f4_issued = 1; f4_class = sclass; f4_outcome = 99;
                        f4_safe = btb_safe; f4_rvc = srvc; f4_pc1 = spc1;
                        f4_occ = occ; f4_stall = 0; f4_high = vif.entered_high;
                        n_samp04++; cg_steer.sample();
                        begin
                            steer_pend_t sp;
                            sp.cls = sclass; sp.safe = btb_safe; sp.rvc = srvc; sp.pc1 = spc1;
                            sp.occ = occ; sp.stalled = 0; sp.high = vif.entered_high;
                            steer_pend.push_back(sp);
                        end
                    end else begin
                        f4_issued = 0; f4_class = sclass; f4_outcome = 99;
                        f4_safe = btb_safe; f4_rvc = srvc; f4_pc1 = spc1;
                        f4_occ = occ; f4_stall = 0; f4_high = vif.entered_high;
                        n_samp04++; cg_steer.sample();
                    end
                end
            end

            // ---------------- CG-08 fetch state / imem stall events
            begin
                bit imem_w, dmem_w;
                int fstate;
                imem_w = (vif.imem_wait === 1'b1);
                dmem_w = (vif.dmem_wait === 1'b1);
                if (vif.imem_resp_vd === 1'b1) fstate = 2;
                else if (vif.fsm_fetch === 1'b1 && vif.handshake !== 1'b1) fstate = 1;
                else fstate = 0;
                // sample on stall, response or head consumption (event-qualified)
                if (imem_w || dmem_w || vif.imem_resp_vd === 1'b1 ||
                    vif.head_consumed === 1'b1) begin
                    f8_occ = occ; f8_fstate = fstate;
                    f8_stall = (imem_w && dmem_w) ? 2 : (imem_w ? 1 : (dmem_w ? 2 : 0));
                    // CG-08 cp_stall has only none/imem/dmem: map both imem+dm to imem
                    if (f8_stall == 2 && imem_w && dmem_w) f8_stall = 1;
                    f8_high = (vif.entered_high === 1'b1);
                    if (vif.head_consumed === 1'b1) begin
                        f8_cross = (!vif.head_rvc && vif.head_pc[1]) ? 1 : 0;
                        f8_pcoff = vif.head_pc[1] ? 2 : 0;
                    end else begin
                        f8_cross = 99; f8_pcoff = 99;
                    end
                    f8_flush_full = ((vif.q_flush_req === 1'b1) &&
                                     (vif.q_ocpd_h >= 5'(8))) ? 1 : 0;
                    n_samp08++; cg_ifu_if.sample();
                end
            end

            // ---------------- CG-04 imem stall sample
            if (vif.imem_wait === 1'b1) begin
                int sclass;
                if (vif.btb_hit === 1'b1) begin
                    if (vif.btb_safe === 1'b1) sclass = 0;
                    else if (vif.btb_rvclo === 1'b1) sclass = 2;
                    else if (vif.btb_straddle_steerable === 1'b1) sclass = 1;
                    else sclass = 3;
                end else sclass = 3;
                f4_issued = 0; f4_class = sclass; f4_outcome = 99;
                f4_safe = (vif.btb_safe === 1'b1);
                f4_rvc = 99; f4_pc1 = 99;
                f4_occ = occ; f4_stall = 1; f4_high = (vif.entered_high === 1'b1);
                n_samp04++; cg_steer.sample();
            end

            // ---------------- CG-06 / CG-12 trap/fence/redirect
            begin
                bit exu_red, bpu_raw, raw_any, raw_commit, raw_misfetch;
                bit head_con;
                head_con = (vif.head_consumed === 1'b1);
                exu_red  = (vif.exu_redirect === 1'b1);
                raw_any  = (vif.bp_any_taken === 1'b1);
                raw_commit = (vif.bp_steer_commit === 1'b1);
                raw_misfetch = (vif.bp_steer_misfetch === 1'b1);
                bpu_raw = head_con && ((raw_any && !raw_commit) || raw_misfetch);
                if (exu_red || bpu_raw) begin
                    int reason, prio;
                    bit [31:0] src_pc, tgt_pc;
                    bit [31:0] diff;
                    bit is_take_trap, is_fence, is_mret;
                    is_take_trap = (vif.exu_exc_req === 1'b1 || vif.exu_take_exc === 1'b1 ||
                                    vif.exu_take_irq === 1'b1);
                    is_fence = (vif.exu_fencei === 1'b1);
                    is_mret  = (vif.exu_mret === 1'b1);
                    if (exu_red) begin
                        if (is_take_trap) reason = 6;
                        else if (is_fence || is_mret) reason = 7;
                        else if (vif.mispredict === 1'b1) begin
                            if (vif.exu_branch_req === 1'b1) reason = 0;
                            else if (vif.exu_jump_req === 1'b1 && vif.exu_sum2_op === 1'b1) begin
                                if (exu_is_return(1'b1, 1'b1, vif.exu_instr_rvc,
                                                  vif.exu_rd_addr, vif.exu_rs1_addr) ||
                                    vif.exu_bp_ras_vd === 1'b1) reason = 2;
                                else reason = 3;
                            end else reason = 1;
                        end else reason = 7;
                    end else begin
                        if (raw_misfetch) reason = 5;
                        else reason = 4;
                    end
                    if (exu_red && bpu_raw) prio = 2;
                    else if (exu_red) prio = 1;
                    else prio = 0;
                    src_pc = exu_red ? vif.exu_pc : vif.head_pc;
                    tgt_pc = vif.pc_new_i2;
                    diff = (tgt_pc >= src_pc) ? (tgt_pc - src_pc) : (src_pc - tgt_pc);
                    f6_reason = reason; f6_prio = prio;
                    f6_align = tgt_pc[1] ? 0 : 1;
                    if (diff < 16) f6_dist = 0;
                    else if (diff < 256) f6_dist = 1;
                    else if (diff < 4096) f6_dist = 2;
                    else f6_dist = 3;
                    f6_pcoff = src_pc[1] ? 2 : 0;
                    f6_occ = occ;
                    f6_intrap = in_trap ? 1 : 0;
                    n_samp06++; cg_redirect.sample();

                    if (is_take_trap && exu_red) begin
                        // CG-12 trap event
                        int tkind, iclass, mclass;
                        bit [31:0] ti;
                        tkind = 99; iclass = 99; mclass = 99;
                        case (vif.exu_exc_code)
                            4'd11: tkind = 0; // ecall
                            4'd3:  tkind = 1; // breakpoint
                            4'd2:  tkind = 2; // illegal
                            default: tkind = 99;
                        endcase
                        if (tkind == 2) begin
                            if (pc2instr.exists(vif.exu_pc)) begin
                                ti = pc2instr[vif.exu_pc];
                                iclass = illegal_enc_class(ti);
                            end
                        end
                        if (vif.exu_exc_code == 4'd0 || vif.exu_exc_code == 4'd4 ||
                            vif.exu_exc_code == 4'd6) begin
                            if (vif.exu_trap_val[1:0] == 2'b10) mclass = 0;
                            else mclass = 1;
                        end
                        f12_illegal = iclass; f12_misalign = mclass;
                        f12_stall = 99; f12_trap = tkind;
                        n_samp12++; cg_err_neg.sample();
                    end
                    if (is_fence && exu_red) begin
                        f12_illegal = 99; f12_misalign = 99; f12_stall = 99; f12_trap = 3;
                        n_samp12++; cg_err_neg.sample();
                    end
                    if (exu_red && is_take_trap) in_trap = 1'b1;
                    if (exu_red && is_mret) in_trap = 1'b0;
                end
            end

            // stall kind events for CG-12
            if (vif.imem_wait === 1'b1 || vif.dmem_wait === 1'b1) begin
                f12_illegal = 99; f12_misalign = 99; f12_trap = 99;
                if (vif.imem_wait === 1'b1 && vif.dmem_wait === 1'b1) f12_stall = 2;
                else if (vif.imem_wait === 1'b1) f12_stall = 0;
                else f12_stall = 1;
                n_samp12++; cg_err_neg.sample();
            end

            // ---------------- head-side events (consumed instruction)
            if (vif.head_consumed === 1'b1) begin
                int hcls; bit hrvc; int ck, rk;
                bp_ref_model::ctrl_class_t cc;
                bit is_ret, is_ind;
                hrvc = (vif.head_rvc === 1'b1);
                hcls = ctrl9(vif.head_instr, hrvc);
                cc = m.classify(vif.head_instr);
                is_ret = cc.is_return; is_ind = cc.is_ind;
                ck = call_kind(vif.head_instr);
                rk = ret_kind(vif.head_instr);

                // ---- CG-02 head prediction (control transfers only)
                if (hcls != 8) begin
                    bit steered;
                    int src;
                    steered = ((vif.q_steered_head === 1'b1) ||
                               (vif.q_steered_rvclo_head === 1'b1) ||
                               (vif.q_steered_straddle_head === 1'b1));
                    if (is_ret) begin
                        src = (vif.ras_predict_vd === 1'b1) ? 2 : 4;
                    end else if (is_ind) begin
                        src = (vif.ibtb_predict_vd === 1'b1) ? 5 : 4;
                    end else if (hcls == 0 || hcls == 1) begin
                        if (steered && (vif.bp_any_taken === 1'b1)) src = 3;
                        else if (vif.bht_valid === 1'b1) src = 1;
                        else src = 0;
                    end else begin
                        src = 0;
                    end
                    f2_class = hcls;
                    f2_dir = (vif.bp_any_taken === 1'b1);
                    f2_src = src;
                    f2_steered = steered;
                    // Per-head high-half indicator: `entered_high` is the alignment of the
                    // *current* fetch address, not of the word this head came from (the next
                    // fetch may already have updated it before head_consumed).  A head is in
                    // the high half exactly when its PC has bit[1] set.
                    f2_high = (vif.head_pc[1] === 1'b1);
                    if (vif.bp_steer_commit === 1'b1) f2_action = 2;
                    else if (vif.bp_steer_misfetch === 1'b1) f2_action = 3;
                    else if (vif.bp_redirect_req === 1'b1) f2_action = 1;
                    else f2_action = 0;
                    n_samp02++; cg_head_predict.sample();
                end

                // ---- CG-05 RAS event
                begin
                    bit push, pop, is_ret_attempt;
                    int db, da, ev;
                    push = (vif.ras_push === 1'b1);
                    pop  = (vif.ras_pop === 1'b1);
                    is_ret_attempt = (rk != 99) || is_ret;
                    db = ras_depth(m);
                    if (push && pop) begin
                        ev = 3;
                        da = (db == 0) ? 1 : db;
                    end else if (push) begin
                        ev = 1;
                        da = (db < m.ras_d) ? db + 1 : m.ras_d;
                    end else if (pop) begin
                        ev = 2;
                        da = (db > 0) ? db - 1 : 0;
                    end else begin
                        ev = 0;
                        da = db;
                    end
                    f5_event = ev; f5_db = db; f5_da = da;
                    f5_call = ck; f5_ret = rk;
                    f5_ovf = (push && db == m.ras_d) ? 1 : 0;
                    f5_udf = (is_ret_attempt && db == 0) ? 1 : 0;
                    f5_wp = 0;
                    n_samp05++; cg_ras.sample();
                    if (push || pop) begin
                        ras_pend_t rp;
                        rp.pc = vif.head_pc;
                        rp.ev_kind = ev; rp.db = db; rp.da = da;
                        rp.call_k = ck; rp.ret_k = rk; rp.ovf = f5_ovf; rp.udf = f5_udf;
                        ras_pend.push_back(rp);
                    end
                end

                // ---- CG-13 IBTB query at head (control transfers)
                if (hcls != 8) begin
                    int ic, prio, ali, tv;
                    bit is_ind_or_ret;
                    ic = ibtb_class_head(vif.head_instr);
                    is_ind_or_ret = (ic == 0 || ic == 1 || ic == 2 || ic == 3);
                    if (is_ind_or_ret) begin
                        note_ibtb_site(m, vif.head_pc);
                        ali = ibtb_alias_count(m, vif.head_pc);
                    end else ali = 99;
                    if (is_ret && vif.ras_predict_vd === 1'b1) prio = 0;
                    else if (is_ind && vif.ibtb_predict_vd === 1'b1) prio = 1;
                    else if (!is_ret && !is_ind && vif.bp_any_taken === 1'b1) prio = 2;
                    else prio = 3;
                    tv = tgt_var_count(vif.head_pc, 1'b0, 32'h0);
                    if (tv == 0) tv = 99;
                    else if (tv > 3) tv = 3;
                    f13_class = ic;
                    f13_hit = (vif.ibtb_hit === 1'b1);
                    f13_prio = prio;
                    f13_alias = (ali > 4) ? 4 : ali;
                    f13_tvar = tv;
                    f13_half = vif.head_pc[1] ? 1 : 0;
                    n_samp13++; cg_ibtb.sample();
                end

                // ---- CG-04 steer outcome at head
                if (vif.bp_steer_commit === 1'b1 || vif.bp_steer_misfetch === 1'b1) begin
                    int sclass;
                    if (vif.bp_rvclo_pos === 1'b1) sclass = 2;
                    else if (vif.bp_straddle_pos === 1'b1) sclass = 1;
                    else sclass = 0;
                    f4_issued = 1; f4_class = sclass;
                    f4_outcome = (vif.bp_steer_commit === 1'b1) ? 0 : 1;
                    f4_safe = (sclass == 0) ? 1 : 0;
                    f4_rvc = hrvc;
                    f4_pc1 = vif.head_pc[1] ? 1 : 0;
                    f4_occ = occ; f4_stall = 0;
                    f4_high = (vif.entered_high === 1'b1);
                    n_samp04++; cg_steer.sample();
                    // remove a matching pending steer
                    for (int i = 0; i < steer_pend.size(); i++) begin
                        if (steer_pend[i].cls == sclass) begin
                            steer_pend.delete(i); break;
                        end
                    end
                end
            end

            // ---------------- CG-04 steer aborts on flush/redirect
            if (vif.pc_new_req_i2 === 1'b1 && steer_pend.size() > 0) begin
                while (steer_pend.size() > 0) begin
                    steer_pend_t sp = steer_pend.pop_front();
                    f4_issued = 1; f4_class = sp.cls; f4_outcome = 2;
                    f4_safe = sp.safe; f4_rvc = sp.rvc; f4_pc1 = sp.pc1;
                    f4_occ = sp.occ; f4_stall = sp.stalled ? 1 : 0;
                    f4_high = sp.high;
                    n_samp04++; cg_steer.sample();
                end
            end

            // ---------------- CG-03 resolve/train and CG-07 alias
            if (vif.instret === 1'b1 &&
                (vif.exu_branch_req === 1'b1 || vif.exu_jump_req === 1'b1)) begin
                bit [31:0] pc;
                int cls, pred, mis, rsh, btb_act, state, nxt;
                bit is_ret_e, is_ind_e;
                bit pre_hit;
                pc = vif.exu_pc;
                cls = ctrl10_exu(vif.exu_branch_req, vif.exu_jump_req, vif.exu_sum2_op,
                                 vif.exu_instr_rvc, vif.exu_rd_addr, vif.exu_rs1_addr);
                is_ret_e = exu_is_return(vif.exu_jump_req, vif.exu_sum2_op, vif.exu_instr_rvc,
                                         vif.exu_rd_addr, vif.exu_rs1_addr);
                is_ind_e = (vif.exu_jump_req === 1'b1 && vif.exu_sum2_op === 1'b1 && !is_ret_e);
                pred = ((vif.exu_bp_predicted_taken === 1'b1) ||
                        (vif.exu_bp_ras_vd === 1'b1) || (vif.exu_bp_ibtb_vd === 1'b1)) ? 1 : 0;
                // BHT pre-state and transition
                state = 99; nxt = 99;
                if (vif.exu_branch_req === 1'b1) begin
                    int bi = (pc >> 1) & bp_ref_model::mask_w(m.bht_w);
                    bit bv = m.bht_valid[bi];
                    bit [1:0] bs = m.bht_sat[bi];
                    bit tk = (vif.jb_taken === 1'b1);
                    if (!bv) state = 0;
                    else state = 1 + int'(bs);
                    if (!bv) nxt = tk ? 0 : 1;
                    else begin
                        case ({bs, tk})
                            3'b00_1: nxt = 8;
                            3'b01_1: nxt = 2;
                            3'b10_1: nxt = 3;
                            3'b11_1: nxt = 6;
                            3'b00_0: nxt = 7;
                            3'b01_0: nxt = 5;
                            3'b10_0: nxt = 4;
                            3'b11_0: nxt = 9;
                            default: nxt = 99;
                        endcase
                    end
                end
                // BTB action
                begin
                    int ti = m.btb_idx(pc);
                    bit [31:0] tg = m.btb_tag_of(pc);
                    bit ph = (m.btb_valid[ti] === 1'b1) && (m.btb_tag[ti] == tg);
                    bit train = (vif.btb_upd_vd === 1'b1);
                    pre_hit = ph;
                    if (train) begin
                        if (!ph) btb_act = 1;
                        else if (m.btb_target[ti] == vif.jb_new_pc &&
                                 m.btb_safe[ti] == (~(pc[1] ^ vif.exu_instr_rvc)) &&
                                 m.btb_is_cond[ti] == (vif.exu_branch_req === 1'b1) &&
                                 m.btb_rvclo[ti] == ((vif.exu_instr_rvc === 1'b1) && !pc[1]) &&
                                 (m.btb_bht_index[ti] & bp_ref_model::mask_w(m.bht_w)) ==
                                     ((pc >> 1) & bp_ref_model::mask_w(m.bht_w)))
                            btb_act = 3;
                        else btb_act = 2;
                    end else begin
                        if ((vif.exu_branch_req === 1'b1 ||
                             (vif.exu_jump_req === 1'b1 && vif.exu_sum2_op === 1'b0)) &&
                            vif.jb_taken !== 1'b1 && ph) btb_act = 3;
                        else btb_act = 0;
                    end
                end
                // mispredict classification
                if (vif.mispredict !== 1'b1) mis = 0;
                else if (is_ret_e || vif.exu_bp_ras_vd === 1'b1) mis = 3;
                else if (is_ind_e || vif.exu_bp_ibtb_vd === 1'b1) mis = 4;
                else if (vif.exu_branch_req === 1'b1)
                    mis = (vif.jb_taken === (pred != 0)) ? 2 : 1;
                else if (vif.exu_jump_req === 1'b1)
                    mis = (vif.jb_taken === (pred != 0)) ? 2 : 1;
                else mis = 2;
                // RAS hit
                if (!is_ret_e) rsh = 0;
                else if (vif.exu_bp_ras_vd === 1'b1 &&
                         (vif.jb_new_pc == vif.exu_bp_ras_target)) rsh = 1;
                else rsh = 2;

                f3_class = cls; f3_actual = (vif.jb_taken === 1'b1) ? 1 : 0;
                f3_pred = pred; f3_bht_state = state; f3_bht_next = nxt;
                f3_btb_action = btb_act; f3_mispred = mis; f3_ras_hit = rsh;
                n_samp03++; cg_resolve_train.sample();

                // CG-07 alias per retired control transfer
                begin
                    int bn, hn, wn;
                    bit [31:0] bd, od, dmin;
                    bit have_other;
                    note_branch_site(pc);
                    bn = 0; hn = 0; wn = 0; have_other = 0; dmin = 32'hFFFF_FFFF;
                    for (int i = 0; i < sites.size(); i++) begin
                        bit [31:0] sp = sites[i];
                        if (m.btb_idx(sp) == m.btb_idx(pc)) begin
                            bn++;
                            if (sp != pc) begin
                                od = (sp > pc) ? (sp - pc) : (pc - sp);
                                if (od < dmin) begin dmin = od; have_other = 1; end
                            end
                        end
                        if (m.bht_idx(sp >> 1) == m.bht_idx(pc >> 1)) hn++;
                        if ((sp >> 2) == (pc >> 2)) wn++;
                    end
                    begin
                        bit bh; bit [31:0] bt, bidx; bit bs, bc, br;
                        m.btb_read(pc, bh, bt, bs, bc, br, bidx);
                        f7_tag = bh ? 0 : 1;
                    end
                    f7_btb_n = (bn >= 4) ? 4 : bn;
                    f7_bht_n = (hn >= 5) ? 4 : hn;
                    f7_word = wn;
                    if (have_other) begin
                        if (dmin < 256) f7_dist = 0;
                        else if (dmin < 1024) f7_dist = 1;
                        else if (dmin < 4096) f7_dist = 2;
                        else f7_dist = 3;
                    end else f7_dist = 99;
                    n_samp07++; cg_alias.sample();
                end

                // CG-13 training event
                if (vif.ibtb_upd_vd === 1'b1) begin
                    int ic2, ali, tv;
                    bit ih; bit [31:0] it;
                    bit [31:0] ipc = vif.ibtb_upd_pc;
                    note_ibtb_site(m, ipc);
                    ali = ibtb_alias_count(m, ipc);
                    tv = tgt_var_count(ipc, 1'b1, vif.ibtb_upd_target);
                    if (tv > 3) tv = 3;
                    ic2 = ibtb_class_exu(vif.exu_jump_req, vif.exu_sum2_op,
                                         vif.exu_instr_rvc, vif.exu_rd_addr, vif.exu_rs1_addr);
                    m.ibtb_read(ipc, ih, it);
                    f13_class = ic2; f13_hit = ih ? 1 : 0; f13_prio = 99;
                    f13_alias = (ali > 4) ? 4 : ali;
                    f13_tvar = tv;
                    f13_half = ipc[1] ? 1 : 0;
                    n_samp13++; cg_ibtb.sample();
                end
            end

            // ---------------- RAS pending retire/wrong-path tracking
            if (vif.instret === 1'b1) begin
                for (int i = 0; i < ras_pend.size(); i++) begin
                    if (ras_pend[i].ev_kind != 0 && ras_pend[i].pc == vif.exu_pc) begin
                        ras_pend.delete(i); break;
                    end
                end
            end
            if (vif.exu_redirect === 1'b1 && ras_pend.size() > 0) begin
                while (ras_pend.size() > 0) begin
                    ras_pend_t rp = ras_pend.pop_front();
                    f5_event = rp.ev_kind; f5_db = rp.db; f5_da = rp.da;
                    f5_call = rp.call_k; f5_ret = rp.ret_k;
                    f5_ovf = rp.ovf ? 1 : 0; f5_udf = rp.udf ? 1 : 0;
                    f5_wp = 1;
                    n_samp05++; cg_ras.sample();
                end
            end
        endfunction

        // ================================================================ perf
        function void sample_perf_end();
            real ipc, mpki, delta;
            string wl;
            int base_cycles;
            int wl_idx;
            ipc = (n_cycles > 0) ? (real'(n_instret) / real'(n_cycles)) : 0.0;
            mpki = (n_instret > 0) ? (1000.0 * real'(n_mispred) / real'(n_instret)) : 0.0;
            wl = "isa";
            void'($value$plusargs("BPU_WORKLOAD=%s", wl));
            case (wl)
                "loops": wl_idx = 0; "pattern": wl_idx = 1; "callret": wl_idx = 2;
                "sort": wl_idx = 3; "mix": wl_idx = 4; "lfsr": wl_idx = 5;
                "stress": wl_idx = 6; "coremark": wl_idx = 7; "embench": wl_idx = 8;
                default: wl_idx = 9;
            endcase
            if (mpki < 5.0) f10_mpki = 0;
            else if (mpki < 10.0) f10_mpki = 1;
            else if (mpki < 25.0) f10_mpki = 2;
            else if (mpki < 50.0) f10_mpki = 3;
            else if (mpki < 100.0) f10_mpki = 4;
            else f10_mpki = 5;
            if (ipc < 0.5) f10_ipc = 0;
            else if (ipc < 0.7) f10_ipc = 1;
            else if (ipc < 0.9) f10_ipc = 2;
            else if (ipc < 1.0) f10_ipc = 3;
            else f10_ipc = 4;
            f10_delta = 99;
            if ($value$plusargs("BPU_BASE_CYCLES=%d", base_cycles) && base_cycles > 0) begin
                delta = 100.0 * (real'(n_cycles) - real'(base_cycles)) / real'(base_cycles);
                if (delta < -10.0) f10_delta = 0;
                else if (delta < -5.0) f10_delta = 1;
                else if (delta < 0.0) f10_delta = 2;
                else if (delta <= 5.0) f10_delta = 3;
                else f10_delta = 4;
            end
            f10_workload = wl_idx;
            n_samp10++; cg_perf.sample();
        endfunction

        // ================================================================ report
        string cg_name[13];
        int    cg_cp[13];
        int    cg_x[13];
        int    cg_bins[13];
        int    cg_samples[13];
        int    cov_bins_total;

        `define ADD_CP(CG, CP, N) begin real c__ = CG.CP.get_inst_coverage(); \
            if (verbose__) $display("BPU_COV_CP cg=%s cp=%s bins=%0d cov=%0.2f%%", `"CG`", `"CP`", N, c__); \
            tot__ += (N); cov__ += (c__ * (N)) / 100.0; end
        `define ADD_X(CG, X, N) begin real c__ = CG.X.get_inst_coverage(); \
            if (verbose__) $display("BPU_COV_CP cg=%s cross=%s bins=%0d cov=%0.2f%%", `"CG`", `"X`", N, c__); \
            tot__ += (N); cov__ += (c__ * (N)) / 100.0; end

        function void report();
            int tot__; real cov__;
            int cov_bins; int gt; real gcov;
            bit verbose__ = $test$plusargs("BPU_COV_VERBOSE");
            cov_bins_total = 0;
            sample_perf_end();
            cg_name[0]="cg_pred_fetch";   cg_cp[0]=7;  cg_x[0]=4;  cg_bins[0]=68;  cg_samples[0]=n_samp01;
            cg_name[1]="cg_head_predict"; cg_cp[1]=6;  cg_x[1]=4;  cg_bins[1]=92;  cg_samples[1]=n_samp02;
            cg_name[2]="cg_resolve_train";cg_cp[2]=8;  cg_x[2]=5;  cg_bins[2]=181; cg_samples[2]=n_samp03;
            cg_name[3]="cg_steer";        cg_cp[3]=9;  cg_x[3]=5;  cg_bins[3]=74;  cg_samples[3]=n_samp04;
            cg_name[4]="cg_ras";          cg_cp[4]=8;  cg_x[4]=3;  cg_bins[4]=100; cg_samples[4]=n_samp05;
            cg_name[5]="cg_redirect";     cg_cp[5]=7;  cg_x[5]=4;  cg_bins[5]=122; cg_samples[5]=n_samp06;
            cg_name[6]="cg_alias";        cg_cp[6]=5;  cg_x[6]=2;  cg_bins[6]=40;  cg_samples[6]=n_samp07;
            cg_name[7]="cg_ifu_if";       cg_cp[7]=7;  cg_x[7]=3;  cg_bins[7]=39;  cg_samples[7]=n_samp08;
            cg_name[8]="cg_config";       cg_cp[8]=9;  cg_x[8]=3;  cg_bins[8]=34;  cg_samples[8]=n_samp09;
            cg_name[9]="cg_perf";         cg_cp[9]=4;  cg_x[9]=2;  cg_bins[9]=136; cg_samples[9]=n_samp10;
            cg_name[10]="cg_reset_init";  cg_cp[10]=4; cg_x[10]=2; cg_bins[10]=25; cg_samples[10]=n_samp11;
            cg_name[11]="cg_err_neg";     cg_cp[11]=4; cg_x[11]=0; cg_bins[11]=13; cg_samples[11]=n_samp12;
            cg_name[12]="cg_ibtb";        cg_cp[12]=6; cg_x[12]=2; cg_bins[12]=38; cg_samples[12]=n_samp13;
            gt = 0; gcov = 0.0;
            for (int i = 0; i < 13; i++) begin
                real cgv;
                tot__ = 0; cov__ = 0.0;
                case (i)
                    0: begin
                        `ADD_CP(cg_pred_fetch, cp_instr_class, 9)   `ADD_CP(cg_pred_fetch, cp_pc_offset, 2)
                        `ADD_CP(cg_pred_fetch, cp_dir_pred, 2)      `ADD_CP(cg_pred_fetch, cp_btb_hit, 2)
                        `ADD_CP(cg_pred_fetch, cp_btb_safe, 2)      `ADD_CP(cg_pred_fetch, cp_dir_gate, 5)
                        `ADD_CP(cg_pred_fetch, cp_steer, 2)
                        `ADD_X(cg_pred_fetch, x_instr_dir, 18)      `ADD_X(cg_pred_fetch, x_btb_hit_safe, 4)
                        `ADD_X(cg_pred_fetch, x_steer_dir, 4)       `ADD_X(cg_pred_fetch, x_pc_off_instr, 18)
                    end
                    1: begin
                        `ADD_CP(cg_head_predict, cp_head_class, 8)  `ADD_CP(cg_head_predict, cp_head_dir, 2)
                        `ADD_CP(cg_head_predict, cp_head_src, 6)    `ADD_CP(cg_head_predict, cp_steered, 2)
                        `ADD_CP(cg_head_predict, cp_entered_high, 2)`ADD_CP(cg_head_predict, cp_head_action, 4)
                        `ADD_X(cg_head_predict, x_head_class_action, 32) `ADD_X(cg_head_predict, x_steered_action, 8)
                        `ADD_X(cg_head_predict, x_high_class, 16)   `ADD_X(cg_head_predict, x_src_dir, 12)
                    end
                    2: begin
                        `ADD_CP(cg_resolve_train, cp_class, 10)     `ADD_CP(cg_resolve_train, cp_actual, 2)
                        `ADD_CP(cg_resolve_train, cp_pred, 2)       `ADD_CP(cg_resolve_train, cp_bht_state, 5)
                        `ADD_CP(cg_resolve_train, cp_bht_next, 10)  `ADD_CP(cg_resolve_train, cp_btb_action, 4)
                        `ADD_CP(cg_resolve_train, cp_mispred, 5)    `ADD_CP(cg_resolve_train, cp_ras_hit, 3)
                        `ADD_X(cg_resolve_train, x_class_actual, 20) `ADD_X(cg_resolve_train, x_class_pred, 20)
                        `ADD_X(cg_resolve_train, x_class_mispred, 50) `ADD_X(cg_resolve_train, x_bht_state_actual, 10)
                        `ADD_X(cg_resolve_train, x_btb_action_class, 40)
                    end
                    3: begin
                        `ADD_CP(cg_steer, cp_steer_issued, 2)       `ADD_CP(cg_steer, cp_steer_class, 4)
                        `ADD_CP(cg_steer, cp_outcome, 3)            `ADD_CP(cg_steer, cp_safe, 2)
                        `ADD_CP(cg_steer, cp_rvc, 2)                `ADD_CP(cg_steer, cp_pc1, 2)
                        `ADD_CP(cg_steer, cp_queue_occ, 5)          `ADD_CP(cg_steer, cp_stall, 2)
                        `ADD_CP(cg_steer, cp_entered_high, 2)
                        `ADD_X(cg_steer, x_class_outcome, 12)       `ADD_X(cg_steer, x_rvc_pc1_class, 16)
                        `ADD_X(cg_steer, x_occ_issued, 10)          `ADD_X(cg_steer, x_stall_issued, 4)
                        `ADD_X(cg_steer, x_high_class, 8)
                    end
                    4: begin
                        `ADD_CP(cg_ras, cp_event, 4)                `ADD_CP(cg_ras, cp_depth_before, 5)
                        `ADD_CP(cg_ras, cp_depth_after, 5)          `ADD_CP(cg_ras, cp_call_kind, 6)
                        `ADD_CP(cg_ras, cp_ret_kind, 4)             `ADD_CP(cg_ras, cp_overflow, 2)
                        `ADD_CP(cg_ras, cp_underflow, 2)            `ADD_CP(cg_ras, cp_wrong_path_update, 2)
                        `ADD_X(cg_ras, x_call_depth, 30)            `ADD_X(cg_ras, x_ret_depth, 20)
                        `ADD_X(cg_ras, x_event_depth, 20)
                    end
                    5: begin
                        `ADD_CP(cg_redirect, cp_reason, 8)           `ADD_CP(cg_redirect, cp_priority, 3)
                        `ADD_CP(cg_redirect, cp_target_align, 2)     `ADD_CP(cg_redirect, cp_dist, 4)
                        `ADD_CP(cg_redirect, cp_pc_offset, 2)        `ADD_CP(cg_redirect, cp_queue_occ, 5)
                        `ADD_CP(cg_redirect, cp_in_trap, 2)
                        `ADD_X(cg_redirect, x_reason_prio, 24)       `ADD_X(cg_redirect, x_reason_align, 16)
                        `ADD_X(cg_redirect, x_reason_pcoff, 16)      `ADD_X(cg_redirect, x_reason_occ, 40)
                    end
                    6: begin
                        `ADD_CP(cg_alias, cp_btb_same_idx_branches, 4) `ADD_CP(cg_alias, cp_btb_hit_miss_by_tag, 2)
                        `ADD_CP(cg_alias, cp_bht_same_idx, 4)        `ADD_CP(cg_alias, cp_same_word_branches, 2)
                        `ADD_CP(cg_alias, cp_addr_dist, 4)
                        `ADD_X(cg_alias, x_btb_n_tag, 8)             `ADD_X(cg_alias, x_bht_n_btb_n, 16)
                    end
                    7: begin
                        `ADD_CP(cg_ifu_if, cp_queue_occ, 5)          `ADD_CP(cg_ifu_if, cp_fetch_state, 3)
                        `ADD_CP(cg_ifu_if, cp_stall, 3)              `ADD_CP(cg_ifu_if, cp_entered_high, 2)
                        `ADD_CP(cg_ifu_if, cp_cross_word, 2)         `ADD_CP(cg_ifu_if, cp_pc_offset, 2)
                        `ADD_CP(cg_ifu_if, cp_flush_while_full, 2)
                        `ADD_X(cg_ifu_if, x_occ_high, 10)            `ADD_X(cg_ifu_if, x_stall_flush, 6)
                        `ADD_X(cg_ifu_if, x_pcoff_cross, 4)
                    end
                    8: begin
                        `ADD_CP(cg_config, cp_bpred, 2)              `ADD_CP(cg_config, cp_dynamic, 2)
                        `ADD_CP(cg_config, cp_ras, 2)                `ADD_CP(cg_config, cp_btb, 2)
                        `ADD_CP(cg_config, cp_bht_size, 4)           `ADD_CP(cg_config, cp_btb_size, 3)
                        `ADD_CP(cg_config, cp_ras_depth, 3)          `ADD_CP(cg_config, cp_queue_depth, 2)
                        `ADD_CP(cg_config, cp_ibtb, 2)
                        `ADD_X(cg_config, x_bpred_dynamic, 4)        `ADD_X(cg_config, x_bpred_btb, 4)
                        `ADD_X(cg_config, x_bpred_ras, 4)
                    end
                    9: begin
                        `ADD_CP(cg_perf, cp_workload, 10)            `ADD_CP(cg_perf, cp_mpki, 6)
                        `ADD_CP(cg_perf, cp_delta_cycles, 5)         `ADD_CP(cg_perf, cp_ipc, 5)
                        `ADD_X(cg_perf, x_workload_delta, 50)        `ADD_X(cg_perf, x_workload_mpki, 60)
                    end
                    10: begin
                        `ADD_CP(cg_reset_init, cp_reset_kind, 2)     `ADD_CP(cg_reset_init, cp_stage, 3)
                        `ADD_CP(cg_reset_init, cp_state_before, 3)   `ADD_CP(cg_reset_init, cp_after, 2)
                        `ADD_X(cg_reset_init, x_kind_stage, 6)       `ADD_X(cg_reset_init, x_stage_before, 9)
                    end
                    11: begin
                        `ADD_CP(cg_err_neg, cp_illegal_class, 4)     `ADD_CP(cg_err_neg, cp_misaligned, 2)
                        `ADD_CP(cg_err_neg, cp_stall_kind, 3)        `ADD_CP(cg_err_neg, cp_trap_kind, 4)
                    end
                    12: begin
                        `ADD_CP(cg_ibtb, cp_ibtb_class, 5)           `ADD_CP(cg_ibtb, cp_ibtb_hit, 2)
                        `ADD_CP(cg_ibtb, cp_ibtb_priority, 4)        `ADD_CP(cg_ibtb, cp_ibtb_index_alias, 4)
                        `ADD_CP(cg_ibtb, cp_ibtb_target_var, 3)      `ADD_CP(cg_ibtb, cp_ibtb_halfword_pc, 2)
                        `ADD_X(cg_ibtb, x_class_hit, 10)             `ADD_X(cg_ibtb, x_hit_prio, 8)
                    end
                endcase
                // per-CG coverage via covergroup get_inst_coverage (manual dispatch)
                cgv = get_cg_cov(i);
                cov_bins = int'((cov__ + 0.5));
                cov_bins_total += cov_bins;
                $display("BPU_COV_CG id=CG-%02d name=%s coverpoints=%0d crosses=%0d bins=%0d/%0d cov=%0.2f%% samples=%0d",
                         i+1, cg_name[i], cg_cp[i], cg_x[i], cov_bins, cg_bins[i], cgv, cg_samples[i]);
                gt += cg_bins[i];
                gcov += cgv;
            end
            $display("BPU_COV_SUMMARY covergroups=13 coverpoints=84 crosses=39 reachable_bins=%0d covered_bins=%0d avg_cg_cov=%0.2f%% cycles=%0d instret=%0d mispred=%0d",
                     gt, cov_bins_total, (gcov / 13.0), n_cycles, n_instret, n_mispred);
            $display("BPU_COV_NOTE Appendix B model deviations (see docs/tb/bp_coverage.md): total_bins=%0d vs plan 957 (cp_head_src +ibtb and cross +2, cp_bht_next +2); plan bins not implemented=0", gt);
        endfunction


        function real get_cg_cov(int i);
            case (i)
                0: return cg_pred_fetch.get_inst_coverage();
                1: return cg_head_predict.get_inst_coverage();
                2: return cg_resolve_train.get_inst_coverage();
                3: return cg_steer.get_inst_coverage();
                4: return cg_ras.get_inst_coverage();
                5: return cg_redirect.get_inst_coverage();
                6: return cg_alias.get_inst_coverage();
                7: return cg_ifu_if.get_inst_coverage();
                8: return cg_config.get_inst_coverage();
                9: return cg_perf.get_inst_coverage();
                10: return cg_reset_init.get_inst_coverage();
                11: return cg_err_neg.get_inst_coverage();
                12: return cg_ibtb.get_inst_coverage();
                default: return 0.0;
            endcase
        endfunction
        `undef ADD_CP
        `undef ADD_X
    endclass
endpackage
