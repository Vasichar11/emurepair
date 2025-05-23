#!/bin/bash
set -e

if [ $# -ne 1 ]; then
  echo "Usage: $0 cells_to_repair.csv"
  exit 1
fi

csv_file="$1"

brick="b000123"
tar_output_dir="/eos/experiment/sndlhc/users/vacharit/emureco/condor_inputs_local"
source_base="/eos/experiment/sndlhc/emulsionData/2022/emureco_Napoli/RUN1/${brick}/cells"

mkdir -p "$tar_output_dir"

tail -n +2 "$csv_file" | cut -d',' -f1 | while read cell; do
  echo "Processing $cell"

  src_path="${source_base}/${cell}/${brick}"
  tar_name="${cell}_${brick}.tar.gz"
  tar_path="${tar_output_dir}/${tar_name}"

  if [ -d "$src_path" ]; then
    echo "Creating $tar_name"
    tar -czvf "$tar_path" -C "$source_base" "${cell}/${brick}"
  else
    echo "Warning! Skipping $cell — not found at $src_path"
  fi
done

echo "Finished! All tarballs created in $tar_output_dir"
