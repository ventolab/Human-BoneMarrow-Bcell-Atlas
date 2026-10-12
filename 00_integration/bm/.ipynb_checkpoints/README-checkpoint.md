# Bone marrow integration (bm)

**bm = bone marrow only**

This folder describes how the integrated bone marrow object `scautoqc_integrated.h5ad` was built, and how it was then clustered and saved as `scautoqc_integrated_v2.h5ad`. The bone marrow samples were QC'd with the [nf-scautoqc](https://github.com/cellgeni/nf-scautoqc) pipeline, annotated with donor and cell-cycle information, and then integrated across donors with scVI. The scVI model uses cell-cycle phase as a covariate.

## Folder contents

- `launch/`: the Nextflow launch scripts for the QC run.
- `samples/samples.txt`: the 338 bone marrow sample IDs passed to the QC run as `--SAMPLEFILE`.
- `gene_lists/`: the S-phase (43 genes) and G2M-phase (54 genes) lists used for cell-cycle scoring.
- `01_donor_assignment.ipynb`: step 2.1, donor IDs.
- `02_metadata_cellcycle.ipynb`: step 2.2, gene names, metadata and cell cycle.
- `scvi/`: the scVI integration script, its launcher and its configuration.
  - `run_integration_newerimage_phase.sh`: the launcher.
  - `integrate_pooled_data_newerimage_phase.py`: the integration script.
- `scvi_BMv5/`: the second scVI integration, which made the BMv5 object (section 5): launcher `run_integration_newerimage_phase2.sh`, script and configuration.
- `04_BMv5_lognorm.ipynb`: section 5, raw counts in `.raw` and log-normalisation of the BMv5 object.
  - `cluster_config2.json`: the LSF job settings.
  - `env_config2.json`: the container settings.
- `03_clustering_v2.ipynb`: step 4, clustering and `Study`.

The scripts and notebooks are included as they were run, so they contain paths from our compute environment. The notebooks in steps 2 and 4 ran in `tic-3729/scautoqc-results-BM2/` and `tic-3729/scvi/`, so their relative paths resolve there. To rerun them:

- **QC launch scripts:** replace the pipeline path with `cellgeni/nf-scautoqc -r v0.7.2-bcell-atlas` and drop `-latest`. Point `--SAMPLEFILE` at `samples/samples.txt`, `--cr_prefix` at your Cell Ranger outputs (one subfolder per sample ID), and `--limits_csv` at the pipeline's `example_cutoffs_subset.csv`. The comment `# remove the metadata line below if there is no metadata` is left over from a template; these scripts have no metadata line.
- **`scvi/run_integration_newerimage_phase.sh`:** set `INPUT` to the object from step 2 and `OUTPUT_DIR` to where the results should go.
- **`scvi/env_config2.json`:** set the Singularity image. The run used nf-scautoqc's `scautoqc-v0.5.0` image.
- **`scvi/cluster_config2.json`:** adjust the LSF queue and resources, or set `USE_CLUSTER=false` in the launcher to run locally.

## 1. QC with nf-scautoqc

