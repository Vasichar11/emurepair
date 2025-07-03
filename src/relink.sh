#!/bin/bash
# relink.sh -- Run inside the main cell directory (where all pNNN exist)

for n in $(seq 1 57); do
  n10=$((10#$n))
  pn=$(printf "%03d" "$n10")
  p2d=$(printf "%02d" "$n10")
  ln -sf /eos/experiment/sndlhc/emulsionData/Napoli/SND/mic2/RUN1_W2_B3/P${p2d}/tracks.raw.root p${pn}/123.${n10}.0.0.raw.root
done
