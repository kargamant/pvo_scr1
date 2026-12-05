#!/usr/bin/env bash
# Materialize a portable Base Flow run beside its site's flow/ directory.
#
# After copying, the pre-flight check (check_setup.py) runs on the new run
# directory. It validates the file list, include dirs, configuration, SDC port
# references and the elaboration of the exact source set, then writes
# manifest.txt with the git revision and SHA-256 of every input. A failing
# check aborts the preparation so that Genus is never launched on a run that
# is already known to be broken.
set -eu

if [ "$#" -ne 2 ]; then
    echo "Usage: bash prepare_run.sh TAKEAWAY NEW_RUN_DIR" >&2
    exit 2
fi
package_dir=$(cd "$(dirname "$0")" && pwd)
sdk_dir=$(cd "$package_dir/../.." && pwd)
rtl_dir="$sdk_dir/scr1/src"
takeaway=$1
run=$2

status=0
for input in \
    "$takeaway/Makefile" \
    "$takeaway/block.setup.gf" \
    "$package_dir/block.setup.gf" \
    "$package_dir/block.steps.gf" \
    "$package_dir/check_setup.py" \
    "$package_dir/data/rtl.f" \
    "$package_dir/data/scr1_top_axi_func.sdc" \
    "$package_dir/data/config/scr1_arch_custom.svh" \
    "$rtl_dir/core.files" ; do
    if [ ! -f "$input" ]; then
        echo "Missing input: $input" >&2
        status=1
    fi
done
for directory in "$rtl_dir/includes" "$rtl_dir/core" "$rtl_dir/top" ; do
    if [ ! -d "$directory" ]; then
        echo "Missing input directory: $directory" >&2
        status=1
    fi
done
if [ "$status" -ne 0 ]; then
    exit 1
fi

# block.steps.gf sources ../flow relative to the run directory.
if [ ! -d "$run/../flow" ]; then
    printf 'Note: %s not found next to the run; block.steps.gf needs the Base\n' \
        "$run/../flow" >&2
    printf '      Flow layout (run dir as a sibling of flow/).\n' >&2
fi

# mkdir fails if the destination already contains a run.
mkdir -- "$run"
cp -- "$takeaway/Makefile" "$run/Makefile"
cp -- "$takeaway/block.setup.gf" "$run/takeaway.setup.gf"
cp -- "$package_dir"/block.{setup,steps}.gf "$run/"
cp -R -- "$package_dir/data" "$run/data"
mkdir -- "$run/data/rtl"
cp -R -- "$rtl_dir"/{includes,core,top} "$run/data/rtl/"
cp -- "$package_dir/check_setup.py" "$run/check_setup.py"
mkdir -p -- "$run/work_area/genus/tasks/SynGen"

# Provenance of the copied sources, recorded in manifest.txt.
SCR1_SRC_COMMIT=$(git -C "$package_dir" rev-parse HEAD 2>/dev/null || echo unavailable)
SCR1_SRC_BRANCH=$(git -C "$package_dir" rev-parse --abbrev-ref HEAD 2>/dev/null || echo unavailable)
SCR1_SRC_DIRTY=$(git -C "$package_dir" status --porcelain 2>/dev/null | wc -l | tr -d ' ')
export SCR1_SRC_COMMIT SCR1_SRC_BRANCH SCR1_SRC_DIRTY

if command -v python3 >/dev/null 2>&1; then
    if ! python3 "$run/check_setup.py" --run-dir "$run" --write-manifest ; then
        printf 'Pre-flight check failed; fix the findings before launching Genus.\n' >&2
        exit 1
    fi
else
    printf 'python3 not found: pre-flight check and manifest were skipped.\n' >&2
fi

printf 'Prepared %s (scr1_top_axi)\n' "$run"
