
pal <- c("#ced4da", "#adb5bd", '#d9ed92','#b5e48c', 
         "#dddf00","#bfd200","#80b918","#52b69a",
         "#2b9348", "#28666e")

pdf(file = "~/Merged_whole/figures/slingshot_WT_umap_default.pdf", width = 6, height = 6)

pdf(file = "~/Merged_whole/figures/slingshot_WT_umap.pdf", width = 6, height = 6)

par(mar=c(5.1, 5.1, 5.1, 5.1), xpd=TRUE)
#plot(dimred[,1:2], col = pal[clustering],  cex=1,pch = 16, frame.plot=FALSE, labels = FALSE, xlab = "", ylab = "", xaxt='n', yaxt = 'n')
plot(dimred[,1:2], col = pal[clustering],  cex=1,pch = 16, frame.plot=TRUE, labels = TRUE, xlab = "UMAP1", ylab = "UMAP2", cex.lab=2, cex.axis=2)
title(main = "Invitro & Invivo & exvivo", cex.main = 2)
lines(SlingshotDataSet(sce), lwd=2, col='black')

dev.off()

slingshot_df <- data.frame(colData(sce))
slingshot_df$Annotation_2nd <- factor(slingshot_df$Annotation_2nd, levels = c("Def_HSC", "MPP", "LMPP", "CLP_ELP", 'Pre_ProB', "Early_ProB", "Late_ProB", "Large_PreB", "Small_PreB", "Immature_B")) 
ggplot(slingshot_df, aes(x = slingPseudotime_1, y = Annotation_2nd,
                         colour = Annotation_2nd)) +
  geom_quasirandom(groupOnX = FALSE) + theme_classic()

#max(slingshot_df$slingPseudotime_1) # 34.25159
max(slingshot_df$slingPseudotime_1) # 26.72184

min(slingshot_df$slingPseudotime_1) # 0

slingshot_df$pseudotime = -1 * slingshot_df$slingPseudotime_1
slingshot_df$pseudotime_scale = (slingshot_df$pseudotime + 26.72184) / 26.72184

write.csv(slingshot_df, "/lustre/scratch126/cellgen/team292/sk27/whole_merged/merged_Invivo_invitro_B_lineage_slingshot_sce_cc_remove_cc_bin_B_only_slingshot_WT.csv")



pal <- colorRampPalette(c("#ced4da", "#adb5bd", "#e8f4be", "#b5e48c", "#dddf00", "#bfd200", "#80b918", "#52b69a", "#2b9348", "#28666e", '#92b6b1'))(11)

g <- ggplot(slingshot_df, aes(x = pseudotime_scale, fill = Annotation_2nd)) +
  geom_density(alpha = 10, adjust = 0.5) +
  scale_fill_manual(values = pal) +
  facet_wrap(~ Annotation_2nd, nrow = 11, scales = "free_y") +  # Use the variable directly
  labs(title = "Density Plot of Slingshot Pseudotime Invitro & Invivo & exvivo", x = "Pseudotime", y = "Density") +  # Added 'Density' to y-axis
  theme(
    strip.text = element_text(face = "bold"),  # Make facet labels bold
    strip.background = element_blank(),  # Remove the gray background behind facet labels
    panel.grid.major = element_blank(),  # Remove major grid lines
    panel.grid.minor = element_blank(),  # Remove minor grid lines
    panel.background = element_blank()   # Make background transparent
  )
print(g)

ggsave("~/Merged_whole/figures/slingshot_WT_Density_scaled_default.pdf", plot = g, device = "pdf", width = 11, height = 8.5, units = "in", dpi = 300)
ggsave("~/Merged_whole/figures/slingshot_WT_Density_scaled.pdf", plot = g, device = "pdf", width = 11, height = 8.5, units = "in", dpi = 300)

# ---------------------------------- #




pal <- c("#ced4da", "#adb5bd", '#d9ed92','#b5e48c', 
         "#dddf00","#bfd200","#80b918","#52b69a",
         "#2b9348", "#28666e")

pdf(file = "~/Merged_whole/figures/slingshot_umap.pdf", width = 6, height = 6)

par(mar=c(5.1, 4.1, 4.1, 8.1), xpd=TRUE)
plot(dimred[,1:2], col = pal[clustering],  cex=1,pch = 16, frame.plot=FALSE, labels = FALSE, xlab = "", ylab = "", xaxt='n', yaxt = 'n')
lines(SlingshotDataSet(sce), lwd=2, col='black')

dev.off()




#plot(dimred[,1:2], col = pal[clustering],  cex=.5,pch = 16, col = c("HSC", "MPP"))