The QC uses the `subset` entry point of nf-scautoqc release [`v0.7.2-bcell-atlas`](https://github.com/cellgeni/nf-scautoqc/releases/tag/v0.7.2-bcell-atlas) ("25-314-bcellatlas"), the version used for this study. It takes Cell Ranger output for each sample and:

1. subsets and QCs each sample, using the cutoffs in `example_cutoffs_subset.csv`
2. flags doublets
3. pools all samples into `scautoqc_pooled_basic.h5ad`

The run was done in two steps:

1. `RESUME-scautoqc-subset` runs the pipeline on the 338 samples.
2. `RESUME-scautoqc-subset2` resumes it, starting from the pooled object the first step produced (`--pooled_obj`).

Both runs use `--project_tag BM2` and `--batch_key sampleID`.

**Pipeline version.** nf-scautoqc [`v0.7.2-bcell-atlas`](https://github.com/cellgeni/nf-scautoqc/releases/tag/v0.7.2-bcell-atlas) (commit `14d42c2`), with the container `scautoqc-v0.7.2.sif`. The launch scripts ran a local checkout of the pipeline (`actions/nf-scautoqc/main.nf`), so they don't name a revision and their `-latest` flag had no effect. To rerun, use `-r v0.7.2-bcell-atlas` as above.

## 2. Donor and cell-cycle annotation

The pooled object was prepared for integration in two notebooks.

1. **Donor assignment** (`01_donor_assignment.ipynb`).
   - Donor IDs were added from Supplementary Table 1 (v6).
   - For pooled samples, Souporcell genotype demultiplexing replaced those IDs with cell-level donor calls (tic-3888 for GSM5087731/33/35; tic-3941 for eight LEAP samples and four GSE245108 samples).
   - Cells with no donor call were removed, as were cells that Souporcell assigned to a mix of two donors: 1,865,517 → 1,837,214 cells.
   - Output: `scautoqc_ready4integrate.h5ad`.
2. **Metadata and cell cycle** (`02_metadata_cellcycle.ipynb`).
   - Gene names were aligned with the Cell Ranger feature list. The Ensembl IDs, used as `var_names` in the pooled object, were replaced by the gene symbols from one sample's feature list, after checking the IDs are in the same order.
   - The `cc`, `ig` and `tcr` gene flags were rebuilt on the gene symbols, with the same code and gene lists as nf-scautoqc's `bin/finalize_qc_basic.py` (`genes_list/JP_cycle_genes.list`, `ig_genes.list` without the constant-region `IGH[ADEMG]` genes, `tcr_genes.list`). The pipeline had matched these symbol lists against the Ensembl IDs, so its flags were all `False`. scVI removes the 543 `cc` genes in step 3.
   - Sample- and donor-level metadata from Supplementary Table 1 were added: organ, stage, sex and protocol (sample level also: experimental model, origin, sequencing type and platform, experiment day). Three donors with two table rows (Hrv285–287) were resolved by hand.
   - Cell-cycle phase (`phase`, `S_score`, `G2M_score`) was scored with `sc.tl.score_genes_cell_cycle`, using the lists in `gene_lists/`.

The result is `scautoqc_ready4integrate_v2.h5ad`, the input to scVI. It is also the input to `../all/01_bm_cleanup.ipynb`.

## 3. scVI integration

`scvi/run_integration_newerimage_phase.sh` runs `scvi/integrate_pooled_data_newerimage_phase.py` with `--batch Donor_ID`. With `--cluster`, it submits the script as one GPU job, 350 GB of memory, inside the Singularity image. The script:

1. **Preprocesses the data.**
   - Removes cells flagged as doublets (`stringent_doublet`), and keeps the full gene set in `.raw`.
   - Removes cell-cycle genes (`var['cc']`, from step 2).
   - Selects the 5,000 most highly variable genes (`flavor="seurat_v3"`).
2. **Sets up scVI** with:
   - batch key `Donor_ID`
   - categorical covariate `phase`, the cell-cycle phase from step 2
   - continuous covariates `log1p_n_counts` and `percent_mito`
3. **Trains the model.**
   - Architecture: 20 latent dimensions, 2 layers, layer norm on both encoder and decoder, no batch norm, covariates encoded, dropout 0.2.
   - Training: up to 400 epochs, with early stopping after 45 epochs without improvement, batch size 256, 90% of cells for training and `limit_train_batches=100`.
4. **Computes embeddings.**
   - Stores the latent space as `obsm['X_scvi']`.
   - Computes an MDE embedding (`obsm['X_mde']`).
   - Builds a neighbourhood graph on `X_scvi` and computes a UMAP (`min_dist=0.3`).
5. **Writes outputs to `OUTPUT_DIR`** (`tic-3729/results_scVI_oct25_cc/`).
   - `scautoqc_integrated.h5ad`: all genes (taken from `.raw`), with the scVI, MDE and UMAP embeddings and the neighbour graph (1,730,970 cells).
   - `scvi_model.pkl`: the trained model.
   - `Xscvi_embed.pkl`: the latent embedding.
   - `elbo_training.png`: the training curve.

This run used `scautoqc_ready4integrate_v2.h5ad`, before the donor IDs were harmonised across studies in `../all/01_bm_cleanup.ipynb`, so its `Donor_ID` batch still splits some donors into several labels (for example `WF32_TNC_rep1`, `WF32_TNC_rep2` and `WF32_CD34+`).

## 4. Clustering and Study

`03_clustering_v2.ipynb` loads `scautoqc_integrated.h5ad` on the GPU (`rapids_singlecell`) and adds:

- Leiden clusters at resolutions 0.5, 1, 2, 3 and 4 (`res_05`, `res_1` … `res_4`)
- `Study`, from Supplementary Table 1 (v6)

It saves `results_scVI_oct25_cc/scautoqc_integrated_v2.h5ad`.

## 5. The BMv5 object

Most figure and table notebooks read a second bone marrow object, "BMv5" (`UMAP_BM_all_v5/`, 1,678,133 cells). It is a second scVI integration of the bone marrow cells, after the annotation:

- **Input:** `scautoqc_ready4integrate_v3_noyoung.h5ad`, the bone marrow object prepared by `../all/01_bm_cleanup` (harmonised donor IDs).
- **Cells:** the script's extra `--obscsv` option adds the final annotation (`Final_annotation_rev_combined_v2_finalrev`, `Broad_Final_annotation_rev_add_finalrev`) from `01_annotation/011` (`scautoqc_integrated_newres_normlog_annotationv1_finalrev.csv`) and removes the cells labelled `remove`.
- **Integration:** otherwise as in section 3 (same script, `--batch Donor_ID`, same `scautoqc-v0.5.0` image; one GPU job with 270 GB).
- **Output:** `UMAP_BM_all_v5/scautoqc_integrated.h5ad`.
- **Log-normalisation:** `04_BMv5_lognorm.ipynb` keeps the raw counts in `.raw`, normalises to 10,000 counts per cell, log-transforms and writes `UMAP_BM_all_v5/scautoqc_integrated_last_raw_normlog.h5ad`, the object the notebooks read.

The launcher, script and configuration are in `scvi_BMv5/`. BMv5 is built after `01_annotation/011`, whose labels it uses.

## Outputs used downstream

| Object | Made by | Read by |
|---|---|---|
| `scautoqc-results-BM2/scautoqc_ready4integrate_v2.h5ad` | `02_metadata_cellcycle` | `scvi/`, `../all/01_bm_cleanup` |
| `results_scVI_oct25_cc/scautoqc_integrated.h5ad` | `scvi/` | `03_clustering_v2`, `02_celltypist_models/022` |
| `results_scVI_oct25_cc/scautoqc_integrated_v2.h5ad` | `03_clustering_v2` | `14_cellphonedb/140`, `01_annotation/011`, `08_BM_figures/081`, `12_website_objects/121`, `13_tables_sourcedata/131` |
| `UMAP_BM_all_v5/scautoqc_integrated.h5ad` | `scvi_BMv5/` | `04_BMv5_lognorm` |
| `UMAP_BM_all_v5/scautoqc_integrated_last_raw_normlog.h5ad` (BMv5) | `04_BMv5_lognorm` | `08_BM_figures/081`, `12_website_objects/121`, `13_tables_sourcedata/131`, `14_cellphonedb` (dataset for CellPhoneDB) |
