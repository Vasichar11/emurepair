#!/bin/bash
set -e

brick_full=$1      # e.g. b000123
brick=$(echo "$brick_full" | sed 's/^b0*//')  # → 123
shift
plates=("$@")

do_align=1
do_track=1
do_vertex=0

if [ "$do_align" == 1 ]; then
    echo "🔧 Running alignment for brick $brick"

    # Backup .set.root file
    if [[ -f ${brick}.0.0.0.set.root ]]; then
        mv ${brick}.0.0.0.set.root ${brick}.0.0.0.set.bad.root
    fi

    echo "📋 Received plate list: ${plates[*]}"

    for plate in "${plates[@]}"; do
        echo "➡️  Handling input: '$plate'"

        # Debug type check
        if ! [[ "$plate" =~ ^[0-9]+$ ]]; then
            echo "⚠️  Skipping invalid plate: '$plate' — not a numeric value"
            continue
        fi

        echo "✅ Valid plate number: $plate"

        plate_dir="p$(printf "%03d" "$plate")"
        if [[ -d "$plate_dir" && ! -d "${plate_dir}_bad" ]]; then
            echo "📦 Renaming $plate_dir → ${plate_dir}_bad"
            mv "$plate_dir" "${plate_dir}_bad"
        else
            echo "ℹ️  Plate directory $plate_dir not found or already renamed."
        fi

        next=$((plate+1))
        prev=$((plate-1))
        echo "🔁 Aligning with plates $next and $prev"

        makescanset -set=${brick}.0.0.0 -from_plate=57 -to_plate=1 -dzbase=195
        cp align_1.rootrc align.rootrc
        echo "▶️ emalign -A=${brick}.${next}.0.0 -B=${brick}.${prev}.0.0"
        /usr/bin/time -v emalign -A=${brick}.${next}.0.0 -B=${brick}.${prev}.0.0 -new -v=2

        makescanset -set=${brick}.0.0.0 -from_plate=57 -to_plate=1 -dzbase=195
        cp align_2.rootrc align.rootrc
        /usr/bin/time -v emalign -A=${brick}.$((plate+1)).0.0 -B=${brick}.$((plate-1)).0.0 -new -v=2

        makescanset -set=${brick}.0.0.0 -from_plate=57 -to_plate=1 -dzbase=195
        cp align_3.rootrc align.rootrc
        /usr/bin/time -v emalign -A=${brick}.$((plate+1)).0.0 -B=${brick}.$((plate-1)).0.0 -new -v=2
    done
fi

if [ "$do_track" == 1 ]; then
    makescanset -set=${brick}.0.0.0 -from_plate=57 -to_plate=1 -dzbase=195 -suff=mos.root > out/${brick}.0.0.0.mks_tr.txt 2>&1
    cp track_realign.rootrc track.rootrc
    echo track_realign && /usr/bin/time -v emtra -set=${brick}.0.0.0 -v=2 -new > out/track_realign.txt 2>&1
    cat track.rootrc >> out/track_realign.txt

    cp track_unbend.rootrc track.rootrc
    echo track_unbend1 && /usr/bin/time -v emtra -set=${brick}.0.0.0 -v=2 -new > out/track_unbend1.txt 2>&1
    cat track.rootrc >> out/track_unbend1.txt

    echo unbend1 && /usr/bin/time -v emunbend -set=${brick}.0.0.0 -v=2 -corraff > out/unbend1.txt 2>&1
    cat unbend.rootrc >> out/unbend1.txt

    echo track_unbend2 && /usr/bin/time -v emtra -set=${brick}.0.0.0 -v=2 -new > out/track_unbend2.txt 2>&1
    cat track.rootrc >> out/track_unbend2.txt

    echo unbend2 && /usr/bin/time -v emunbend -set=${brick}.0.0.0 -v=2 -alg5g -corraff > out/unbend2.txt 2>&1
    cat unbend.rootrc >> out/unbend2.txt

    echo track_unbend3 && /usr/bin/time -v emtra -set=${brick}.0.0.0 -v=2 -new > out/track_unbend3.txt 2>&1
    cat track.rootrc >> out/track_unbend3.txt

    echo unbend3 && /usr/bin/time -v emunbend -set=${brick}.0.0.0 -v=2 -corraff > out/unbend3.txt 2>&1
    cat unbend.rootrc >> out/unbend3.txt

    cp track_dosh.rootrc track.rootrc
    echo track_unbend4 && /usr/bin/time -v emtra -set=${brick}.0.0.0 -v=2 -new > out/track_unbend4.txt 2>&1
    cat track.rootrc >> out/track_unbend4.txt

    cp unbend_tree.rootrc unbend.rootrc
    echo unbend4 && /usr/bin/time -v emunbend -set=${brick}.0.0.0 -v=2 -alg5g > out/unbend4.txt 2>&1
    cat unbend.rootrc >> out/unbend4.txt
fi

if [ "$do_vertex" == 1 ]; then
    echo emvertex && /usr/bin/time -v emvertex -set=${brick}.0.0.0 -v=2 > out/vertex.txt 2>&1
    cat vertex.rootrc >> out/vertex.txt
fi
