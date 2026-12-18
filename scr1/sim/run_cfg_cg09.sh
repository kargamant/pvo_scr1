#!/usr/bin/env bash
# run_cfg_cg09.sh - M6 CG-09 (cg_config) configuration coverage via the core UVM env.
#
# For each configuration, the patched build-local RTL copy produced by run_cfg.sh
# (scr1/build/cfg/<ID>/src) is wired into a throw-away copy of tb/uvm/core under
# <OUT>/<ID>/root/scr1, the core UVM testbench is built with xsim 2023.2 (repo RTL
# and repo tb/uvm are not modified), and a single bpu_safe run is executed with
# +BPU_COV_VERBOSE. cg_config is sampled once per model at elaboration from bp_cfg
# (filled from the SCR1_* header macros/sizes in tb_top.sv), so one run per config
# contributes that configuration's CG-09 bins.
#
# The per-config xsim.covdb databases are merged with xcrg and the merged
# cg_config bin table is extracted (same method as tb/uvm/core/run_cov.sh).
#
# CG-09 has 34 bins: 22 coverpoint bins + 12 cross bins. Three cross bins are
# structurally unreachable by construction (bpred=0 with dynamic/btb/ras=1 are not
# valid enable combinations), so the reachable maximum is 31/34.
#
# Configuration sweep (M2/M6 CG-09 closure):
#   * all-on configs CFG-01/09/10/11/12/CFG-RAS8 cover the size/depth/queue dimension
#     and the on-bins + (1,1) crosses; the full core SVA set (bp_core_assertions) is
#     instantiated for these builds (BPU_SVA_SUMMARY CORE failures=0 required);
#   * off/partial configs CFG-02..08 cover the structure off-bins and the reachable
#     (0,0)/(1,0)/(0,1) crosses. tb/uvm/core/tb_top.sv now guards every structure-
#     specific probe with the same `ifdef as the RTL (absent signals -> safe 0), the
#     RM-01 monitor is configuration-aware (bp_cfg.en_* from the SCR1_BP* macros), and
#     the full core SVA instance is gated to the all-on configuration, so off builds
#     elaborate and run the UVM env + RM-01 + CG-09 sampling without SVA assertions.
#   * CFG-06/07/08 (BTB without BHT) additionally need a TB-only tie-off of two RTL
#     signals that are undriven in 4-state xsim (see tb_top.sv); no RTL is modified.
#   * The merged xcrg report covers all 13 configs; expected 31/34 (3 structural
#     crosses remain uncovered and are proposed waivers).
#
# Usage: run_cfg_cg09.sh [-o <out_dir>] [-c "<id> ..."] [-p <parallel>] [--no-build]
#   -o OUT  build/output dir (default: scr1/build/cfg_uvm)
#   -c IDS  config ids (default: all-on CFG-01/09/10/11/12/CFG-RAS8 + off CFG-02..08)
#   -p N    configs in parallel (default: 2)
#   --no-build  reuse per-config PASS results/covdbs under <OUT>
# Requires: scr1/build/cfg/<ID>/src from sim/run_cfg.sh; xsim 2023.2 (Vivado).
set -uo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
SCR1=$(cd "$HERE/.." && pwd)
: "${VIVADO_SETTINGS:=/home/toast/Vivado_2023/Vivado/2023.2/settings64.sh}"
# shellcheck disable=SC1090
source "$VIVADO_SETTINGS" >/dev/null 2>&1

OUT=$SCR1/build/cfg_uvm
IDS="CFG-01 CFG-02 CFG-03 CFG-04 CFG-05 CFG-06 CFG-07 CFG-08 CFG-09 CFG-10 CFG-11 CFG-12 CFG-RAS8"
PAR=2
NOBUILD=0
ONE=""
while [ $# -gt 0 ]; do
  case "$1" in
    -o) OUT=$2; shift 2 ;;
    -c) IDS=$2; shift 2 ;;
    -p) PAR=$2; shift 2 ;;
    --no-build) NOBUILD=1; shift ;;
    --one) ONE=$2; shift 2 ;;
    *) echo "run_cfg_cg09: unknown arg $1" >&2; exit 2 ;;
  esac
done
mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd)
CFG_SRC_ROOT=${CFG_SRC_ROOT:-$SCR1/build/cfg}
BPU_TESTS_DIR=${BPU_TESTS_DIR:-$SCR1/build/bpu_tests}
export SCR1 OUT VIVADO_SETTINGS CFG_SRC_ROOT BPU_TESTS_DIR

