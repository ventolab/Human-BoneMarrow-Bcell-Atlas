#!/bin/bash

set -e

module load cellgen/singularity

export LSB_DEFAULTGROUP=cellgeni

# Default parameters
INPUT="/lustre/scratch127/cellgen/cellgeni/tickets/tic-3729/scautoqc-results-BM2/scautoqc_ready4integrate_v3_noyoung.h5ad"
BATCH="Donor_ID"
OUTPUT_DIR="/nfs/team292/rv6/LEAP_new/UMAP/UMAP_BM_all_v5"
USE_CLUSTER=true
NEW_OBS="/nfs/team292/rv6/LEAP_new/UMAP/UMAP_BM_all_v5/scautoqc_integrated_newres_normlog_annotationv1_finalrev.csv"

# Create output directory if it doesn't exist
mkdir -p "$OUTPUT_DIR"

# Construct the command
CMD="./integrate_pooled_data_newerimage_phase.py --use-env --input $INPUT --batch $BATCH --output-dir $OUTPUT_DIR --obscsv $NEW_OBS"

# Add cluster flag if requested
if [ "$USE_CLUSTER" = true ]; then
  CMD="$CMD --cluster"
fi

# Run the command
#echo "Executing: $CMD"
$CMD
