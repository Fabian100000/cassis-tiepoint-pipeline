#!/bin/csh -f

source ./config.csh

set pairs_file = "$all_raw_overlaps_file"
if (! -e "$pairs_file") then
    echo "Pairs file not found."
    exit 1
endif

# ==========  First try pointreg approach ========== #

foreach line (`cat $pairs_file`)

    # skips empty lines or invalid pairs
    if ("$line" !~ *,*) then
        echo "Line does not contain pair."
        continue
    endif

    set pair = `echo $line | tr ',' ' '`
    echo $pair

    set cub1 = $pair[1]
    echo $cub1

    set cub2 = $pair[2]
    echo $cub2

    set cub1_number = `echo $cub1 | cut -d'_' -f5`
    set cub2_number = `echo $cub2 | cut -d'_' -f5`

    set cub1_stitch = "${cub1}_stitch.cub"
    set sub2_stitch = "${cub2}_stitch.cub"

    echo "Processing $cub1_number and $cub2_number pair."

    set pair_from_file            = "from_${cub1_number}_${cub2_number}.lis"
    set pair_overlaps_file        = "overlaps_${cub1_number}_${cub2_number}.lis"
    set pair_onet_file            = "onet_${cub1_number}_${cub2_number}.net"
    set pair_pointreg_file        = "pointreg_${cub1_number}_${cub2_number}.net"
    set pair_pointreg_flat_file   = "pointreg_${cub1_number}_${cub2_number}_flat.csv"
    set pair_pointid              = "onet_pointid_${cub1_number}_${cub2_number}"

    echo $cub1_stitch >  $pair_from_file
    echo $cub2_stitch >> $pair_from_file
    
    foreach tolerance ($tolerance_list)

        set pair_autoreg_file = "autoreg_${cub1_number}_${cub2_number}_${tolerance}.def"

        echo "Object = AutoRegistration" > $pair_autoreg_file
        echo "  Group = Algorithm" >> $pair_autoreg_file
        echo "    Name         = MaximumCorrelation" >> $pair_autoreg_file
        echo "    Tolerance    = $tolerance" >> $pair_autoreg_file
        echo "  EndGroup" >> $pair_autoreg_file
        echo " " >> $pair_autoreg_file
        echo "  Group = PatternChip" >> $pair_autoreg_file
        echo "    Samples = 15" >> $pair_autoreg_file
        echo "    Lines   = 15" >> $pair_autoreg_file
        echo "    MinimumZScore = 1.5" >> $pair_autoreg_file
        echo "    ValidPercent = 80" >> $pair_autoreg_file
        echo "  EndGroup" >> $pair_autoreg_file
        echo " " >> $pair_autoreg_file
        echo "  Group = SearchChip" >> $pair_autoreg_file
        echo "    Samples = 25" >> $pair_autoreg_file
        echo "    Lines   = 25" >> $pair_autoreg_file
        echo "  EndGroup" >> $pair_autoreg_file
        echo -n "EndObject" >> $pair_autoreg_file

        autoseed fromlist="$pair_from_file" \
                 deffile="$autoseed_path" \
                 overlaplist="$pair_overlaps_file" \
                 onet="$pair_onet_file" \
                 networkid="$networkid" \
                 pointid="${pair_pointid}_???????" \
                 description="$description"
        echo "autoseed ran successfully with tolerance $tolerance."

        # Writes new pointreg log file to capture output from pointreg.
        set pair_pointreg_log = "pointreg_${cub1_number}_${cub2_number}.log"

        # Extracts nummber of tie points found from pointreg log.
        set points = `grep "Successful" "$pair_pointreg_log" | awk '{print $3}'`
        set total_points_measured = $points
        echo "$total_points_measured tie points found for pair ${cub1} and ${cub2} with tolerance $tolerance."

        if ( $total_points_measured >= $target ) then
            set autoreg_success = 1
            break
        endif
    end

    # ========== If autoreg fails, try autoseed approach ========== #

    if ( $autoreg_success == 0 ) then
        echo "autoreg did not yield sufficient tie points."
        echo "Trying autoseed approach."

        # Defines autoseed grid density and tie point count.
        set x_spacing = 250
        set y_spacing = 250
        set spacing_limit = 30
        set total_points_measured = 0

        while ( $total_points_measured < $target && `echo "$x_spacing >= $spacing_limit" | bc` )

            # Writes new autoseed grid file if target is not met, and removes existing autoseed files.
            set pair_autoseed_file = "autoseed_${cub1_number}_${cub2_number}_${x_spacing}_${y_spacing}.def"
            # rm -f "$pair_autoseed_file"

            echo "Group = PolygonSeederAlgorithm" > $pair_autoseed_file
            echo "  Name             = Grid" >> $pair_autoseed_file
            echo "  MinimumThickness = 0.3" >> $pair_autoseed_file
            echo "  MinimumArea      = 10000000" >> $pair_autoseed_file
            echo "  XSpacing         = $x_spacing" >> $pair_autoseed_file
            echo "  YSpacing         = $y_spacing" >> $pair_autoseed_file
            echo -n "End_Group" >> $pair_autoseed_file

            autoseed fromlist="$pair_from_file" \
                     deffile="$pair_autoseed_file" \
                     overlaplist="$pair_overlaps_file" \
                     onet="$pair_onet_file" \
                     networkid="$networkid" \
                     pointid="${pair_pointid}_???????" \
                     description="$description"
            echo "autoseed ran successfully with spacing $x_spacing, $y_spacing."

            # Writes new pointreg log file to capture output from pointreg.
            set pair_pointreg_log = "pointreg_${cub1_number}_${cub2_number}.log"

            pointreg fromlist="$pair_from_file" \
                     cnet="$pair_onet_file" \
                     deffile="$pair_autoseed_file" \
                     onet="$pair_pointreg_file" \
                     flatfile="$pair_pointreg_flat_file" \
                     outputignored=no > $pair_pointreg_log
            echo "pointreg ran successfully with spacing $x_spacing, $y_spacing."

            set points = `grep "Successful" "$pair_pointreg_log" | awk '{print $3}'`
            set total_points_measured = $points
            echo "$total_points_measured tie points found between ${cub1} and ${cub2} with spacing $x_spacing, $y_spacing."

            # rm -f $pair_autoseed_file

            if ( $total_points_measured < $target ) then
                @ x_spacing = $x_spacing / 2
                @ y_spacing = $y_spacing / 2
                echo "Insufficient tie points."
                echo "Reducing grid spacing to $x_spacing, $y_spacing."
            endif
        end
    endif

    # Deletes termporary pair files.
    # rm -f "$pair_from_file" "$pair_overlaps_file" "$pair_autoreg_file" "$pair_pointreg_log"

    # @ i++

end

echo "All pairs processed successfully."