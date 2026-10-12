# all/04 · Remove unused in-vitro hashtag groups from the merged object
#
# Reads scautoqc_all_invitro_v2.h5ad (from 03_merge_objects) and removes the cells whose hashtag call
# (In_vitro_52samples_mouse_hashing_results.csv, from 02_invitro_meta_hashing) is one of the 13 groups in
# protein_to_remove.csv (copy next to this script). Writes scautoqc_all_invitro_v3_2.h5ad, the input to scvi/.
# Same code as section 9 of 02_invitro_meta_hashing, re-run after the typos in protein_to_remove.csv were fixed.
# Source: tic-3729/create_invitro_v4.sh, run as LSF job 715276 (2026-01-26, "Successfully completed", max 98 GB).
# Everything below this header is verbatim; paths as run.
#
#BSUB -G cellgeni
#BSUB -q normal
#BSUB -n 1
#BSUB -M 350G
#BSUB -J "create_invitro_v4"
#BSUB -R "select[mem>350G] rusage[mem=350G]"
#BSUB -o %J.out
#BSUB -e %J.err

module load cellgen/conda
conda activate /software/cellgen/team278/bc8/envs/scvi2

python - <<'PY'
import scanpy as sc
import pandas as pd

adata = sc.read_h5ad("/lustre/scratch127/cellgen/cellgeni/tickets/tic-3729/scautoqc-results-invitro/scautoqc_all_invitro_v2.h5ad")

meta_all = pd.read_csv("/lustre/scratch127/cellgen/cellgeni/tickets/tic-3729/data_h5ad_invitro/meta/In_vitro_52samples_mouse_hashing_results.csv", index_col=1)

protein_remove = pd.read_csv("/lustre/scratch127/cellgen/cellgeni/tickets/tic-3729/data_h5ad_invitro/meta/protein_to_remove.csv", header=None)[0]

meta_all = meta_all[meta_all['Classification_protein'].isin(protein_remove)]

meta_all.index = meta_all.index.str.split('_').str[-1] + '-' + meta_all['Sample_ID']

adata = adata[~adata.obs_names.isin(meta_all.index)].copy()

adata.write("/lustre/scratch127/cellgen/cellgeni/tickets/tic-3729/scautoqc-results-invitro/scautoqc_all_invitro_v3_2.h5ad")

PY
