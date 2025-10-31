#!/bin/csh -f
#
# Authors: Dr. Sarah Sutton & Fabian Campos
# Origin: Lunar and Planetary Laboratory – Spring 2025
# File: cassis_tiepoint_findimageoverlaps_filter_cubes.csh
# Purpose: Automates overlap discovery between stereo pairs of PAN cube images.
#          1. Scans the working directory for stereo_1 and stereo_2 image sets.
#          2. Runs ISIS3 findimageoverlaps on each pair.
#          3. Records all valid overlap combinations into all_overlaps_filter_cubes.lis.
#
#------------------------------------------------------------------------------------------#

unset noclobber

source "$unit_scripts/cassis_config.csh"

rm -f from_1.lis from_2.lis all_overlaps_filter_cubes.lis

# store all stereo 1 images
ls *_1*_PAN.cub | sort > from_1.lis
# store all stereo 2 images
ls *_2*_PAN.cub | sort > from_2.lis

# create array of stereo 1, 2 images
set cubs1 = (`cat from_1.lis`)
set cubs2 = (`cat from_2.lis`)

if ( $#cubs1 == 0 || $#cubs2 == 0 ) then 
    echo "No stereo 1 or 2 files found."
    exit 1
endif

set all_overlaps_filter_cubes_file = "all_overlaps_filter_cubes.lis"

foreach cub1 ($cubs1)
    echo "Processing $cub1."
    set found_overlaps = ""

    foreach cub2 ($cubs2)
        # pair inputs to findimageoverlaps
        set pair_from_file       = "from_${cub1}_${cub2}.lis"
        # contains any found overlaps
        set pair_overlaps_file   = "overlaps_${cub1}_${cub2}.lis"

        echo $cub1 >  $pair_from_file
        echo $cub2 >> $pair_from_file

        findimageoverlaps fromlist="$pair_from_file" overlaplist="$pair_overlaps_file"

        # if file contains overlaps 
        if ( -s $pair_overlaps_file ) then
            set found_overlaps = "$found_overlaps $cub2"
        endif

        rm -f $pair_from_file $pair_overlaps_file
    end

    # loop over generated list and format, add pair to final output
    if ( "$found_overlaps" != "" ) then
        foreach cub2 ($found_overlaps)
            echo "${cub1},${cub2}" >> $all_overlaps_filter_cubes_file
        end
    else
        echo "${cub1}" >> $all_overlaps_filter_cubes_file
    endif
end

if ( ! -s $all_overlaps_filter_cubes_file ) then
    echo "No overlaps found between any cubs."
    exit 1
else 
    echo "Finished processing all image pairs for overlap discovery into $all_overlaps_filter_cubes_file"
endif 

exit 0 