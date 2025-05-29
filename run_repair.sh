#!/bin/bash
set -e

echo "Running on host: $(hostname)"
echo "Running in directory: $(pwd)"
echo "Loading FEDRA environment"
source /afs/cern.ch/user/s/snd2cern/public/enter_sndsw.sh
source /afs/cern.ch/user/s/snd2cern/public/fedraload.sh

# Input arguments
tarfile="$1"
shift
bad_plates=("$@")  # All remaining arguments

# Extract cell and brick from tar filename
basename="${tarfile%.tar.gz}"
cell="${basename%_*}"
brick="${basename##*_}"

echo "Tar file: $tarfile"
echo "Cell: $cell"
echo "Brick: $brick"
echo "Broken plates: ${bad_plates[*]}"

echo "Fetching tarball from EOS..."
xrdcp -f root://eosuser.cern.ch//eos/experiment/sndlhc/users/vacharit/emureco/condor_inputs_local/$tarfile .

echo "Unpacking"
mkdir -p workdir
cd workdir
tar -xzf ../$tarfile
cd ${cell}/${brick}

echo "🔧 Preparing cell..."
SCRIPTS_DIR="/afs/cern.ch/user/v/vacharit/emurepair/src"
cp "$SCRIPTS_DIR"/{check_mos.C,check_t.C,genmos.sh,genrep.C,proc_repair.sh} . || echo "Some files may be missing"
chmod +x proc_repair.sh
mkdir -p report/al

# Call repair script with brick and plate numbers (without 'p')
args=("$brick")
for plate in "${bad_plates[@]}"; do
  args+=("${plate#p}")
done

echo "Running proc_repair.sh ${args[*]}"
./proc_repair.sh "${args[@]}"

echo "Tarring output"
cd ../..
out_tar="${cell}_${brick}_out.tar.gz"
tar -czf "$out_tar" "${cell}/"

echo "Copying tarball to EOS"
if xrdcp -f "$out_tar" root://eosuser.cern.ch//eos/experiment/sndlhc/users/vacharit/emureco/condor_outputs_local/; then
  echo "Output tarball copied"
else
  echo "Output tarball copy failed" >&2
  exit 1
fi
