#!/bin/bash
set -e

if [ $# -ne 2 ]; then
  echo "Usage: $0 b000123 cells_to_repair.csv"
  exit 1
fi

brick="$1"
cells="$2"
output_sub="repair.sub"

mkdir -p logs

cat <<EOF > $output_sub
Executable = run_repair.sh
Arguments = \$(cell) \$(brick)
should_transfer_files = YES
when_to_transfer_output = ON_EXIT
transfer_output_files = ""

Log    = logs/repair_\$(cell)_\$(brick).log
Output = logs/repair_\$(cell)_\$(brick).out
Error  = logs/repair_\$(cell)_\$(brick).err

RequestCpus = 1
RequestDisk = 66560000
RequestMemory = 23000
+JobFlavour = "workday"

Queue cell, brick from (
EOF

tail -n +2 "$cells" | cut -d',' -f1 | while read cell; do
  echo "  $cell $brick" >> "$output_sub"
done

echo ")" >> "$output_sub"

echo "Generated $output_sub for brick $brick using $cells"
