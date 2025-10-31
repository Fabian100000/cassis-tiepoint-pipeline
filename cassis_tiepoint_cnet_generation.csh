#!/bin/csh -f
#
# Authors: Dr. Sarah Sutton & Fabian Campos
# Origin: Lunar and Planetary Laboratory – Spring 2025
# File: cassis_tiepoint_cnet_generation.csh
# Purpose: Generates per-pair control networks for stitched stereo images.
#          This script:
#          1. Reads each image pair from all_overlaps_filter_cubes.lis.
#          2. Runs findimageoverlaps, autoseed, and pointreg.
#          3. Iteratively refines registration tolerance (0.7 → 0.6 → 0.5).
#          4. Falls back to adaptive autoseed grid if too few tiepoints are found.
#
#------------------------------------------------------------------------------------------#

unset noclobber

source "$unit_scripts/cassis_config.csh"

set all_overlaps_filter_cubes_file = all_overlaps_filter_cubes.lis

foreach line (`cat $all_overlaps_filter_cubes_file`)

    # skips empty lines or invalid pairs
    if ("$line" !~ *,*) then
        echo "Line does not contain pair."
        continue
    endif

    # removes command between pairs
    set pair = `echo $line | tr ',' ' '`
    echo $pair

    set cub1 = $pair[1]
    echo $cub1

    set cub2 = $pair[2]
    echo $cub2

    # grabs only number of each image
    set cub1_number = `echo $cub1 | cut -d'_' -f5`
    set cub2_number = `echo $cub2 | cut -d'_' -f5`

    # set cub1_stitch = "${cub1}_stitch.cub"
    # set cub2_stitch = "${cub2}_stitch.cub"

    # converts pair into stitch images
    set cub1_stitch = `echo "$cub1" | sed 's/.cub/_stitch.cub/'`
    set cub2_stitch = `echo "$cub2" | sed 's/.cub/_stitch.cub/'`

    echo "Processing $cub1_number and $cub2_number pair."

    # prepare file names
    set pair_from_file            = "from_${cub1_number}_${cub2_number}.lis"
    set pair_overlaps_file        = "overlaps_${cub1_number}_${cub2_number}.lis"
    set pair_onet_file            = "onet_${cub1_number}_${cub2_number}.net"
    set pair_pointreg_file        = "pointreg_${cub1_number}_${cub2_number}.net"
    set pair_pointreg_flat_file   = "pointreg_${cub1_number}_${cub2_number}_flat.csv"
    set pair_pointid              = "onet_pointid_${cub1_number}_${cub2_number}"
    set networkid                 = "network_name" 

    # store stitch cubes into pair files to be processed
    echo $cub1_stitch >  $pair_from_file
    echo $cub2_stitch >> $pair_from_file

    # pair_level_overlaps
    findimageoverlaps fromlist="$pair_from_file" overlaplist="$pair_overlaps_file"

    if (! -s "$pair_overlaps_file") then
        echo "No overlaps found between pair ${cub1} and ${cub2}."
        rm -f $pair_from_file $pair_overlaps_file
    else
        echo "Image overlaps between pair ${cub1} and ${cub2} were found successfully."
    endif

    #======= First try pointreg approach =======#

    set pointreg_success = 0

    foreach tolerance ($pointreg_tolerances)

        # Writes new pointreg file for new tolerance if target is not met.
        set pair_pointreg_file = "pointreg_${cub1_number}_${cub2_number}_${tolerance}.def"
        # rm -f "$pair_pointreg_file"

        echo "Object = pointregistration"               > $pair_pointreg_file
        echo "  Group = Algorithm"                     >> $pair_pointreg_file
        echo "    Name         = MaximumCorrelation"   >> $pair_pointreg_file
        echo "    Tolerance    = $tolerance"           >> $pair_pointreg_file
        echo "  EndGroup"                              >> $pair_pointreg_file
        echo ""                                        >> $pair_pointreg_file
        echo "  Group = PatternChip"                   >> $pair_pointreg_file
        echo "    Samples = 15"                        >> $pair_pointreg_file
        echo "    Lines   = 15"                        >> $pair_pointreg_file
        echo "    MinimumZScore = 1.5"                 >> $pair_pointreg_file
        echo "    ValidPercent = 80"                   >> $pair_pointreg_file
        echo "  EndGroup"                              >> $pair_pointreg_file
        echo ""                                        >> $pair_pointreg_file
        echo "  Group = SearchChip"                    >> $pair_pointreg_file
        echo "    Samples = $pointreg_samples"         >> $pair_pointreg_file
        echo "    Lines   = $pointreg_lines"           >> $pair_pointreg_file
        echo "  EndGroup"                              >> $pair_pointreg_file
        echo "EndObject"                               >> $pair_pointreg_file

        set pair_pointreg_log = "pointreg_${cub1_number}_${cub2_number}.log"

        autoseed fromlist="$pair_from_file" \
                 deffile="$autoseed_path" \
                 overlaplist="$pair_overlaps_file" \
                 onet="$pair_onet_file" \
                 networkid="$networkid" \
                 pointid="${pair_pointid}_???????" \
                 description="$description"
        echo "autoseed ran successfully."

        pointreg fromlist="$pair_from_file" \
                 cnet="$pair_onet_file" \
                 deffile="$pair_pointreg_file" \
                 onet="$pair_pointreg_file" \
                 flatfile="$pair_pointreg_flat_file" \
                 outputignored=no > $pair_pointreg_log
        echo "pointreg ran successfully with tolerance $tolerance."

        # Extracts nummber of tie points found from pointreg log.
        set points = `grep "Successful" "$pair_pointreg_log" | awk '{print $3}'`
        set total_points_measured = $points

        if ( $total_points_measured == "" ) then
            set total_points_measured = 0
        endif

        echo "$total_points_measured tie points found for pair ${cub1} and ${cub2} with tolerance $tolerance."

        if ( $total_points_measured >= $tiepoint_min_target ) then
            set pointreg_success = 1
            break
        endif
    end

    #======= If pointreg fails, try autoseed approach =======#

    if ( $pointreg_success == 0 ) then
        echo "pointreg did not yield sufficient tie points."
        echo "Trying autoseed approach."

        # Defines autoseed grid density and tie point count.
        set x_spacing = $autoseed_starting_x
        set y_spacing = $autoseed_starting_y
        set spacing_limit = 30
        set total_points_measured = 0

        while ( $total_points_measured < $tiepoint_min_target && $x_spacing >= $spacing_limit )

            # Writes new autoseed grid file if target is not met, and removes existing autoseed files.
            set pair_autoseed_file = "autoseed_${cub1_number}_${cub2_number}_${x_spacing}_${y_spacing}.def"
            # rm -f "$pair_autoseed_file"

            echo "Group = PolygonSeederAlgorithm" > $pair_autoseed_file
            echo "  Name             = Grid" >> $pair_autoseed_file
            echo "  MinimumThickness = 0.3" >> $pair_autoseed_file
            echo "  MinimumArea      = 10000000" >> $pair_autoseed_file
            echo "  XSpacing         = $x_spacing" >> $pair_autoseed_file
            echo "  YSpacing         = $y_spacing" >> $pair_autoseed_file
            echo "End_Group" >> $pair_autoseed_file

            # Writes new pointreg log file to capture output from pointreg.
            set pair_pointreg_log = "pointreg_${cub1_number}_${cub2_number}.log"

            autoseed fromlist="$pair_from_file" \
                     deffile="$pair_autoseed_file" \
                     overlaplist="$pair_overlaps_file" \
                     onet="$pair_onet_file" \
                     networkid="$networkid" \
                     pointid="${pair_pointid}_???????" \
                     description="$description"
            echo "autoseed ran successfully with spacing $x_spacing, $y_spacing."

            pointreg fromlist="$pair_from_file" \
                     cnet="$pair_onet_file" \
                     deffile="$pointreg_path" \
                     onet="$pair_pointreg_file" \
                     flatfile="$pair_pointreg_flat_file" \
                     outputignored=no > $pair_pointreg_log
            echo "pointreg ran successfully with spacing $x_spacing, $y_spacing."

            set points = `grep "Successful" "$pair_pointreg_log" | awk '{print $3}'`
            set total_points_measured = $points

            if ( $total_points_measured == "" ) then
                set total_points_measured = 0
            endif

            echo "$total_points_measured tie points found between ${cub1} and ${cub2} with spacing $x_spacing, $y_spacing."

            # rm -f $pair_autoseed_file

            if ( $total_points_measured < $tiepoint_min_target ) then
                @ x_spacing = $x_spacing / 2
                @ y_spacing = $y_spacing / 2
                echo "Insufficient tie points."
                echo "Reducing grid spacing to $x_spacing, $y_spacing."
            endif
        end
    endif

    # Deletes termporary pair files.
    # rm -f "$pair_from_file" "$pair_overlaps_file" "$pair_pointreg_file" "$pair_pointreg_log"

    # @ i++

end

echo "All pairs processed."  
