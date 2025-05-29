#!/bin/bash
set -e

if [ $# -ne 1 ]; then
  echo "Usage: $0 /path/to/base_dir"
  exit 1
fi

base_dir="$1"

for cell_path in "$base_dir"/cell_*; do
    cell_name=$(basename "$cell_path")
    brick=$(basename "$(dirname "$cell_path")")  # e.g. b000022
    trk_file="$cell_path/${brick}/${brick}.0.0.0.trk.root"

    if [[ -f "$trk_file" ]]; then
        echo "=== Processing $trk_file ==="
        root -l -b -q "$trk_file" check_t.C

        # Rename output to avoid overwrite
        mv tr.png "tr_${cell_name}.png"
    else
        echo "!!! Missing: $trk_file"
    fi
done
