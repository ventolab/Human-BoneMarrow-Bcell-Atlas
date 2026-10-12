
Invivo <- read.csv("/lustre/scratch126/cellgen/team292/sk27/whole_merged/Invivo_invitro_pseudotime_WT_rescaling.csv", row.names = 1)
Invitro <- read.csv("/lustre/scratch126/cellgen/team292/sk27/whole_merged/Invitro_pseudotime_WT_rescaling.csv", row.names = 1)
#adult_invitro <- read.csv("/lustre/scratch126/cellgen/team292/sk27/whole_merged/adult_invitro_pseudotime_WT_rescaling.csv", row.names = 1)
#fetal_invitro <- read.csv("/lustre/scratch126/cellgen/team292/sk27/whole_merged/fetal_invitro_pseudotime_WT_rescaling.csv", row.names = 1)


slingshot_df <- rbind(Invivo[,c("time", "annotation")], Invitro[,c("time", "annotation")])

pal <- colorRampPalette(c("#ced4da", "#adb5bd", "#e8f4be", "#b5e48c", "#dddf00", "#bfd200", "#80b918", "#52b69a", "#2b9348", "#28666e", '#92b6b1'))(11)

slingshot_df$annotation <- factor(slingshot_df$annotation, levels = c("Def_HSC", "MPP", "LMPP", "CLP_ELP", 'Pre_ProB', "Early_ProB", "Late_ProB", "Large_PreB", "Small_PreB", "Immature_B")) 


g <- ggplot(slingshot_df, aes(x = time, fill = annotation)) +
  geom_density(alpha = 10, adjust = 0.5) +
  scale_fill_manual(values = pal) +
  facet_wrap(~ annotation, nrow = 11, scales = "free_y") +  # Use the variable directly
  labs(title = "Density Plot of Slingshot Pseudotime Invitro & Invivo & exvivo", x = "Pseudotime", y = "Density") +  # Added 'Density' to y-axis
  theme(
    strip.text = element_text(face = "bold"),  # Make facet labels bold
    strip.background = element_blank(),  # Remove the gray background behind facet labels
    panel.grid.major = element_blank(),  # Remove major grid lines
    panel.grid.minor = element_blank(),  # Remove minor grid lines
    panel.background = element_blank()   # Make background transparent
  )
print(g)
ggsave("~/Merged_whole/figures/slingshot_WT_Density_rescaled.pdf", plot = g, device = "pdf", width = 11, height = 8.5, units = "in", dpi = 300)
