#!/bin/csh -f
#
# Authors: Dr. Sarah Sutton & Fabian Campos
# Origin: Lunar and Planetary Laboratory – Spring 2025
# File: cassis_tiepoint_cnet_merge.csh
# Purpose: Collects and merges all per-pair control networks produced by the
#          cnet_generation step into one unified merged network using ISIS3 cnetmerge.
#          Ensures duplicate points are merged and preserves network metadata.
#
#------------------------------------------------------------------------------------------#

source "$unit_scripts/cassis_config.csh"

# Define input/output file names.
set pointreg_input_file    = "pointreg_input.lis"
set merged_onet            = "cnet_merged.net"    
set cnetmerge_input_file   = "cnetmerge_input.lis"

rm -f "$cnetmerge_input_file" "$merged_onet"

# collect all pair pointreg networks
ls pointreg_???_???.net | tee $cnetmerge_input_file
echo "cnetmerge input file created successfully."

if (! -s "$cnetmerge_input_file") then
    echo "No per-pair pointreg nets found to merge."
    exit 1
endif

cnetmerge inputtype=list \
          clist="$cnetmerge_input_file" \
          onet="$merged_onet" \
          networkid="$networkid" \
          description="$description" \
          duplicatepoints=merge

if ( -s "$merged_onet" ) then
    echo "cnetmerge output file created successfully."
else
    echo "cnetmerge failed to create output file."
    exit 1
endif

exit 0