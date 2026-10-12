# 071 · Run dandelion-preprocess on each 10x VDJ lane (LSF job; run from the folder holding the per-lane subfolders)
# Outputs, per lane, read by 072_dandelion_outputs:
#   tic-3729/data_vdj/<lane>/dandelion/tmp/all_contig_igblast_db-all.tsv  -> "solved" object (productive/non-productive, isotype)
#   tic-3729/data_vdj/<lane>/dandelion/all_contig_dandelion.tsv           -> "mutation" object
# (tic-3729 = /lustre/scratch127/cellgen/cellgeni/tickets/tic-3729). Commands below are unchanged from the run.
#BSUB -G cellgeni
#BSUB -q long
#BSUB -n 16
#BSUB -M 16G
#BSUB -R "select[mem>16G] rusage[mem=16G]"
#BSUB -o out%J.log
#BSUB -e err%J.log

## make a folder with these subdirs for each sample:
#5841STDY7998693
#├── all_contig_annotations.csv
#└── all_contig.fasta

SIF="/nfs/cellgeni/singularity/images/sc-dandelion_0.3.7.sif"
CMD="singularity run --bind /nfs,/lustre $SIF"

$CMD dandelion-preprocess --chain IG --org human --filter_to_high_confidence --keep_trailing_hyphen_number
