#!/bin/csh -f
#
# Authors: Dr. Sarah Sutton & Fabian Campos
# Origin: Lunar and Planetary Laboratory – Spring 2025
# File: cassis_tiepoint_config.csh
# Purpose: Defines all global parameters, paths, and tuning constants used by
#          the CASSIS tiepoint pipeline scripts. This includes:
#          - Absolute path to the unit_scripts folder.
#          - Default tuning values for footprintinit, autoseed, and pointreg.
#          - Global metadata used during network creation and merging.
#
#------------------------------------------------------------------------------------------#

unset noclobbler

# EDIT THIS LINE WITH THE ABSOLUTE PATH TO ALL SCRIPTS CONTAINED IN ONE FOLDER 
set unit_scripts = "/ABSOLUTE/PATH/TO/YOUR/unit_scripts"

# ====== Footprintinit Tuning ====== # 
set fp_linc = 10
set fp_sinc = 10
set fp_maxemission = 89
set fp_maxincidence = 89
set fp_increaseprecision = "true"

# ========== Description Tuning ========== #
set networkid     = "networkid_combined"
set description   = "Framelets overlap..."

# ========== Path Tuning ========== #
set autoseed_path   = "/data/cassis/Users/fabian15/controlnettesting/presets/autoseed_grid.def"
set pointreg_path   = "/data/cassis/Users/fabian15/controlnettesting/presets/autoreg_samples_lines_testing.def"  

# ========== Pointreg Tuning ========== #
set tiepoint_min_target    = 2 
set pointreg_tolerances    = ( 0.7 0.6 0.5 )
set pointreg_samples       = 25
set pointreg_lines         = 25

# ========== Autoseed Tuning ========== #
set autoseed_starting_x    = 500
set autoseed_starting_y    = 250
set autoseed_min_spacing   = 30