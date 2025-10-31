#!/bin/csh -f
#
# Authors: Dr. Sarah Sutton & Fabian Campos
# Origin: Lunar and Planetary Laboratory – Spring 2025
# File: cassis_pipeline.csh
# Purpose: Master pipeline that runs the full tiepoint generation process in sequence.
#          This script automates:
#          1. Footprint initialization over PAN cube images.
#          2. Overlap discovery over raw cube images.
#          3. Control network generation for stitch cube pairs.
#          4. Merging all per-pair control networks into a final combined network.
#
#------------------------------------------------------------------------------------------#

source "$unit_scripts/cassis_config.csh"

echo "Running pipeline..."

echo "1) Initialize Footprints over PAN Cube Images"
csh "$unit_scripts/cassis_tiepoint_footprintinit_all.csh"                   || exit 1

echo "2) Overlap Discovery over Raw Cube Images"
csh "$unit_scripts/cassis_tiepoint_findimageoverlaps_filter_cubes.csh"      || exit 1

echo "3) Overlap Discovery over Stitch Cube Images"
csh "$unit_scripts/cassis_tiepoint_cnet_generation.csh"                     || exit 1

echo "4) Merge Control Networks over Processed Pairs"
csh "$unit_scripts/cassis_tiepoint_cnet_merge.csh"                          || exit 1

echo "Pipeline ran successfully."
exit 0
