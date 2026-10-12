# 076 · immunarch: Morisita overlap and inverse Simpson diversity of BCR repertoires
#
# Source: MANUSCRIPT_Bcells_github/BCR/R_code.txt lines 64-113 (run by hand in an R console). Text verbatim apart
# from removing the "> " console prompts; the shell/R-console lines ("R_ENVIRON_USER=/dev/null R", q()) are kept
# as they were, so run this block by block in an interactive R session rather than with Rscript.
#
# Run notes (R_code.txt lines 1-5): start R with `R_ENVIRON_USER=/dev/null R` (the jhub `module load cellgen/R/4.1`
# is not needed) and set .libPaths() to Seung's R libraries under /lustre/scratch127/cellgen/cellgeni/bc8/Seung_R/
# (immunarch is installed there). The .libPaths() call is repeated before blocks 1 and 2 but not before block 3
# (downsample_imprenaiveb), which comes after a q(); start that block the same way.
#
# Inputs (from 075_downsample_donors), under /nfs/team292/rv6/LEAP_new/BCR_repeatb1/:
#   donorid_withoutcelltypes/<donor>.tsv                                   (22 donors, 1,500 contigs each)
#   donorid_celltype/downsample_preb/<donor>_Small_Large_PreB_downsample.tsv     (18 donors, 500 each)
#   donorid_celltype/downsample_imprenaiveb/<donor>_immature_prenaiveB_downsample.tsv (19 donors, 500 each)
# Outputs:
#   /home/jovyan/BCELL_PROJECT/UMAPs/BCR/BCR_repeatB1/BM_all_mosisita_index_down_1500_repeatb1_withoutcelltypes.csv
#       Morisita matrix, read by 077 section 1 (Extended Data Fig. 5g)
#   …/donorid_celltype/downsample_preb/overlap.csv, diversity.csv
#   …/donorid_celltype/downsample_imprenaiveb/overlap.csv, diversity.csv
#       Morisita overlap and inverse Simpson diversity, read by 077 section 2 (Fig. 1l, Extended Data Fig. 5h)
# Note: overlap.csv/diversity.csv are written into the same downsample_* folders that repLoad() reads, so on a re-run
# they are in the folder being loaded (the preb block was re-run once, see the comment on its write.csv line).

## CODE TO RUN MORISITA:
R_ENVIRON_USER=/dev/null R
.libPaths(c("/lustre/scratch127/cellgen/cellgeni/bc8/Seung_R/x86_64-pc-linux-gnu-library/4.0", "/lustre/scratch127/cellgen/cellgeni/bc8/Seung_R/library", "/lustre/scratch127/cellgen/cellgeni/bc8/Seung_R/site-library"))

library(immunarch)
file_path <- paste0("/nfs/team292/rv6/LEAP_new/BCR_repeatb1/donorid_withoutcelltypes/")
immdata_10x <- repLoad(file_path)
length(immdata_10x$data) ##22
imm_ov2 <- repOverlap(immdata_10x$data, .method = "morisita", .verbose = F)
write.csv(imm_ov2, file = "/home/jovyan/BCELL_PROJECT/UMAPs/BCR/BCR_repeatB1/BM_all_mosisita_index_down_1500_repeatb1_withoutcelltypes.csv")
q()



## CODE TO RUN MORISITA and INVERSE - downsample per donor_ID and celltype:
R_ENVIRON_USER=/dev/null R
.libPaths(c("/lustre/scratch127/cellgen/cellgeni/bc8/Seung_R/x86_64-pc-linux-gnu-library/4.0", "/lustre/scratch127/cellgen/cellgeni/bc8/Seung_R/library", "/lustre/scratch127/cellgen/cellgeni/bc8/Seung_R/site-library"))
 
library(immunarch)
#library(stringr)
#library(circlize)
file_path <- paste0("/nfs/team292/rv6/LEAP_new/BCR_repeatb1/donorid_celltype/downsample_preb/")
immdata_10x <- repLoad(file_path)
length(immdata_10x$data)  ##18
#immdata_10x
imm_ov2 <- repOverlap(immdata_10x$data, .method = "morisita", .verbose = F)
#write.csv(imm_ov2, file = "~/BM_Fetal_Adult/figures/BM_all_mosisita_index.csv")
imm_ov2.df <- imm_ov2 %>% as.data.frame()
write.csv(imm_ov2.df, "/nfs/team292/rv6/LEAP_new/BCR_repeatb1/donorid_celltype/downsample_preb/overlap.csv") ##run initially on the 28/12/25 but rerun on the 7/12/25 (19:22) as I messed up. 

div_div <- repDiversity(immdata_10x$data, "inv.simp")
div_div.df <- div_div %>% as.data.frame()
write.csv(div_div.df, "/nfs/team292/rv6/LEAP_new/BCR_repeatb1/donorid_celltype/downsample_preb/diversity.csv")
q()


library(immunarch)
file_path <- paste0("/nfs/team292/rv6/LEAP_new/BCR_repeatb1/donorid_celltype/downsample_imprenaiveb/")
immdata_10x <- repLoad(file_path)
length(immdata_10x$data) ##19
#immdata_10x
imm_ov2 <- repOverlap(immdata_10x$data, .method = "morisita", .verbose = F)
#write.csv(imm_ov2, file = "~/BM_Fetal_Adult/figures/BM_all_mosisita_index.csv")
imm_ov2.df <- imm_ov2 %>% as.data.frame()
write.csv(imm_ov2.df, "/nfs/team292/rv6/LEAP_new/BCR_repeatb1/donorid_celltype/downsample_imprenaiveb/overlap.csv")

div_div <- repDiversity(immdata_10x$data, "inv.simp")
div_div.df <- div_div %>% as.data.frame()
write.csv(div_div.df, "/nfs/team292/rv6/LEAP_new/BCR_repeatb1/donorid_celltype/downsample_imprenaiveb/diversity.csv")
q()
