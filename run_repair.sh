#!/bin/bash
set -e

echo "Running on host: $(hostname)"
echo "Running in initial directory: $(pwd)"
echo "Loading FEDRA environment"
source /afs/cern.ch/user/s/snd2cern/public/enter_sndsw.sh
source /afs/cern.ch/user/s/snd2cern/public/fedraload.sh

# Input arguments
cell_x="$1"
cell_y="$2"
brick="$3"
broken_plate="$4"

brickfolder=$(printf "b%06d" "$brick")
cellfolder="cell_${cell_x}_${cell_y}"

echo "Cell X: $cell_x"
echo "Cell Y: $cell_y"
echo "Brick: $brick"
echo "Brick folder: $brickfolder"
echo "Cell folder: $cellfolder"
echo "Broken plate: p$(printf '%03d' $broken_plate)"

# -------------------------------------------------------
# STEP 1 — Create LOCAL scratch area
# -------------------------------------------------------

SCRATCH_DIR="/tmp/$USER/emurepair_job_${RANDOM}"
echo "Creating scratch working directory: $SCRATCH_DIR"
mkdir -p "$SCRATCH_DIR"
cd "$SCRATCH_DIR"

# -------------------------------------------------------
# STEP 2 — Move into the input folder
# -------------------------------------------------------

echo "Entering cell folder staged by Condor..."
cd ../${cellfolder}/${brickfolder}

# -------------------------------------------------------
# STEP 3 — Copy FEDRA repair scripts
# -------------------------------------------------------

echo "Preparing cell..."
SCRIPTS_DIR="/afs/cern.ch/user/v/vacharit/emurepair/src"
cp "$SCRIPTS_DIR"/{check_mos.C,check_t.C,genmos.sh,genrep.C,proc_repair.sh,relink.sh} . || echo "Some files may be missing"
chmod +x proc_repair.sh relink.sh

# -------------------------------------------------------
# STEP 4 — Copy missing AFF files from global storage
# -------------------------------------------------------

echo "Copying missing AFF files from global AFF directory..."
AFF_SOURCE="/eos/experiment/sndlhc/emulsionData/emureco_Napoli/RUN1/${brickfolder}/AFF"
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

# TEMP relink
./relink.sh

# -------------------------------------------------------
# STEP 5 — Run repair script
# -------------------------------------------------------

plate_str=$(printf "%03d" $broken_plate)
echo "Running proc_repair.sh $brick $plate_str"
./proc_repair.sh $brick $plate_str

# -------------------------------------------------------
# STEP 6 — Package results
# -------------------------------------------------------

cd ../../
out_tar="${cellfolder}_${brickfolder}_out.tar.gz"
echo "Creating output tarball: $out_tar"
tar -czf "$out_tar" "${cellfolder}/"

echo "Leaving Condor to handle upload of $out_tar"

echo "Cleaning up scratch area..."
rm -rf "$SCRATCH_DIR"

echo "All done."
