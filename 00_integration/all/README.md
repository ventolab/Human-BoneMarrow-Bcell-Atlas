# Integration input: QC, merge and scVI (all)

**all = bone marrow + other organs (yolk sac, liver, AGM) + in vitro**

This folder describes how the combined single-cell object used for integration was built, and how it was integrated. Five groups of samples were run through the [nf-scautoqc](https://github.com/cellgeni/nf-scautoqc) pipeline, which produced one QC'd object per group. The five objects were then annotated with donor information and merged into a single AnnData object. Cells from unused in-vitro hashtag groups were removed, and the result was integrated with scVI (`UMAP_all_woremove2_26jan`), which is the starting point of `10_invitro`.

## Folder contents

- `launch/`: the Nextflow launch scripts used for each QC run. `RESUME-scautoqc-subset` and `RESUME-scautoqc-subset2` are byte-identical to the ones in `../bm/launch/`.
- `samples/`: the sample lists passed to each run as `--SAMPLEFILE`, with one sample ID per line. `samples.txt` is byte-identical to `../bm/samples/samples.txt`.
- `01_bm_cleanup.ipynb`: step 2.3, the bone marrow object before the merge.
- `02_invitro_meta_hashing.ipynb` and `HTO_percentile.py` (imported by the notebook): step 3.1, human/mouse and hashtag calls for the in-vitro samples.
- `03_merge_objects.ipynb`: step 3.2, the merge.
- `04_remove_hashtags.sh` and `protein_to_remove.csv`: step 4.
- `scvi/`: step 5, the scVI launcher, integration script and configuration.

The scripts and notebooks are included as they were run, so they contain paths from our compute environment. `01_bm_cleanup` ran in `tic-3729/scautoqc-results-BM2/`; the other notebooks ran in `tic-3729/`. To rerun the launch scripts, replace:

- the pipeline path with the GitHub release, `nextflow run cellgeni/nf-scautoqc -r v0.7.2-bcell-atlas`, and drop `-latest`
- `--SAMPLEFILE` with the path to the matching file in `samples/`
- `--cr_prefix` with the folder that holds your Cell Ranger outputs, one subfolder per sample ID
- `--limits_csv` with the QC cutoffs file that ships with the pipeline, `example_cutoffs_subset.csv`

The comment `# remove the metadata line below if there is no metadata` in the launch scripts is left over from a template; none of them has a metadata line.

## 1. QC with nf-scautoqc

All runs use nf-scautoqc release [`v0.7.2-bcell-atlas`](https://github.com/cellgeni/nf-scautoqc/releases/tag/v0.7.2-bcell-atlas) ("25-314-bcellatlas"): v0.7.2 plus one commit that adds the `subset_new2` entry point for in-vitro samples. Its subset entry points take Cell Ranger output for each sample and:

1. subset and QC each sample, using the cutoffs in `example_cutoffs_subset.csv`
2. flag doublets
3. pool all samples into one object, `scautoqc_pooled_basic.h5ad`

There are two variants of the subset step:

- `subset_new` runs `bin/subset.py`
- `subset_new2` runs `bin/subset2.py`, and is used for part of the in-vitro samples only. `bin/subset2.py` does not read Cell Ranger output. It reads the per-sample human objects `tic-3729/data_h5ad_invitro/<sample>.h5ad` (path hard-coded in the script), which are written by section 7 of `02_invitro_meta_hashing.ipynb`. That notebook section therefore has to run before `RESUME-scautoqc-subset6`.

| Sample group | Launch script | Entry point | Sample list | Samples |
|---|---|---|---|---|
| Bone marrow (`BM2`) | `RESUME-scautoqc-subset`, then `RESUME-scautoqc-subset2` | `subset` | `samples.txt` | 338 |
| Yolk sac, liver and AGM, set 1 (`YS-LV-AGM`) | `RESUME-scautoqc-subset3` | `subset_new` | `samples_dec25.txt` | 153 |
| Yolk sac, liver and AGM, set 2 (`YS-LV-AGM-2`) | `RESUME-scautoqc-subset4` | `subset_new` | `samples_dec25_2.txt` | 5 |
| In vitro, set 1 (`invitro`) | `RESUME-scautoqc-subset5` | `subset_new` | `samples_dec25_invitro.txt` | 100 |
| In vitro, set 2 (`invitro2`) | `RESUME-scautoqc-subset6` | `subset_new2` | `samples_jan26_invitro.txt` | 47 |

AGM stands for aorta-gonad-mesonephros. The name in brackets is each run's `--project_tag`, which sets the name of its output folder (`scautoqc-results-<project_tag>`).

Notes:

- **Bone marrow.** The bone marrow samples were processed in two steps. `RESUME-scautoqc-subset2` resumes the first run, starting from the pooled object it produced (`--pooled_obj`). Both runs set `--batch_key sampleID`.
- **In vitro.** The 47 samples in `samples_jan26_invitro.txt` are also part of `samples_dec25_invitro.txt`. They were rerun on their own with `subset_new2`, and their copies from the first in-vitro run were removed before the merge.
- **Pipeline version.** All five runs used nf-scautoqc [`v0.7.2-bcell-atlas`](https://github.com/cellgeni/nf-scautoqc/releases/tag/v0.7.2-bcell-atlas) (commit `14d42c2`), with the container `scautoqc-v0.7.2.sif`. The launch scripts ran a local checkout (`actions/nf-scautoqc/main.nf`), so they don't name a revision and `-latest` had no effect. To rerun, use `-r v0.7.2-bcell-atlas`, including `-entry subset_new2` for in-vitro set 2.

## 2. Extra processing of the bone marrow object

The bone marrow object was processed further before the merge:

1. **Donor assignment** (`../bm/01_donor_assignment.ipynb`).
   - Donor IDs were added from Supplementary Table 1.
   - For pooled samples, Souporcell genotype demultiplexing replaced those IDs with cell-level donor calls.
   - Cells with no donor call were removed, as were cells that Souporcell assigned to a mix of two donors.
2. **Metadata and cell cycle** (`../bm/02_metadata_cellcycle.ipynb`).
   - Sample- and donor-level metadata from Supplementary Table 1 were added: organ, stage, sex and protocol.
   - Gene names were aligned with the Cell Ranger feature list, and the cell-cycle/IG/TCR gene flags rebuilt.
   - Cell-cycle phase was scored with `sc.tl.score_genes_cell_cycle`, using lists of S-phase and G2M-phase genes.
3. **Cleanup** (`01_bm_cleanup.ipynb`).
   - The metadata columns from step 2 were dropped, so that they could be added again consistently for all groups at merge time.
   - Donor IDs were harmonised across studies, so that the same donor has the same ID in every sample.
   - `Donor_ID` and `sampleID` were stored as categorical columns.
   - Output: `scautoqc_ready4integrate_v3_noyoung.h5ad`.

## 3. Merge

### 3.1 In-vitro human/mouse and hashtag calls

`02_invitro_meta_hashing.ipynb` runs on the Cell Ranger output of the in-vitro samples (Vilarrasa-Blasi and Richardson). For each sample it calls human vs mouse (feeder) cells with HashSolo on the total human and mouse counts. For CITE-seq samples it also demultiplexes the cell hashtags with HashSolo, and sets cells below a per-sample threshold to `ambiguous`. Each threshold was picked from Gaussian-mixture percentiles (`HTO_percentile.py`). It writes:

- one call table for all cells, `data_h5ad_invitro/meta/In_vitro_52samples_mouse_hashing_results.csv` (48 samples, despite the name)
- per-sample human objects, `data_h5ad_invitro/<sample>.h5ad`, the input of in-vitro QC set 2 (step 1)
- per-sample mouse objects and the merged mouse object `data_h5ad_invitro_mm10/Merged_Mouse.h5ad`, used for the MS5 feeder analysis

### 3.2 The five objects

The five objects were combined in `03_merge_objects.ipynb`. Each object was prepared as follows.

| Object | Preparation |
|---|---|
| Bone marrow | Uses the processed object from step 2. The Ensembl gene IDs are used as `var_names`, to match the other objects. |
| YS-LV-AGM, set 1 | Removes 53 samples that were not kept for integration (SRA runs `SRR10919863`–`SRR10919870` and 45 `SRR13724xxx` runs). Adds donor IDs from Supplementary Table 1 for the non-bone-marrow samples. For the pooled yolk sac and liver CITE-seq samples, replaces those IDs with singlet Souporcell calls, using the cluster-to-donor matches from the original published objects. Removes cells with no donor. |
| YS-LV-AGM, set 2 | Adds donor IDs from Supplementary Table 1. For the three pooled samples (`GSM5087737`, `GSM5087741`, `GSM5087743`), replaces those IDs with singlet Souporcell calls, matched to fetal donor IDs by hand. Removes cells with no donor. |
| In vitro, set 1 | Removes the 47 samples listed in `samples/samples_jan26_invitro.txt`, which come from set 2 instead. |
| In vitro, set 2 | Used as is. |

The notebook then:

1. Concatenates the five objects with `sc.concat`, keeping only the genes present in all of them (an inner join).
2. Takes gene annotations from the YS-LV-AGM object, drops the per-run `n_counts` and `n_cells` columns, and sets gene symbols as `var_names`.
3. Scores cell-cycle phase on the combined object, using the same S and G2M gene lists as for the bone marrow.
4. Adds a `Batch` column to `obs`. It joins six Supplementary Table 1 columns with `-`: `Study`, `Experimental_models`, `Origin`, `Organ`, `Sequencing_type` and `Sequencing_platform`.
5. Saves the result as `scautoqc_all_invitro_v2.h5ad`, with 3,061,562 cells × 33,538 genes.

## 4. Before integration

Before integration, cells from in-vitro hashtag groups (identified by cell hashing) that were not used in the study were removed from the combined object. `04_remove_hashtags.sh` (LSF job 715276) removes the cells whose hashtag call, in `In_vitro_52samples_mouse_hashing_results.csv`, is one of the 13 groups in `protein_to_remove.csv`. The result, `scautoqc-results-invitro/scautoqc_all_invitro_v3_2.h5ad`, is the input to the scVI integration.

The same code is also section 9 of `02_invitro_meta_hashing.ipynb`, which wrote an earlier `scautoqc_all_invitro_v3.h5ad`. At that time two group names in `protein_to_remove.csv` had typos, so those two groups were not removed. `_v3` was integrated once (`UMAP_all_woremove2`, 22 Jan 2026) and superseded by the `_v3_2` run below.

## 5. scVI integration

`scvi/run_integration_newerimage_all_woremove_rvb1.sh` runs `scvi/integrate_pooled_data_newerimage_phase_all_woremove_rvb1.py` on `scautoqc_all_invitro_v3_2.h5ad` with `--batch Batch`, as one GPU job with 650 GB of memory (`cluster_config2.json`) inside the `scautoqc-v0.5.0` Singularity image (`env_config2.json`). The LSF log of the run (job 724155, 26 Jan 2026, `scvi_all_woremove2/cluster_log/`) confirms the input, the batch key and the output folder.

The integration script is the one described in `../bm/README.md` step 3, with two differences that do not change what it does: it accepts an extra `--obscsv` argument that is not used, and it has a commented-out block that would have removed cells annotated `remove`. So the preprocessing, model and training settings are the same as for the bone marrow (cell-cycle genes removed, 5,000 HVGs, `phase` categorical covariate, `log1p_n_counts`/`percent_mito` continuous covariates, 20 latent dimensions, 2 layers). Only the batch key (`Batch`) and memory differ. Training ran the full 400 epochs; early stopping did not trigger.

It writes `tic-3729/UMAP_all_woremove2_26jan/`: `scautoqc_integrated.h5ad`, `scvi_model.pkl`, `Xscvi_embed.pkl`, `elbo_training.png`.

A sister run on the same input, `tic-3729/scvi_all_woremove2/run_integration_newerimage_no1.sh`, removed cells annotated `remove` and wrote `UMAP_all_remove2_26jan`. It is not used by any notebook and is not included.

## Outputs used downstream

| Object | Made by | Read by |
|---|---|---|
| `scautoqc-results-BM2/scautoqc_ready4integrate_v3_noyoung.h5ad` | `01_bm_cleanup` | `03_merge_objects` |
| `data_h5ad_invitro/meta/In_vitro_52samples_mouse_hashing_results.csv` | `02_invitro_meta_hashing` | `04_remove_hashtags.sh`, `10_invitro/1001`, `1004`, `1007`, `10_invitro/MS5/1023` |
| `data_h5ad_invitro/<sample>.h5ad` | `02_invitro_meta_hashing` | nf-scautoqc `subset_new2` (`RESUME-scautoqc-subset6`) |
| `data_h5ad_invitro_mm10/Merged_Mouse.h5ad` | `02_invitro_meta_hashing` | `10_invitro/MS5/1021`, `1022` |
| `scautoqc-results-invitro/scautoqc_all_invitro_v2.h5ad` | `03_merge_objects` | `04_remove_hashtags.sh` |
| `scautoqc-results-invitro/scautoqc_all_invitro_v3_2.h5ad` | `04_remove_hashtags.sh` | `scvi/` |
| `UMAP_all_woremove2_26jan/scautoqc_integrated.h5ad` | `scvi/` | `10_invitro/1001`, `1004`, `1007`, `10_invitro/MS5/1023` |