run_one() {
  local id=$1
  local src=$CFG_SRC_ROOT/$id/src
  [ -d "$src" ] || { echo "run_cfg_cg09: missing $src (run sim/run_cfg.sh -c $id first)" >&2; return 2; }
  local base=$OUT/$id
  if [ "$NOBUILD" = 1 ] && [ -f "$base/result.txt" ] && [ -d "$base/xsim.covdb" ]; then
    grep -q '^pass=PASS' "$base/result.txt" && echo "run_cfg_cg09: $id PASS (reused build/run)" && return 0
    echo "run_cfg_cg09: $id FAIL (reused)"; return 1
  fi
  local root=$base/root/scr1
  local uout=$base/uvm
  rm -rf "$base"; mkdir -p "$root/sim" "$root/tb/uvm" "$uout"
  ln -s "$src" "$root/src"
  ln -s "$SCR1/sim/rvfi_coverif" "$root/sim/rvfi_coverif"
  ln -s "$SCR1/sim/bpu_l2" "$root/sim/bpu_l2"
  ln -s "$SCR1/tb/uvm/bp" "$root/tb/uvm/bp"
  cp -a "$SCR1/tb/uvm/core" "$root/tb/uvm/core"
  {
    echo "config_id=$id"
    echo "rtl_source=$src (build-local header-patched copy from sim/run_cfg.sh)"
    echo "rtl_patch_sha256=$(sha256sum "$CFG_SRC_ROOT/$id/config.patch" 2>/dev/null | awk '{print $1}')"
    echo "tb=tb/uvm/core (copied unmodified into throw-away root)"
    echo "run=bpu_safe.hex PRELOAD BPU_COV_VERBOSE"
  } > "$base/manifest.txt"
  if ! ( OUT="$uout" bash "$root/tb/uvm/core/run.sh" build > "$base/build.log" 2>&1 ); then
    echo "run_cfg_cg09: build failed for $id"; tail -10 "$base/build.log" >&2; return 1
  fi
  ALLOW_COMMIT_MISMATCH=1 OUT="$uout" timeout 300 bash "$root/tb/uvm/core/run.sh" run \
      "$BPU_TESTS_DIR/bpu_safe.hex" PRELOAD BPU_COV_VERBOSE > "$base/run.log" 2>&1
  local rc=$?
  local cg09 sum uerr sva
  cg09=$(grep -E '^BPU_COV_CG id=CG-09 ' "$base/run.log" | tail -1)
  sum=$(grep -E '^BPU_COV_SUMMARY ' "$base/run.log" | tail -1)
  uerr=$(grep -E '^UVM_ERROR *:' "$base/run.log" | tail -1)
  sva=$(grep -E '^BPU_SVA_SUMMARY ' "$base/run.log" | tail -1)
  # Full core SVA is required for all-on configs (the checked-in full set).
  # Off/partial configs do not instantiate bp_core_assertions (guards), so no
  # summary is expected; if one is present it must be failures=0.
  local all_on=0
  case " CFG-01 CFG-09 CFG-10 CFG-11 CFG-12 CFG-RAS8 " in *" $id "*) all_on=1 ;; esac
  local sva_state=disabled
  if [ -n "$sva" ]; then
    if echo "$sva" | grep -qE 'failures=0'; then sva_state=full; else sva_state=FAIL; fi
  fi
  local pass=FAIL
  if [ "$rc" = 0 ] && echo "$uerr" | grep -qE '^UVM_ERROR *: *0' && [ -n "$cg09" ]; then
    if [ "$all_on" = 1 ]; then
      [ "$sva_state" = full ] && pass=PASS
    else
      if [ "$sva_state" = disabled ] || [ "$sva_state" = full ]; then pass=PASS; fi
    fi
  fi
  if [ "$pass" = PASS ] && [ -d "$uout/xsim.covdb" ]; then
    cp -a "$uout/xsim.covdb" "$base/xsim.covdb"
  fi
  {
    echo "id=$id"; echo "pass=$pass"; echo "rc=$rc"
    echo "sva_state=$sva_state"
    echo "$cg09"; echo "$sum"; echo "$uerr"; echo "$sva"
  } > "$base/result.txt"
  echo "run_cfg_cg09: $id $pass ${cg09#BPU_COV_CG } "
  [ "$pass" = PASS ]
}

if [ -n "$ONE" ]; then run_one "$ONE"; exit $?; fi

