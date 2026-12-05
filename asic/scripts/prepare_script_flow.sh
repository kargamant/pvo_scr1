#!/usr/bin/env bash
# Assemble a self-contained script-flow run directory for Genus.
#
# Layout produced:
#   <run>/run_syn_scr1.tcl        synthesis script (source it inside Genus)
#   <run>/data/rtl/{includes,core,top}
#   <run>/data/config/scr1_arch_custom.svh
#   <run>/data/scr1_syn.f         file list, paths relative to <run>
#   <run>/data/scr1_top_axi_func.sdc
#
# Usage:  bash prepare_script_flow.sh [--tcm-sram] NEW_RUN_DIR
#
#   --tcm-sram  replace the behavioural TCM (scr1_tcm.sv + scr1_dp_memory.sv)
#               with the ASIC overlay rtl_asic/scr1_tcm_sram.sv that instantiates
#               4 x MEM2_4096X32 macros (64 KiB, byte writes via read-modify-write)
set -eu

use_tcm_sram=0
if [ "${1:-}" = "--tcm-sram" ]; then
    use_tcm_sram=1
    shift
fi
if [ "$#" -ne 1 ]; then
    echo "Usage: bash prepare_script_flow.sh [--tcm-sram] NEW_RUN_DIR" >&2
    exit 2
fi

scripts_dir=$(cd "$(dirname "$0")" && pwd)
package_dir=$(cd "$scripts_dir/.." && pwd)      # asic/
sdk_dir=$(cd "$package_dir/.." && pwd)          # SDK root
rtl_dir="$sdk_dir/scr1/src"
rtl_f="$package_dir/genus/data/rtl.f"
config="$package_dir/genus/data/config/scr1_arch_custom.svh"
sdc="$package_dir/genus/data/scr1_top_axi_func.sdc"
mmmc="$scripts_dir/scr1_syn.mmmc.tcl"
run=$1

for path in "$rtl_dir/includes" "$rtl_dir/core" "$rtl_dir/top" \
            "$rtl_f" "$config" "$sdc" "$mmmc" "$scripts_dir/run_syn_scr1.tcl"; do
    if [ ! -e "$path" ]; then
        echo "Missing input: $path" >&2
        exit 1
    fi
done

mkdir -- "$run"
mkdir -p -- "$run/data/rtl" "$run/data/config"
cp -R -- "$rtl_dir/includes" "$rtl_dir/core" "$rtl_dir/top" "$run/data/rtl/"
cp -- "$config" "$run/data/config/scr1_arch_custom.svh"
cp -- "$sdc" "$run/data/scr1_top_axi_func.sdc"
cp -- "$scripts_dir/run_syn_scr1.tcl" "$run/run_syn_scr1.tcl"
cp -- "$scripts_dir/run_elab_scr1.tcl" "$run/run_elab_scr1.tcl"
cp -- "$mmmc" "$run/scr1_syn.mmmc.tcl"

if [ "$use_tcm_sram" -eq 1 ]; then
    for f in "$scripts_dir/rtl_asic/scr1_tcm_sram.sv" \
             "$scripts_dir/rtl_asic/MEM2_4096X32_model.sv"; do
        [ -f "$f" ] || { echo "Missing overlay file: $f" >&2; exit 1; }
    done
    mkdir -p -- "$run/data/rtl_asic"
    cp -- "$scripts_dir/rtl_asic/scr1_tcm_sram.sv" "$run/data/rtl_asic/"
    cp -- "$scripts_dir/rtl_asic/MEM2_4096X32_model.sv" "$run/data/rtl_asic/"
fi

# Same source set and order as the Base Flow list. Absolute paths are used so
# that Genus resolves them regardless of how it treats relative list entries.
run_abs=$(cd -- "$run" && pwd)
sed -e "s|\.\./\.\./\.\./\.\./data/|$run_abs/data/|g" "$rtl_f" > "$run/data/scr1_syn.f"

missing=0
while IFS= read -r line; do
    case "$line" in
        ""|\#*) continue ;;
        +*) continue ;;
    esac
    if [ ! -f "$line" ]; then
        echo "File from list does not exist: $line" >&2
        missing=1
    fi
done < "$run/data/scr1_syn.f"
if [ "$missing" -ne 0 ]; then
    echo "Run directory is incomplete; fix the list and retry." >&2
    exit 1
fi

if [ "$use_tcm_sram" -eq 1 ]; then
    # Behavioural TCM (and its dp_memory model) are replaced by the macro overlay.
    grep -v 'rtl/top/scr1_tcm\.sv$'       "$run/data/scr1_syn.f" > "$run/data/scr1_syn.f.tmp"
    grep -v 'rtl/top/scr1_dp_memory\.sv$' "$run/data/scr1_syn.f.tmp" > "$run/data/scr1_syn.f"
    rm -f "$run/data/scr1_syn.f.tmp"
    printf '%s\n' "$run_abs/data/rtl_asic/scr1_tcm_sram.sv" >> "$run/data/scr1_syn.f"
    printf 'TCM SRAM overlay enabled: 4 x MEM2_4096X32, RMW for partial stores\n'
fi

printf 'Prepared %s (script flow, top scr1_top_axi)\n' "$run"
printf '  sources : %s (from data/scr1_syn.f)\n' "$(grep -vc '^[+#]' "$run/data/scr1_syn.f")"
printf '  next    : cd %s && module load genus && genus -gui\n' "$run"
printf '            then inside Genus: source run_syn_scr1.tcl\n'
