#!/bin/bash
#set -e # Stops execution on application errors, comment for now
# ./proc_repair.sh b000123 27 12
brick_full=$1      # e.g. b000123
brick=$(echo "$brick_full" | sed 's/^b0*//')  # parsed, 123
shift
plates=("$@")      # All broken plate numbers (e.g. 27 12)

do_align=1
do_track=1
do_vertex=0

if [ "$do_align" == 1 ]; then
    # Backup .set.root file
    if [[ -f ${brick}.0.0.0.set.root ]]; then
        mv ${brick}.0.0.0.set.root ${brick}.0.0.0.set.bad.root
    fi

    echo "Received broken plates: ${plates[*]}"
    for plate in "${plates[@]}"; do
        # Remove leading p and zeros
        plate_num=$(echo "$plate" | sed 's/^p//; s/^0*//')
        plate_dir="p$(printf "%03d" "$plate_num")"
        if [[ -d "$plate_dir" && ! -d "${plate_dir}_bad" ]]; then
            mv "$plate_dir" "${plate_dir}_bad"
        fi
        echo "Aligning $brick, exclude plate $plate (plate_num: $plate_num)"
        for align_rc in align_1.rootrc align_2.rootrc align_3.rootrc; do
            makescanset -set=${brick}.0.0.0 -from_plate=57 -to_plate=1 -dzbase=195
            cp $align_rc align.rootrc
            next=$((plate_num + 1))
            prev=$((plate_num - 1))
            /usr/bin/time -v emalign -A=${brick}.${next}.0.0 -B=${brick}.${prev}.0.0 -new -v=2 || true # Ignore errors temporarily (because it exits in condor)
        done
    done

fi

if [ "$do_track" == 1 ]; then
    echo "=== STARTING TRACKING ==="
    makescanset -set=${brick}.0.0.0 -from_plate=57 -to_plate=1 -dzbase=195 -suff=mos.root > out/${brick}.0.0.0.mks_tr.txt 2>&1
    cp track_realign.rootrc track.rootrc
    /usr/bin/time -v emtra -set=${brick}.0.0.0 -v=2 -new > out/track_realign.txt 2>&1
    cat track.rootrc >> out/track_realign.txt
    cp track_unbend.rootrc track.rootrc
    /usr/bin/time -v emtra -set=${brick}.0.0.0 -v=2 -new > out/track_unbend1.txt 2>&1
    cat track.rootrc >> out/track_unbend1.txt
    /usr/bin/time -v emunbend -set=${brick}.0.0.0 -v=2 -corraff > out/unbend1.txt 2>&1
    cat unbend.rootrc >> out/unbend1.txt
    /usr/bin/time -v emtra -set=${brick}.0.0.0 -v=2 -new > out/track_unbend2.txt 2>&1
    cat track.rootrc >> out/track_unbend2.txt
    /usr/bin/time -v emunbend -set=${brick}.0.0.0 -v=2 -alg5g -corraff > out/unbend2.txt 2>&1
    cat unbend.rootrc >> out/unbend2.txt
    /usr/bin/time -v emtra -set=${brick}.0.0.0 -v=2 -new > out/track_unbend3.txt 2>&1
    cat track.rootrc >> out/track_unbend3.txt
    /usr/bin/time -v emunbend -set=${brick}.0.0.0 -v=2 -corraff > out/unbend3.txt 2>&1
    cat unbend.rootrc >> out/unbend3.txt
    cp track_dosh.rootrc track.rootrc
    /usr/bin/time -v emtra -set=${brick}.0.0.0 -v=2 -new > out/track_unbend4.txt 2>&1
    cat track.rootrc >> out/track_unbend4.txt
    cp unbend_tree.rootrc unbend.rootrc
    /usr/bin/time -v emunbend -set=${brick}.0.0.0 -v=2 -alg5g > out/unbend4.txt 2>&1
    cat unbend.rootrc >> out/unbend4.txt
fi

if [ "$do_vertex" == 1 ]; then
    echo "=== STARTING VERTEXING ==="
    /usr/bin/time -v emvertex -set=${brick}.0.0.0 -v=2 > out/vertex.txt 2>&1
    cat vertex.rootrc >> out/vertex.txt
fi

exit 0