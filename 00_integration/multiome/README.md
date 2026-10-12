# Multiome 3′ samples: QC, annotation and scVI (multiome)

**multiome = four 3′ gene-expression libraries from 10x Multiome (RNA + ATAC) runs**

This folder describes how the integrated object `UMAP_teich_3p_29jan_revv/scautoqc_integrated.h5ad`, read by `11_multiome`, was built. The four samples were QC'd with nf-scautoqc and labelled with CellTypist models. The models were trained on the four 5′ scRNA-seq samples matched to them, taken from the annotated bone marrow object. Raw counts were then put back into the annotated object and the samples were integrated across samples with scVI.

## Folder contents

- `launch/RESUME-scautoqc-subset7`: the Nextflow launch script for the QC run.
- `samples/samples.csv`: the four sample IDs passed as `--SAMPLEFILE`.
- `00_BMv5_filtered_forcelltypist.ipynb`: step 2a, the filtered BM-all reference object.
- `01_subset_5p_reference.ipynb`: step 2b, the 5′ reference cells.
- `celltypist/`: step 3, CellTypist model training.
  - `run_list`: one line per model (input object, label column, model file).
  - `submit_createmodel_celltypist.sh`: the LSF array job (one task per `run_list` line).
  - `run_createmodel_celltypist.py`: the training script.
- `02_annotate_cellcycle.ipynb`: step 4, labels, gene flags and cell-cycle phase.
- `03_restore_counts.ipynb`: step 5, raw counts back into `X`.
- `scvi/`: step 6, the scVI launcher, integration script and configuration.

The scripts and notebooks are included as they were run, so they contain paths from our compute environment. `01_subset_5p_reference` ran in `tic-3729/scautoqc-results-teich_3p/`; `03_restore_counts` ran in `tic-3729/`; `celltypist/` and `02_annotate_cellcycle` ran in `tic-3729/celltypist/jan26_models_4samps/`. To rerun the launch script, make the same replacements as in `../bm/README.md`. The comment about a metadata line is left over from a template.

## 1. QC with nf-scautoqc

`RESUME-scautoqc-subset7` runs the `subset_new` entry point on the four samples in `samples/samples.csv` (`--project_tag teich_3p`), writing `tic-3729/scautoqc-results-teich_3p/scautoqc_pooled_basic.h5ad` (23,525 cells × 36,601 genes). The input is the `filtered_feature_bc_matrix` gene-expression output of Cell Ranger ARC 2.0.1 for each sample, fetched from iRODS into `tic-3729/data_teich_3p/` (by `01_find_paths.sh` and `02_download_cellranger.sh` there).

| Multiome 3′ sample | Matched 5′ sample (step 2) |
|---|---|
| `LEAP_BMrna13188704`, `LEAP_BMrna13188705`, `LEAP_BMrna13193623`, `LEAP_BMrna13193624` | `LEAP_BMrna13197333`, `LEAP_BMrna13197334`, `LEAP_BMrna13197337`, `LEAP_BMrna13197338` |

The pairing is between the two groups of four as a whole; the notebooks do not match individual samples.