pal <- c(RColorBrewer::brewer.pal(9, "Set1"), RColorBrewer::brewer.pal(8, "Set2"))
par(mar=c(5.1, 4.1, 4.1, 8.1), xpd=TRUE)
plot(dimred[,1:2], col = pal[clustering],  cex=1,pch = 16)
lines(SlingshotDataSet(sce), lwd=2, col='black')
lines(SlingshotDataSet(sce), lwd=2, col='black', type = 'lineage')
SlingshotDataSet(sce)


par(xpd=TRUE)
legend("topright",inset=c(-0.3,0),
       legend = levels(factor(clustering2)),
       pch = 19,
       col = c("green", "blue", "red", "orange","green", "blue", "red", "orange","green", "blue"))

SlingshotDataSet(sce)
sce_pseudotime <- data.frame(sce$slingPseudotime_1, sce$Annotation)

slingshot_df <- data.frame(colData(sce))
slingshot_df$Annotation <- factor(slingshot_df$Annotation, levels = c("HSC", "MPP", "LMPP", "ELP", 'Pre_ProB', "Early_ProB", "Late_ProB", "Large_PreB", "Small_PreB", "ImmatureB")) 

ggplot(slingshot_df, aes(x = slingPseudotime_1, y = Annotation,
                         colour = Annotation)) +
  geom_quasirandom(groupOnX = FALSE) + theme_classic()

max(slingshot_df$slingPseudotime_1) # 26.04848
min(slingshot_df$slingPseudotime_1) # 0

slingshot_df$pseudotime = -1 * slingshot_df$slingPseudotime_1
slingshot_df$pseudotime_scale = (slingshot_df$pseudotime + 26.04848) / 26.04848

write.csv(slingshot_df, "/lustre/scratch126/cellgen/team292/sk27/whole_merged/merged_Invivo_invitro_B_lineage_slingshot_sce_cc_remove_cc_bin_B_only_slingshot.csv")


ggplot(slingshot_df, aes(x = slingPseudotime_1, y = Annotation_Origin_Experimental_models,
                         colour = Annotation)) +
  geom_quasirandom(groupOnX = FALSE) + theme_classic()


slingshot_df <- data.frame(colData(sce))
slingshot_df$Annotation <- factor(slingshot_df$Annotation, levels = c("HSC", "MPP", "LMPP", "ELP", 'Pre_ProB', "Early_ProB", "Late_ProB", "Large_PreB", "Small_PreB", "ImmatureB")) 

max(slingshot_df$slingPseudotime_1) # 36.56115
min(slingshot_df$slingPseudotime_1) # 0

slingshot_df$pseudotime = -1 * slingshot_df$slingPseudotime_1
slingshot_df$pseudotime_scale = (slingshot_df$pseudotime + 36.56115) / 36.56115
write.csv(slingshot_df, "/lustre/scratch126/cellgen/team292/sk27/whole_merged/merged_Invivo_invitro_exvivo_B_lineage_slingshot_sce_cc_remove_cc_bin_B_only_slingshot.csv")




sce_pseudotime$sce.Annotation

# In vitro
par(mar=c(5.1, 4.1, 4.1, 8.1), xpd=TRUE)
plot(dimred[,1:2], col = pal[clustering],  cex=1,pch = 16)
lines(SlingshotDataSet(In_vitro), lwd=2, col='black')
SlingshotDataSet(In_vitro)
slingshot_df <- data.frame(colData(In_vitro))
slingshot_df$Annotation <- factor(slingshot_df$Annotation, levels = c("HSC", "MPP", "LMPP", "ELP", 'Pre_ProB', "Early_ProB", "Late_ProB", "Large_PreB", "Small_PreB", "ImmatureB")) 

ggplot(slingshot_df, aes(x = slingPseudotime_1, y = Annotation,
                         colour = Annotation)) +
  geom_quasirandom(groupOnX = FALSE) + theme_classic()

par(mar=c(5.1, 4.1, 4.1, 8.1), xpd=TRUE)
plot(dimred[,1:2], col = pal[clustering],  cex=1,pch = 16)
lines(SlingshotDataSet(fetal), lwd=2, col='black')
SlingshotDataSet(fetal)

slingshot_df <- data.frame(colData(fetal))
slingshot_df$Annotation <- factor(slingshot_df$Annotation, levels = c("HSC", "MPP", "LMPP", "ELP", 'Pre_ProB', "Early_ProB", "Late_ProB", "Large_PreB", "Small_PreB", "ImmatureB")) 

ggplot(slingshot_df, aes(x = slingPseudotime_1, y = Annotation,
                         colour = Annotation)) +
  geom_quasirandom(groupOnX = FALSE) + theme_classic()


par(mar=c(5.1, 4.1, 4.1, 8.1), xpd=TRUE)
plot(dimred[,1:2], col = pal[clustering],  cex=1,pch = 16)
lines(SlingshotDataSet(adult), lwd=2, col='black')
SlingshotDataSet(adult)

