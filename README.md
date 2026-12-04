# Human B-cell development in fetal and adult bone marrow: analysis code

Notebooks and scripts behind the figures of Vilarrasa-Blasi et al. This repository keeps the code **as it was
run** for the paper, tidied up: related notebooks are combined, unused code is removed, and every notebook starts
with a short description.

**Paper.** Vilarrasa-Blasi, R., Kim, S., Korzhenevich, J. et al. Multi-omics analysis of human bone marrow across fetal and adult stages informs strategies for in vitro B lymphopoiesis. *Nature Genetics* (2026). <https://doi.org/10.1038/s41588-026-02836-z>

## Layout and run order

Folders are numbered in run order and, inside each folder, notebooks are numbered in run order. A notebook
only reads files written by earlier notebooks, in its own folder or in the folders listed under **Needs**.

| Folder | What it does | Needs |
|---|---|---|
| `00_integration/` | QC (nf-scautoqc), donor assignment, merging and scVI integration of the three single-cell objects: `bm/` bone marrow, `all/` BM + yolk sac/liver/AGM + in vitro, `multiome/` the multiome 3′ samples. See its READMEs. | Cell Ranger outputs |
| `01_annotation/` | Annotation of the whole BM object; B-cell subset: log-norm, scVI, final annotation; scVI of the B-only object (`016`, the UMAP all B-cell figures use) | 00 `bm` |
| `02_celltypist_models/` | Combine annotations; train the CellTypist models used for leukemia, in vitro and multiome | 01 |
| `03_trajectory/` | `030a–e`: the all-B-cell branch for Valentina's trajectory analysis (extract B cells → raw counts → HVGs and log-norm → scVI → adult PAGA and diffusion pseudotime); `031–034`: slingshot and tradeSeq on fetal and adult B cells | 01, 00 `bm` |
| `04_DEG/` | Fetal vs adult DEGs (limma, metacells) for the B lineage | 03 (`031`) |
| `05_leukemia/` | Leukemia samples: annotation, merge with BM, scVI, figures | 01, 02 |
| `06_SCENIC/` | SCENIC+ post-processing, regulon tables, ATAC UMAPs, snp2cell | 04, 05 (`055`) |
| `07_BCR/` | Dandelion BCR processing, repertoire figures, immunarch diversity/overlap | 01 |
| `08_BM_figures/` | Figures from the whole-BM object (one notebook) | 01 |
| `09_Bcell_figures/` | Figures from the B-cell object (one notebook) | 01 |
| `10_invitro/` | In vitro differentiation: object, CellTypist, integration, per-culture subsets and scVI, figures; `MS5/` the MS5 stroma branch | 00 `all`, 02 |
| `11_multiome/` | Re-annotation of the multiome gene expression | 00 `multiome`, 02 |
| `12_website_objects/` | Objects for the online data portal | 01, 10 |
| `13_tables_sourcedata/` | Cell-count tables (Source Data) | 01 |
| `14_cellphonedb/` | Stroma object and stroma DEG; CellPhoneDB input object; two CellPhoneDB v5 analyses (B-cell receptors, stromal ligands), each preparing its input files and running CellPhoneDB | 01, 00 `bm`, 04 (`041`) |

Every folder needs only lower-numbered folders, so running them in numeric order works; the **Needs** column shows
which ones matter (08–14 are independent of each other apart from 12 needing 10). `10_invitro/MS5/` is the MS5
stroma branch.

## Environments

Each notebook names its kernel in the first cell. Environment files are in [`envs/`](envs/); kernels marked — have none.

| Kernel | Notebooks | Environment file |
|---|---|---|
| `scanpy` | most Python notebooks (43) | `envs/scanpy.yml` |
| `scvi` (GPU) | scVI steps: `013`, `016`, `030d`, `054`, `1005`, `1008`; `00_integration/all/01`, `all/02`, `all/03`, `bm/03`, `multiome/01` | `envs/scvi.yml` |
| `dandelion` | `072`–`075`, `077`, `1014` | `envs/dandelion.yml` |
| `scenicplus_analysis` | `061a/b`, `063a/b`, `064` | `envs/scenicplus_analysis.yml` (lists pycisTopic and pycisTarget, development builds, but not scenicplus itself) |
| `celltypist` | `00_integration/multiome/02` | `envs/celltypist.yml` |
| `snp2cell` | `066` | `envs/snp2cell.yml` |
| `ir` (R 4.0.4) | `032`–`034`, `041` | `envs/R_4.0.4_sessionInfo.txt` (`sessionInfo()` from `041`) |
| `ir` (R 4.4.1) | `14_cellphonedb/141` | `envs/R_4.4.1_sessionInfo.txt` (`sessionInfo()` from `141`) |
| `cellphonedb` (CellPhoneDB v5) | `143`–`144` | — (Python 3.8; CellphoneDB installed with `pip install "git+https://github.com/ventolab/CellphoneDB.git@abef322304fdf15840642e12fb1d5646620fb9db"`) |
| `cellphonedb_plotting` | `1011` | — |
| `atac` | `030e` | — |
| `python3` | `00_integration/bm/01`, `bm/02`, `multiome/03` | — |

Create an environment with `conda env create -f envs/<file>.yml`; the `name:` in each file is the kernel name used in the
notebooks. The files are conda exports with exact versions and builds (Linux x86-64); pip-installed packages are listed
under `pip:`. `00_integration/all/01` ran in an earlier variant of the `scvi` environment; the differences are minor.

Also in `envs/`, for steps upstream of `06_SCENIC` that are not part of this repository: `glue.yml` and `archr.yml` are the
GLUE and ArchR environments of the ATAC preprocessing, and `scenicplus_pipeline.yml` is the environment of the SCENIC+
snakemake pipeline (the commented snakemake preamble in the first code cell of `061a/b` and `063a/b` comes from it). It is a
different environment from `scenicplus_analysis` (same Python 3.8.13, but most package versions differ, e.g. scanpy 1.9.8
vs 1.8.2).

Containers: `07_BCR/071_run_dandelion.sh` runs `dandelion-preprocess` from the `sc-dandelion_0.3.7` Singularity image;
the scVI integration scripts in `00_integration/` use nf-scautoqc's `scautoqc-v0.5.0` image; QC uses nf-scautoqc
release [`v0.7.2-bcell-atlas`](https://github.com/cellgeni/nf-scautoqc/releases/tag/v0.7.2-bcell-atlas)
("25-314-bcellatlas"), see `00_integration/`. `07_BCR/076_immunarch.R` is a plain R script (immunarch); its header
gives the R library setup.
