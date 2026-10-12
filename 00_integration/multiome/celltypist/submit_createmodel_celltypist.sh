#BSUB -G cellgeni
#BSUB -q gpu-normal
#BSUB -n 2
#BSUB -M 32G
#BSUB -J "celltypist_4samp[1-2]"
#BSUB -R "select[mem>32G] rusage[mem=32G]"
#BSUB -gpu "mode=shared:j_exclusive=no:gmem=10000:num=1"
#BSUB -o out%J.log
#BSUB -e err%J.log

module purge
module load cuda-12.1.1
module load cellgen/conda
conda activate /software/cellgen/team278/bc8/envs/celltypist2

LINE=$(sed -n "${LSB_JOBINDEX}p" run_list)
IFS=, read -r ADATA_PATH CELLTYPE OUTPUT_NAME <<< "$LINE"

NORMALISE=""  # set to "--normalise" if you want

echo python run_createmodel_celltypist.py \
  --adata_path $ADATA_PATH \
  --celltype $CELLTYPE \
  --output_name $OUTPUT_NAME \
  $NORMALISE

python run_createmodel_celltypist.py \
  --adata_path $ADATA_PATH \
  --celltype $CELLTYPE \
  --output_name $OUTPUT_NAME \
  $NORMALISE