**Pipeline version.** nf-scautoqc [`v0.7.2-bcell-atlas`](https://github.com/cellgeni/nf-scautoqc/releases/tag/v0.7.2-bcell-atlas), as for the other QC runs (see `../all/README.md`).

## 2. 5′ reference cells

`00_BMv5_filtered_forcelltypist.ipynb` (original notebook `Multiome/ntb6c_…celltypist`) takes the annotated, log-normalised BM-all object ("BMv5"), adds `Study` and `Origin`, keeps annotation × origin groups with at least 50 cells and saves `…_BMallv5_filtered_forcelltypist.h5ad`. `01_subset_5p_reference.ipynb` takes the cells of the four matched 5′ samples from it and saves them as `teich_5p.h5ad`.

## 3. CellTypist models

`celltypist/submit_createmodel_celltypist.sh` is a two-task LSF array (GPU, 32 GB). Each task reads one line of `run_list` and runs `run_createmodel_celltypist.py`, which:

1. reads `teich_5p.h5ad` (already log-normalised, so `--normalise` is off)
2. downsamples to at most 2,500 cells per label (`celltypist.samples.downsample_adata`, `mode='each'`)
3. trains a CellTypist model with feature selection on GPU and writes it

| Model | Label column |
|---|---|
| `4samp_Fine.pkl` | `Final_annotation_rev_combined_v2_finalrev` |
| `4samp_Broad.pkl` | `Broad_annotation_final` |

Both models were written by LSF job 894017 (28 Jan 2026). The saved `submit_createmodel_celltypist.sh` was edited afterwards (30 Jan). The version that ran also passed `--ncells 2500`, which the script does not accept. `fire` ran the training, wrote the model, and then exited with code 2 on the unused argument.

## 4. Labels, gene flags and cell cycle

`02_annotate_cellcycle.ipynb`:

1. uses gene symbols as `var_names`, normalises to 10,000 counts per cell and log-transforms
2. predicts broad and fine labels with both models, with majority voting (`*_Broad`, `*_Fine` columns)
3. rebuilds the `cc`, `ig` and `tcr` gene flags from nf-scautoqc's gene lists, as in `../bm/02_metadata_cellcycle.ipynb` (542 `cc` genes)
4. scores cell-cycle phase with the lists in `../bm/gene_lists/`

It writes `celltypist/jan26_models_4samps/teich_3p_scqc_pooled_annotated.h5ad`. This object's `X` is log-normalised, not raw counts, which is why step 5 is needed.

## 5. Raw counts back into `X`

`03_restore_counts.ipynb` copies `X` from `scautoqc_pooled_basic.h5ad` (raw counts; same 23,525 cells × 36,601 genes) into the annotated object and saves `celltypist/jan26_models_4samps/teich_3p_scqc_pooled_annotated_rev.h5ad`.

## 6. scVI integration

`scvi/run_integration_newerimage_all_woremove_rvb1.sh` runs `scvi/integrate_pooled_data_newerimage_phase_all_woremove_rvb1.py` on `teich_3p_scqc_pooled_annotated_rev.h5ad` with `--batch sampleID`, as one GPU job with 50 GB (`cluster_config2.json`, queue `gpu`). The integration script is byte-identical to `../all/scvi/`, so the settings are those described in `../bm/README.md` step 3; only the batch key and memory differ. The job (LSF 221337, 1 Oct 2026) trained for the full 400 epochs and wrote `tic-3729/UMAP_teich_3p_29jan_revv/`: `scautoqc_integrated.h5ad`, `scvi_model.pkl`, `Xscvi_embed.pkl`, `elbo_training.png`.

**Earlier run (superseded).** The first integration (LSF 537673, 30 Jan 2026, output `UMAP_teich_3p_29jan/`) ran on the log-normalised object from step 4, so scVI's count likelihood was fitted to non-integer values. It was replaced by the run above; `11_multiome` now reads `UMAP_teich_3p_29jan_revv`.

## Outputs used downstream

| Object | Made by | Read by |
|---|---|---|
| `scautoqc-results-teich_3p/scautoqc_pooled_basic.h5ad` | nf-scautoqc (`launch/`) | `02_annotate_cellcycle` |
| `teich_5p.h5ad` | `01_subset_5p_reference` | `celltypist/` |
| `celltypist/jan26_models_4samps/4samp_{Fine,Broad}.pkl` | `celltypist/` | `02_annotate_cellcycle` |
| `…/scautoqc_integrated_last_raw_normlog_BMallv5_filtered_forcelltypist.h5ad` | `00_BMv5_filtered_forcelltypist` | `01_subset_5p_reference`, `10_invitro/1002_celltypist` |
| `celltypist/jan26_models_4samps/teich_3p_scqc_pooled_annotated.h5ad` | `02_annotate_cellcycle` | `03_restore_counts` |
| `celltypist/jan26_models_4samps/teich_3p_scqc_pooled_annotated_rev.h5ad` | `03_restore_counts` | `scvi/` |
| `UMAP_teich_3p_29jan_revv/scautoqc_integrated.h5ad` | `scvi/` | `11_multiome/111` |
