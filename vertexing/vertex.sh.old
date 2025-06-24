#!/bin/bash
# Arguments: $(CELL)

CELL=$1
BRICK=123
EOS_INPUT=/eos/experiment/sndlhc/users/vacharit/emureco/condor_inputs_local
EOS_OUTPUT=/eos/experiment/sndlhc/users/vacharit/emureco/condor_outputs_local
WORKDIR=$TMPDIR
LOGNAME=${CELL}_vertexing.log

echo "Preparing vertexing for $CELL"

# Copy tarball from EOS
xrdcp root://eosuser.cern.ch/${EOS_INPUT}/${CELL}_b000123.tar.gz .
tar -xzf ${CELL}_b000123.tar.gz
cd ${CELL}/b000${BRICK}

# Load FEDRA environment
source /afs/cern.ch/user/s/snd2cern/public/enter_sndsw.sh
source /afs/cern.ch/user/s/snd2cern/public/fedraload.sh

# Run vertexing
echo "Running: emvertex -set=${BRICK}.0.0.0 -v=2"
emvertex -set=${BRICK}.0.0.0 -v=2 > $LOGNAME 2>&1

# Prepare output directory on EOS
xrdfs eosuser.cern.ch mkdir -p ${EOS_OUTPUT}/${CELL}

# Copy outputs
xrdcp b000${BRICK}.0.0.0.vtx.root root://eosuser.cern.ch/${EOS_OUTPUT}/${CELL}/ || exit 4
xrdcp $LOGNAME root://eosuser.cern.ch/${EOS_OUTPUT}/${CELL}/ || exit 5

echo "Done: Output for $CELL is in ${EOS_OUTPUT}/${CELL}/"
