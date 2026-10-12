#!/bin/bash

set -e

module load cellgen/singularity

export LSB_DEFAULTGROUP=cellgeni

# Default parameters
INPUT="/lustre/scratch127/cellgen/cellgeni/tickets/tic-3729/scautoqc-results-invitro/scautoqc_all_invitro_v3_2.h5ad"
BATCH="Batch"
OUTPUT_DIR="/lustre/scratch127/cellgen/cellgeni/tickets/tic-3729/UMAP_all_woremove2_26jan"
USE_CLUSTER=true

# Create output directory if it doesn't exist
mkdir -p "$OUTPUT_DIR"

# Construct the command
CMD="./integrate_pooled_data_newerimage_phase_all_woremove_rvb1.py --use-env --input $INPUT --batch $BATCH --output-dir $OUTPUT_DIR"

# Add cluster flag if requested
if [ "$USE_CLUSTER" = true ]; then
  CMD="$CMD --cluster"
fi

# Run the command
#echo "Executing: $CMD"
$CMD