slingshot_df <- data.frame(colData(adult))
slingshot_df$Annotation <- factor(slingshot_df$Annotation, levels = c("HSC", "MPP", "LMPP", "ELP", 'Pre_ProB', "Early_ProB", "Late_ProB", "Large_PreB", "Small_PreB", "ImmatureB")) 

ggplot(slingshot_df, aes(x = slingPseudotime_1, y = Annotation,
                         colour = Annotation)) +
  geom_quasirandom(groupOnX = FALSE) + theme_classic()


x <- runif(300)
group <- ifelse(x < 0.4, "Group 1",
                ifelse(x > 0.8, "Group 2",
                       "Group 3"))


legend('topright',c('HSC','MPP'),legend = levels(sce$Annotation), col = 1:3, cex = 0.8, pch = 1)


sce$slingPseudotime_1

sce_pseudotime <- data.frame(sce$slingPseudotime_1, sce$Annotation)
ggplot(data=sce_pseudotime, aes(x=sce.slingPseudotime_1, y=1)) +
  geom_bar(stat="identity", fill = "sce.Annotation")

sce_pseudotime$

  
sce@
    
SlingshotDataSet(sce)


head(dimred[,1:3])
factor(dimred[,3])
sds <- as.SlingshotDataSet(sce)

summary(sce$slingPseudotime_1)



slingshot_df <- data.frame(colData(sce))
slingshot_df$Annotation <- factor(slingshot_df$Annotation, levels = c("HSC", "MPP", "LMPP", "ELP", 'Pre_ProB', "Early_ProB", "Late_ProB", "Large_PreB", "Small_PreB", "ImmatureB")) 

ggplot(slingshot_df, aes(x = slingPseudotime_1, y = Annotation,
                         colour = Annotation)) +
  geom_quasirandom(groupOnX = FALSE) + theme_classic()

ggplot(slingshot_df, aes(x = slingPseudotime_2, y = Annotation,
                         colour = Annotation)) +
  geom_quasirandom(groupOnX = FALSE) + theme_classic()


ggplot(slingshot_df, aes(x = slingPseudotime_1, y = Experimental_models,
                         colour = Experimental_models)) +
  geom_quasirandom(groupOnX = FALSE) + theme_classic()



ggplot(slingshot_df, aes(x = slingPseudotime_1, y = Annotation_Origin_Experimental_models,
                         colour = Annotation_Origin_Experimental_models)) +
  geom_quasirandom(groupOnX = FALSE) + theme_classic()


# In vitro only
slingshot_df <- data.frame(colData(In_vitro))
slingshot_df$Annotation <- factor(slingshot_df$Annotation, levels = c("HSC", "MPP", "LMPP", "ELP", 'Pre_ProB', "Early_ProB", "Late_ProB", "Large_PreB", "Small_PreB", "ImmatureB")) 

ggplot(slingshot_df, aes(x = slingPseudotime_1, y = Annotation,
                         colour = Annotation)) +
  geom_quasirandom(groupOnX = FALSE) + theme_classic()

# Fetal only
slingshot_df <- data.frame(colData(fetal))
slingshot_df$Annotation <- factor(slingshot_df$Annotation, levels = c("HSC", "MPP", "LMPP", "ELP", 'Pre_ProB', "Early_ProB", "Late_ProB", "Large_PreB", "Small_PreB", "ImmatureB")) 

ggplot(slingshot_df, aes(x = slingPseudotime_1, y = Annotation,
                         colour = Annotation)) +
  geom_quasirandom(groupOnX = FALSE) + theme_classic()


# Adult only
slingshot_df <- data.frame(colData(adult))
slingshot_df$Annotation <- factor(slingshot_df$Annotation, levels = c("HSC", "MPP", "LMPP", "ELP", 'Pre_ProB', "Early_ProB", "Late_ProB", "Large_PreB", "Small_PreB", "ImmatureB")) 

ggplot(slingshot_df, aes(x = slingPseudotime_1, y = Annotation,
                         colour = Annotation)) +
  geom_quasirandom(groupOnX = FALSE) + theme_classic()


Rectome <- read.csv("/home/jovyan/Merged_whole/Reactome.csv")



# scaled
# ref: https://stats.stackexchange.com/questions/70801/how-to-normalize-data-to-0-1-range

max(slingshot_df$slingPseudotime_1) # 25.64561
min(slingshot_df$slingPseudotime_1) # 0

slingshot_df$pseudotime = -1 * slingshot_df$slingPseudotime_1
max(slingshot_df$pseudotime) # 0
min(slingshot_df$pseudotime) # -25.64561

slingshot_df$pseudotime_scale = (slingshot_df$pseudotime + 25.64561) / 25.64561
ggplot(slingshot_df, aes(x = pseudotime_scale, y = Annotation,
                         colour = Annotation)) +
  geom_quasirandom(groupOnX = FALSE) + theme_classic()
