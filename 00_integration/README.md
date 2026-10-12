# 00_integration

QC, preparation and scVI integration of the single-cell objects that the rest of the repository starts from. All three branches use [nf-scautoqc](https://github.com/cellgeni/nf-scautoqc) release [`v0.7.2-bcell-atlas`](https://github.com/cellgeni/nf-scautoqc/releases/tag/v0.7.2-bcell-atlas) ("25-314-bcellatlas") for QC and the same scVI integration script. They were run in the CellGenIT ticket tic-3729.

| Folder | Samples | Main output | Used by |
|---|---|---|---|
| [`bm/`](bm/README.md) | 338 bone marrow samples | `results_scVI_oct25_cc/scautoqc_integrated_v2.h5ad` (1,730,970 cells) | `04_DEG`, `01_annotation`, `08_BM_figures`, `12_website_objects`, `13_tables_sourcedata` |
| [`all/`](all/README.md) | bone marrow + yolk sac, liver and AGM + in vitro (5 QC runs) | `UMAP_all_woremove2_26jan/scautoqc_integrated.h5ad` | `10_invitro` |
| [`multiome/`](multiome/README.md) | four 3′ multiome samples | `UMAP_teich_3p_29jan_revv/scautoqc_integrated.h5ad` | `11_multiome` |

How the branches connect:

```
bm/     nf-scautoqc (BM2) → 01_donor_assignment → 02_metadata_cellcycle → scvi/ → 03_clustering_v2
                                                          │
all/                                                      └→ 01_bm_cleanup ─┐
        nf-scautoqc (YS-LV-AGM, YS-LV-AGM-2, invitro) ──────────────────────┤
        02_invitro_meta_hashing → nf-scautoqc (invitro2) ───────────────────┴→ 03_merge_objects
                                                                               → 04_remove_hashtags.sh → scvi/
multiome/  00_BMv5_filtered_forcelltypist → 01_subset_5p_reference → celltypist/ ─┐
           nf-scautoqc (teich_3p) ────────────────────────────────────────────────┴→ 02_annotate_cellcycle
                                                                                     → 03_restore_counts → scvi/
```

`all/` branches off `bm/` after `02_metadata_cellcycle`: the bone marrow scVI run used the object before the donor IDs were harmonised in `all/01_bm_cleanup`. `multiome/00` starts from the annotated BM-all object ("BMv5") rather than from a file made here.

A second bone marrow object, "BMv5" (`/nfs/team292/rv6/LEAP_new/UMAP/UMAP_BM_all_v5/`), is read by `08`, `12`, `13` and `14`. It is a second scVI integration of the bone marrow cells after annotation, made by `bm/scvi_BMv5/` and log-normalised in `bm/04_BMv5_lognorm`; see `bm/README.md` section 5.

Each subfolder's README lists its steps, the scripts and notebooks as run, and an "Outputs used downstream" table. Paths are left as they were run, in `/lustre/scratch127/cellgen/cellgeni/tickets/tic-3729/`.
