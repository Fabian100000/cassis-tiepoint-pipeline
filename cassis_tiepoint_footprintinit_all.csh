#!/bin/csh -f
#
# Authors: Dr. Sarah Sutton & Fabian Campos
# Origin: Lunar and Planetary Laboratory – Spring 2025
# File: cassis_tiepoint_footprintinit_all.csh
# Purpose: Runs footprint initialization for all PAN cube images in the current directory.
#          Uses ISIS3’s footprintinit to generate geographic footprints, which are
#          later used for image overlap detection and control network generation.
#
#------------------------------------------------------------------------------------------#

source "$unit_scripts/cassis_config.csh"

set from_all_file = "from_all.lis"
ls *_PAN_*.cub | tee $from_all_file

footprintinit from=\$1 \
              linc=$fp_linc \
              sinc=$fp_sinc \
              maxemission=$fp_maxemission \
              maxincidence=$fp_maxincidence \
              increaseprecision=$fp_increaseprecision \
              -batchlist="$from_all_file"


