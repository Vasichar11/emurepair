#!/bin/bash
set -e

echo "Running on host: $(hostname)"
echo "Running in directory: $(pwd)"
echo "Loading FEDRA environment"
source /afs/cern.ch/user/s/snd2cern/public/enter_sndsw.sh
source /afs/cern.ch/user/s/snd2cern/public/fedraload.sh

cell=$1
brick=$2
filename=${cell}_${brick}.tar.gz
CSV_PATH="cells_to_repair.csv"

echo "Fetching $filename from EOS..."
xrdcp -f root://eosuser.cern.ch//eos/experiment/sndlhc/users/vacharit/emureco/condor_inputs_local/$filename .

echo "Unpacking"
mkdir -p workdir
cd workdir
tar -xzf ../$filename
cd ${cell}/${brick}

echo "🔧 Preparing cell..."
SCRIPTS_DIR="quality_scripts"
cp "$SCRIPTS_DIR"/{check_mos.C,check_t.C,genmos.sh,genrep.C,proc_repair.sh} . || echo "Some files may be missing"
chmod +x proc_repair.sh
mkdir -p report/al

[[ -f align_3.rootrc ]] && mv align_3.rootrc alignR1.rootrc
[[ -f align_2.rootrc ]] && mv align_2.rootrc alignR2.rootrc
[[ -f track_dosh.rootrc ]] && mv track_dosh.rootrc track_full.rootrc

echo "Exclude bad plates: $CSV_PATH"
# Rename bad plates to exclude them from processing
if [[ -f "$CSV_PATH" ]]; then
  echo "Excluding bad plates listed in $CSV_PATH"
  # Extract the matching row for the current cell
  bad_plates=$(awk -F, -v cell="$cell" '$1 == cell { print $2 }' "$CSV_PATH")
  if [[ -n "$bad_plates" ]]; then
    for plate in $bad_plates; do
      if [[ -e "$plate" ]]; then
        echo "Renaming bad plate $plate"
        mv "$plate" "${plate}_bad"
      fi
    done
  else
    echo "No bad plates for $cell"
  fi
else
  echo "Warning: cells_to_repair.txt not found $CSV_PATH"
fi

echo "Running proc_repair.sh"
./proc_repair.sh

echo "Tarring output"
cd ../..
tar -czf ${cell}_${brick}_out.tar.gz ${cell}/

echo "Copying tarball to EOS"
if xrdcp -f ${cell}_${brick}_out.tar.gz root://eosuser.cern.ch//eos/experiment/sndlhc/users/vacharit/emureco/condor_outputs_local/; then
  echo "Output tarball copied"
else
  echo "Output tarball copy failed" >&2
  exit 1
fi
