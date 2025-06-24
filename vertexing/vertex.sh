#!/bin/bash
# Arguments: $(CELL)

CELL=$1
BRICK=123
EOS_INPUT=/eos/experiment/sndlhc/emulsionData/2022/emureco_Napoli/RUN1/b000123/cells
EOS_OUTPUT=/eos/experiment/sndlhc/users/vacharit/emureco/condor_outputs_local/vertexing
WORKDIR=$TMPDIR/${CELL}
LOGNAME=${CELL}_vertexing.log

echo "Preparing vertexing for $CELL"

mkdir -p $WORKDIR
cd $WORKDIR

# Copy only .trk and .set
xrdcp root://eosuser.cern.ch/${EOS_INPUT}/${CELL}/b000${BRICK}/b000${BRICK}.0.0.0.trk.root . || exit 2
xrdcp root://eosuser.cern.ch/${EOS_INPUT}/${CELL}/b000${BRICK}/b000${BRICK}.0.0.0.set.root . || exit 3
xrdcp root://eosuser.cern.ch/${EOS_INPUT}/${CELL}/b000${BRICK}/vertex.rootrc . || exit 4


mkdir -p ${CELL}/b000${BRICK}
mv b000${BRICK}.0.0.0.* ${CELL}/b000${BRICK}/
cd ${CELL}/b000${BRICK} || exit 1

# Load FEDRA environment
source /afs/cern.ch/user/s/snd2cern/public/enter_sndsw.sh
source /afs/cern.ch/user/s/snd2cern/public/fedraload.sh

# Run vertexing
echo "Running: emvertex -set=${BRICK}.0.0.0 -v=2"
emvertex -set=${BRICK}.0.0.0 -v=2 > $LOGNAME 2>&1

# Copy output back
xrdfs eosuser.cern.ch mkdir -p ${EOS_OUTPUT}/${CELL}
xrdcp b000${BRICK}.0.0.0.vtx.root root://eosuser.cern.ch/${EOS_OUTPUT}/${CELL}/
xrdcp $LOGNAME root://eosuser.cern.ch/${EOS_OUTPUT}/${CELL}/

echo "Done: Output for $CELL is in ${EOS_OUTPUT}/${CELL}/"
