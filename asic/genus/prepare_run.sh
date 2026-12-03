#!/usr/bin/env bash
# Materialize a portable Base Flow run beside its site's flow/ directory.
set -eu

if [ "$#" -ne 2 ]; then
    echo "Usage: bash prepare_run.sh TAKEAWAY NEW_RUN_DIR" >&2
    exit 2
fi
package_dir=$(cd "$(dirname "$0")" && pwd)
rtl_dir="$package_dir/../../scr1/src"
takeaway=$1
run=$2

for input in "$takeaway/Makefile" "$takeaway/block.setup.gf" "$rtl_dir/core.files"; do
    if [ ! -f "$input" ]; then
        echo "Missing input: $input" >&2
        exit 1
    fi
done

# mkdir fails if the destination already contains a run.
mkdir -- "$run"
cp -- "$takeaway/Makefile" "$run/Makefile"
cp -- "$takeaway/block.setup.gf" "$run/takeaway.setup.gf"
cp -- "$package_dir"/block.{setup,steps}.gf "$run/"
cp -R -- "$package_dir/data" "$run/data"
mkdir -- "$run/data/rtl"
cp -R -- "$rtl_dir"/{includes,core,top} "$run/data/rtl/"
printf 'Prepared %s (scr1_top_axi)\n' "$run"
