#!/bin/bash
set -e

echo "Running on host: $(hostname)"
echo "Running in initial directory: $(pwd)"
echo "Loading FEDRA environment"
source /afs/cern.ch/user/s/snd2cern/public/enter_sndsw.sh
source /afs/cern.ch/user/s/snd2cern/public/fedraload.sh

# Input arguments
tarfile="$1"
shift
bad_plates=("$@") # Remaining arguments are bad plates

# Extract cell and brick from tar filename
basename="${tarfile%.tar.gz}"
cell="${basename%_*}"
brick="${basename##*_}"

echo "Tar file: $tarfile"
echo "Cell: $cell"
echo "Brick: $brick"
echo "Broken plates: ${bad_plates[*]}"

# -------------------------------------------------------
# STEP 1 — Create a LOCAL scratch area for all processing
# -------------------------------------------------------

# Use /scratch if on lxplus, or any local temp dir
SCRATCH_DIR="/tmp/$USER/emurepair_job_${RANDOM}"
echo "Creating scratch working directory: $SCRATCH_DIR"
mkdir -p "$SCRATCH_DIR"
cd "$SCRATCH_DIR"
echo "Running now in scratch directory: $(pwd)"

# -------------------------------------------------------
# STEP 2 — Download the tarball into local scratch
# -------------------------------------------------------

echo "Fetching tarball from EOS..."
xrdcp -f root://eosuser.cern.ch//eos/experiment/sndlhc/users/vacharit/emureco/condor_inputs_local/$tarfile .
echo "Unpacking..."
tar -xzf $tarfile
cd ${cell}/${brick}

# -------------------------------------------------------
# STEP 3 — Copy FEDRA repair scripts
# -------------------------------------------------------

echo "Preparing cell..."
SCRIPTS_DIR="/afs/cern.ch/user/v/vacharit/emurepair/src"
cp "$SCRIPTS_DIR"/{check_mos.C,check_t.C,genmos.sh,genrep.C,proc_repair.sh,relink.sh} . || echo "Some files may be missing"
chmod +x proc_repair.sh relink.sh

# -------------------------------------------------------
# STEP 4 — TEMP (RUN1 ONLY?) Copy any missing AFF files from global storage
# -------------------------------------------------------
echo "Copying missing AFF files from global AFF directory..."
AFF_SOURCE="/eos/experiment/sndlhc/emulsionData/emureco_Napoli/RUN1/${brick}/AFF"
AFF_LOCAL="AFF"
mkdir -p "$AFF_LOCAL"

if [[ -d "$AFF_SOURCE" ]]; then
  for file in "$AFF_SOURCE"/*; do
    base=$(basename "$file")
    if [[ ! -f "$AFF_LOCAL/$base" ]]; then
      echo "Copying $base from global AFF"
      cp "$file" "$AFF_LOCAL/$base"
    else
      echo "Already present locally: $AFF_LOCAL/$base"
    fi
  done
else
  echo "Global AFF source $AFF_SOURCE does not exist."
fi
# TEMP - FIX BAD LINKS - Re-link
./relink.sh


# -------------------------------------------------------
# STEP 5 — Run repair script
# -------------------------------------------------------

# Construct the arguments (brick and bad plates) for proc_repair.sh
args=("$brick")
for plate in "${bad_plates[@]}"; do
  args+=("${plate#p}")
done

echo "Running proc_repair.sh ${args[*]}"
./proc_repair.sh "${args[@]}"

# -------------------------------------------------------
# STEP 6 — Tar results and copy back to EOS
# -------------------------------------------------------

cd ../..
out_tar="${cell}_${brick}_out.tar.gz"
tar -czf "$out_tar" "${cell}/"

echo "Copying tarball to EOS..."
if xrdcp -f "$out_tar" root://eosuser.cern.ch//eos/experiment/sndlhc/users/vacharit/emureco/condor_outputs_local/; then
  echo "Output tarball copied successfully to EOS."
else
  echo "Output tarball copy failed." >&2
  exit 1
fi

echo "Cleaning up scratch area..."
rm -rf "$SCRATCH_DIR"

echo "All done."
