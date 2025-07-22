#!/bin/bash
set -e

if [ $# -ne 1 ]; then
  echo "Usage: $0 cells.csv"
  exit 1
fi

csv_file="$1"

brick="b000123"
tar_output_dir="/eos/experiment/sndlhc/users/vacharit/emureco/condor_inputs_local"
source_base="/eos/experiment/sndlhc/emulsionData/emureco_Napoli/RUN1/${brick}/cells"

mkdir -p "$tar_output_dir"

max_jobs=8  # Number of parallel tar processes

tail -n +2 "$csv_file" | cut -d',' -f1 | while read -r cell || [[ -n "$cell" ]]; do
  (
    echo "[INFO] Processing $cell"
    src_path="${source_base}/${cell}/${brick}"
    tar_name="${cell}_${brick}.tar.gz"
    tar_path="${tar_output_dir}/${tar_name}"

    if [ -d "$src_path" ]; then
      echo "[INFO] Creating $tar_name"
      tar -czf "$tar_path" -C "$source_base" "${cell}/${brick}" \
        && echo "[OK] Created $tar_name" \
        || echo "[ERROR] Failed to create $tar_name"
    else
      echo "[WARN] Skipping $cell — not found at $src_path"
    fi
  ) &

  # Control max parallel jobs
  while [ "$(jobs -rp | wc -l)" -ge "$max_jobs" ]; do
    sleep 1
  done
done

wait
echo "[DONE] All tarballs created in $tar_output_dir"