mkdir -p "$OUT/logs"
NBARG=""; [ "$NOBUILD" = 1 ] && NBARG="--no-build"
export OUT NBARG
printf '%s\n' $IDS | xargs -P "$PAR" -I{} bash -c '
  bash "$0" --one "{}" -o "$OUT" $NBARG
' "$0" 2>&1 | tee "$OUT/run.log"

# ------------------------------------------------------------- merge xcrg
rm -rf "$OUT/merged" "$OUT/report" "$OUT/db"; mkdir -p "$OUT/db" "$OUT/report"
: > "$OUT/covdbs.list"
n=0
for id in $IDS; do
  if [ -d "$OUT/$id/xsim.covdb" ] && grep -q '^pass=PASS$' "$OUT/$id/result.txt" 2>/dev/null; then
    mkdir -p "$OUT/db/$id"; cp -a "$OUT/$id/xsim.covdb" "$OUT/db/$id/xsim.covdb"
    echo "$OUT/db/$id" >> "$OUT/covdbs.list"
    n=$((n+1))
  fi
done
if [ "$n" = 0 ]; then echo "run_cfg_cg09: no covdbs to merge" >&2; exit 2; fi
( cd "$OUT" && xcrg -file "$OUT/covdbs.list" -report_format text \
    -merge_dir "$OUT/merged" -merge_db_name merged \
    -report_dir "$OUT/report" -log "$OUT/xcrg.log" >/dev/null 2>&1 )
[ -f "$OUT/report/xcrg_func_cov_report.txt" ] || { echo "run_cfg_cg09: xcrg merge failed (see $OUT/xcrg.log)" >&2; exit 2; }

python3 - "$OUT/report/xcrg_func_cov_report.txt" "$OUT" "$IDS" <<'PY'
import os, re, sys
rep, out, ids = sys.argv[1], sys.argv[2], sys.argv[3].split()
lines = open(rep).read().splitlines()
cg = None
bins = {}
for l in lines:
    m = re.match(r'^ *Instance cov\.(cg_\w+) (Cover|Cross) Point Details', l)
    if m:
        cg = m.group(1); continue
    if cg:
        f = [x.strip() for x in l.split(',')]
        if cg == 'cg_config' and len(f) >= 5 and f[1].startswith('cg_config') and f[2].isdigit() and f[4].isdigit():
            # columns: table tag, name?, Expected, Uncovered, Covered, ...
            bins.setdefault('cg_config', []).append((f[1], int(f[2]), int(f[4])))
rows = bins.get('cg_config', [])
exp = sum(e for _, e, c in rows); cov = sum(c for _, _, c in rows)
included = [i for i in ids
            if os.path.isdir(f"{out}/{i}/xsim.covdb")
            and os.path.exists(f"{out}/{i}/result.txt")
            and "pass=PASS" in open(f"{out}/{i}/result.txt").read()]
print(f"merged xcrg cg_config: covered {cov}/{exp} bins (from {len(included)} passing configs)")
outl = ["Merged CG-09 (cg_config) from %d configs: %d/%d bins" % (len(included), cov, exp), ""]
outl.append("per-config CG-09 (samples=1 at model creation):")
for i in ids:
    p = f"{out}/{i}/result.txt"
    try:
        txt = open(p).read()
    except OSError:
        continue
    m = re.search(r'BPU_COV_CG id=CG-09 .*?bins=(\d+)/(\d+) cov=([0-9.]+)%.*?samples=(\d+)', txt)
    msv = re.search(r'^sva_state=(\w+)', txt, re.M)
    if m:
        outl.append(f"  {i}: bins={m.group(1)}/{m.group(2)} cov={m.group(3)}% samples={m.group(4)} sva={msv.group(1) if msv else '?'}")
outl.append("")
outl.append("merged coverpoint/cross bin rows (name, expected, covered):")
for tag, e, c in rows:
    if e:
        outl.append(f"  {tag}: {c}/{e}")
open(f"{out}/cg09_summary.txt", "w").write("\n".join(outl) + "\n")
print("\n".join(outl))
PY
echo "run_cfg_cg09: merged report $OUT/report/xcrg_func_cov_report.txt"
cg_fail=0
for id in $IDS; do
  if [ ! -f "$OUT/$id/result.txt" ] || ! grep -q '^pass=PASS$' "$OUT/$id/result.txt"; then
    echo "run_cfg_cg09: FAIL $id" >&2
    cg_fail=$((cg_fail+1))
  fi
done
echo "run_cfg_cg09: failures=$cg_fail"
[ "$cg_fail" = 0 ]
