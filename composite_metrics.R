library(ggplot2)
library(dplyr)
library(tidyr)
library(reshape2)
library(ggpubr)
library(RColorBrewer)
library(readr)
library(stringr)
library(scales)
library(forcats)
library(GGally)
library(scales)
library(tidyverse)
library(plotly)
library(patchwork)
library(ggh4x)
########################################################################################################################
results_df <- list.files(
  pattern = "_results\\.csv$"
) %>%
  tibble(file = .) %>%
  mutate(
    Taxa  = str_extract(file, "^[^_]+"),
    data  = map(file, ~ read.csv(.x, header = TRUE)[, -1])
  ) %>%
  unnest(data)

################################################################################################
score_models <- function(
    metrics_df,
    discrim_weights = c(tss = 0.4, f1_score = 0.3, auc = 0.3),
    calib_weights   = c(boyce = 0.4, ebi = 0.3, brier = 0.3),
    calib_weights_dt = c(ebi = 0.5, brier = 0.5),
    spatial_weights = c(moran_i = 0.5, log_loss = 0.5)
) {
  
  library(dplyr)
  
  # -----------------------------
  # Normalize weights
  # -----------------------------
  discrim_weights   <- discrim_weights / sum(discrim_weights, na.rm = TRUE)
  calib_weights     <- calib_weights / sum(calib_weights, na.rm = TRUE)
  calib_weights_dt  <- calib_weights_dt / sum(calib_weights_dt, na.rm = TRUE)
  spatial_weights   <- spatial_weights / sum(spatial_weights, na.rm = TRUE)
  
  # -----------------------------
  # Helper: NA-safe weighted mean
  # -----------------------------
  safe_weighted_mean <- function(vals, wts) {
    if (all(is.na(vals))) return(NA_real_)
    sum(vals * wts, na.rm = TRUE) / sum(wts[!is.na(vals)])
  }
  
  # -----------------------------
  # Orient + normalize metrics
  # -----------------------------
  scored_replicates <- metrics_df %>%
    mutate(
      # Calibration orientation
      brier_adj = 1 - brier,
      ebi_adj   = 1 - ebi,
      boyce_adj = boyce,
      
      # Spatial orientation
      moran_i_adj = 1 - abs(moran_i),
      logloss_adj = 1 - log_loss
    ) %>%
    group_by(Taxa, spatial_scale) %>%
    mutate(
      # Calibration normalization
      brier_norm = ifelse(is.na(brier_adj), NA,
                          (brier_adj - min(brier_adj, na.rm=TRUE)) /
                            (max(brier_adj, na.rm=TRUE) - min(brier_adj, na.rm=TRUE) + 1e-12)),
      ebi_norm = ifelse(is.na(ebi_adj), NA,
                        (ebi_adj - min(ebi_adj, na.rm=TRUE)) /
                          (max(ebi_adj, na.rm=TRUE) - min(ebi_adj, na.rm=TRUE) + 1e-12)),
      boyce_norm = ifelse(is.na(boyce_adj), NA,
                          (boyce_adj - min(boyce_adj, na.rm=TRUE)) /
                            (max(boyce_adj, na.rm=TRUE) - min(boyce_adj, na.rm=TRUE) + 1e-12)),
      # Spatial normalization
      moran_i_norm = ifelse(is.na(moran_i_adj), NA,
                            (moran_i_adj - min(moran_i_adj, na.rm=TRUE)) /
                              (max(moran_i_adj, na.rm=TRUE) - min(moran_i_adj, na.rm=TRUE) + 1e-12)),
      logloss_norm = ifelse(is.na(logloss_adj), NA,
                            (logloss_adj - min(logloss_adj, na.rm=TRUE)) /
                              (max(logloss_adj, na.rm=TRUE) - min(logloss_adj, na.rm=TRUE) + 1e-12))
    ) %>%
    ungroup()
  
  # -----------------------------
  # Compute composite scores
  # -----------------------------
  scored_replicates <- scored_replicates %>%
    rowwise() %>%
    mutate(
      # Discrimination (NA-safe)
      discrim_score = safe_weighted_mean(
        vals = c(tss, f1_score, auc),
        wts  = c(discrim_weights["tss"],
                 discrim_weights["f1_score"],
                 discrim_weights["auc"])
      ),
      # Calibration (model-aware, NA-safe)
      calib_score = case_when(
        model == "MaxEnt" ~ boyce_norm,
        model == "DT" ~ safe_weighted_mean(
          vals = c(ebi_norm, brier_norm),
          wts  = c(calib_weights_dt["ebi"],
                   calib_weights_dt["brier"])
        ),
        TRUE ~ safe_weighted_mean(
          vals = c(boyce_norm, ebi_norm, brier_norm),
          wts  = c(calib_weights["boyce"],
                   calib_weights["ebi"],
                   calib_weights["brier"])
        )
      ),
      # Spatial (NA-safe)
      spatial_score = safe_weighted_mean(
        vals = c(moran_i_norm, logloss_norm),
        wts  = c(spatial_weights["moran_i"],
                 spatial_weights["log_loss"])
      )
    ) %>%
    ungroup()
  
  # -----------------------------
  # Summarize per model with SE & 95% CI
  # -----------------------------
  composite_df <- scored_replicates %>%
    group_by(Taxa, model, spatial_scale, .drop = FALSE) %>%
    summarise(
      n = n(),
      mean_discrim = ifelse(all(is.na(discrim_score)), NA, mean(discrim_score, na.rm = TRUE)),
      se_discrim   = ifelse(all(is.na(discrim_score)), NA, sd(discrim_score, na.rm = TRUE)/sqrt(n)),
      ci95_low_discrim  = mean_discrim - 1.96 * se_discrim,
      ci95_high_discrim = mean_discrim + 1.96 * se_discrim,
      
      mean_calib   = ifelse(all(is.na(calib_score)), NA, mean(calib_score, na.rm = TRUE)),
      se_calib     = ifelse(all(is.na(calib_score)), NA, sd(calib_score, na.rm = TRUE)/sqrt(n)),
      ci95_low_calib  = mean_calib - 1.96 * se_calib,
      ci95_high_calib = mean_calib + 1.96 * se_calib,
      
      mean_spatial = ifelse(all(is.na(spatial_score)), NA, mean(spatial_score, na.rm = TRUE)),
      se_spatial   = ifelse(all(is.na(spatial_score)), NA, sd(spatial_score, na.rm = TRUE)/sqrt(n)),
      ci95_low_spatial  = mean_spatial - 1.96 * se_spatial,
      ci95_high_spatial = mean_spatial + 1.96 * se_spatial,
      
      .groups = "drop"
    )
  
  return(list(
    scored_replicates = scored_replicates,
    composite_df      = composite_df
  ))
}

#############################################################################################
results_weighted <- score_models(results_df)  
#############################################################################################

###########################################################################
plot_calib_spatial_taxa <- function(composite_df) {
  
  library(dplyr)
  library(ggplot2)
  library(ggrepel)
  library(patchwork)
  
  plot_df <- composite_df %>%
    filter(!is.na(mean_calib),
           !is.na(mean_spatial)) %>%
    mutate(
      Taxa = toupper(Taxa),
      spatial_scale = factor(
        tools::toTitleCase(as.character(spatial_scale)),
        levels = c("Local", "State", "Regional")
      )
    )
  
  taxa_list <- split(plot_df, plot_df$Taxa)
  taxa_plots <- list()
  
  for (taxon_name in names(taxa_list)) {
    
    df_taxon <- taxa_list[[taxon_name]] %>%
      group_by(spatial_scale) %>%
      arrange(desc(mean_discrim), .by_group = TRUE) %>%
      slice(1:4) %>%  # top 4 discriminating models only
      mutate(rank = row_number(),
             top_color = ifelse(rank == 1, "red", "black")) %>%
      ungroup()
    
    scale_list <- split(df_taxon, df_taxon$spatial_scale)
    scale_plots <- list()
    
    for (scale_name in names(scale_list)) {
      
      df_panel <- scale_list[[scale_name]]
      
      # Rounded limits using top 4 data
      xmin <- floor(min(df_panel$ci95_low_spatial, na.rm=TRUE) * 20) / 20
      xmax <- ceiling(max(df_panel$ci95_high_spatial, na.rm=TRUE) * 20) / 20
      ymin <- floor(min(df_panel$ci95_low_calib, na.rm=TRUE) * 20) / 20
      ymax <- ceiling(max(df_panel$ci95_high_calib, na.rm=TRUE) * 20) / 20
      x_range <- xmax - xmin
      y_range <- ymax - ymin
      x_title <- "Spatial"
      y_title <- if (scale_name == "Local") "Calibration" else NULL
      
      p_panel <- ggplot(df_panel, aes(x = mean_spatial, y = mean_calib)) +
        
        # Error bars for top models
        geom_errorbar(
          aes(ymin = ci95_low_calib, ymax = ci95_high_calib, color = top_color),
          width = 0.01
        ) +
        geom_errorbarh(
          aes(xmin = ci95_low_spatial, xmax = ci95_high_spatial, color = top_color),
          height = 0.01
        ) +
        
        # Top models points
        geom_point(aes(fill = top_color),
                   shape = 21,
                   size = 2,
                   color = "black") +
        
        # Labels
        geom_text_repel(
          aes(label = model),
          size = 3,
          direction = "both",
          force = 2.5,
          box.padding = 0.4,
          point.padding = 0.3,
          segment.size = 0.8,
          segment.color = "black",
          min.segment.length = 0,
          max.overlaps = Inf,
          max.time = 2
        ) +
        
        scale_fill_identity() +
        scale_color_identity() +
        
        coord_cartesian(
          xlim = c(xmin - 0.05 * x_range, xmax + 0.05 * x_range),
          ylim = c(ymin - 0.05 * y_range, ymax + 0.05 * y_range)
        ) +
        
        scale_x_continuous(
          breaks = seq(xmin, xmax, by = 0.05),
          expand = expansion(mult = 0)
        ) +
        scale_y_continuous(
          breaks = seq(ymin, ymax, by = 0.05),
          expand = expansion(mult = 0)
        ) +
        
        labs(x = x_title, y = y_title) +
        
        theme_bw() +
        theme(
          plot.title = element_text(face = "bold"),
          axis.text.x = element_text(size = 10, angle = 45, hjust = 1, face = "bold", color = "black"),
          axis.text.y = element_text(size = 10, face = "bold", color = "black"),
          axis.title = element_text(size = 14, face = "bold", color = "black"),
          axis.title.x = element_text(margin = margin(t = 2)),
          axis.title.y = element_text(margin = margin(r = 4)),
          panel.background = element_rect(fill = "grey90", color = "black"),
          panel.grid.major = element_line(color = "white"),
          panel.grid.minor = element_line(color = "white"),
          plot.margin = margin(t = 1, r = 2, b = 2, l = 2)
        )
      
      scale_plots[[scale_name]] <- p_panel
    }
    
    taxa_plots[[taxon_name]] <- wrap_plots(scale_plots, nrow = 1)
  }
  
  return(taxa_plots)
}
#############################################################################
plot_discrimination_by_taxa <- function(scored_replicates) {
  
  library(dplyr)
  library(ggplot2)
  library(ggh4x)
  library(tidytext)
  
  scored_replicates <- scored_replicates %>%
    mutate(
      Taxa = toupper(Taxa),
      spatial_scale = tools::toTitleCase(spatial_scale),
      spatial_scale = factor(
        spatial_scale,
        levels = c("Local", "State", "Regional")
      )
    )
  
  taxa_list <- split(scored_replicates, scored_replicates$Taxa)
  
  discrim_plots <- lapply(names(taxa_list), function(tx) {
    
    df_taxa <- taxa_list[[tx]] %>%
      group_by(spatial_scale, model) %>%
      mutate(mean_discrim = mean(discrim_score, na.rm = TRUE)) %>%
      ungroup()
    
    # Identify top 4 models per spatial scale
    top_models <- df_taxa %>%
      group_by(spatial_scale, model) %>%
      summarise(mean_discrim = mean(discrim_score, na.rm=TRUE), .groups="drop") %>%
      group_by(spatial_scale) %>%
      arrange(desc(mean_discrim)) %>%
      slice(1:4) %>%
      mutate(rank = row_number(),
             top4_fill = case_when(
               rank == 1 ~ "Top 1",
               rank %in% 2:4 ~ "Top 2-4"
             )) %>%
      select(spatial_scale, model, top4_fill)
    
    # Join top4_fill info back to replicate-level data
    df_taxa <- df_taxa %>%
      left_join(top_models, by = c("spatial_scale", "model")) %>%
      mutate(top4_fill = ifelse(is.na(top4_fill), "Other", top4_fill))
    
    ggplot(df_taxa,
           aes(x = reorder_within(model, -mean_discrim, spatial_scale),
               y = discrim_score,
               fill = top4_fill)) +
      
      geom_violin(trim = FALSE, alpha = 0.8, color = "black") +
      
      stat_summary(fun = mean,
                   geom = "point",
                   size = 1,
                   color = "black") +
      
      scale_fill_manual(values = c("Top 1" = "red",
                                   "Top 2-4" = "darkgrey",
                                   "Other" = "white")) +
      
      ggh4x::facet_grid2(
        rows = vars(Taxa),
        cols = vars(spatial_scale),
        scales = "free_x",
        space  = "free_x",
        strip = ggh4x::strip_themed(
          background_x = ggh4x::elem_list_rect(colour = "black"),
          background_y = ggh4x::elem_list_rect(colour = "black"),
          text_x = ggh4x::elem_list_text(
            face = "bold",
            hjust = 0.5,  # center column strip text
            vjust = 0.5,
            size = 12
          ),
          text_y = ggh4x::elem_list_text(
            face = "bold",
            hjust = 0.5,  # center row strip text
            vjust = 0.5,
            size = 12
          )
        )
      )+
      
      scale_x_reordered() +
      
      theme_bw() +
      theme(
        legend.position = "none",
        axis.text.x = element_text(size = 10, color = "black", angle = 45, hjust = 1, face = "bold"),
        axis.text.y = element_text(size = 10,face = "bold", color = "black"),
        axis.title = element_text(size = 14, face = "bold", color = "black"),
        strip.text.y = element_text(face = "bold", color = "black"),
        panel.background = element_rect(fill = "grey90", color = "black"),
        panel.grid.major = element_line(color = "grey95"),
        panel.grid.minor = element_line(color = "grey95"),
        plot.margin = margin(t = 4, r = 4, b = 1, l = 4)
      ) +
      
      labs(y = "Discrimination", x = NULL)
    
  })
  
  names(discrim_plots) <- names(taxa_list)
  
  return(discrim_plots)
}
################################################################################
discrim_plots <- plot_discrimination_by_taxa(results_weighted$scored_replicates)
discrim_plots[2]

calib_plots <- plot_calib_spatial_taxa(results_weighted$composite_df)

stacked_plots <- list()

for (taxon_name in names(calib_plots)) {
  
  stacked_plots[[taxon_name]] <-
    discrim_plots[[taxon_name]] /
    calib_plots[[taxon_name]] 
    plot_layout(heights = c(0.5, 0.5))
}

# Access individual taxon plots
stacked_plots[["BHC"]]
stacked_plots[["EBT"]]
stacked_plots[["EMF"]]
stacked_plots[["RBT"]]
stacked_plots[["ZM"]]
######################################################################
# Function to stack and add a tag
library(cowplot)

stack_and_tag <- function(discrim_plot, calib_plot, tag_value = NULL, 
                          heights = c(0.5, 0.5), tag_size = 14) {
  
  # Stack plots using patchwork
  stacked <- discrim_plot / calib_plot + plot_layout(heights = heights)
  
  # If a tag is provided, use cowplot to draw it
  if (!is.null(tag_value)) {
    stacked <- cowplot::ggdraw(stacked) +
      cowplot::draw_plot_label(
        label = tag_value,
        x = 0.96,       # slightly inset from left
        y = 0.98,       # slightly inset from top
        hjust = 0,
        vjust = 1,
        fontface = "bold",
        size = tag_size
      )
  }
  
  return(stacked)
}
# Define tags for each taxon
taxon_tags <- c(BHC = "a", EBT = "b", EMF = "c", RBT = "d", ZM = "e")
stacked_plots_tagged <- list()

for (taxon_name in names(calib_plots)) {
  stacked_plots_tagged[[taxon_name]] <- stack_and_tag(
    discrim_plot = discrim_plots[[taxon_name]],
    calib_plot   = calib_plots[[taxon_name]],
    tag_value    = taxon_tags[[taxon_name]],
    tag_size     = 18
  )
}

# Access individual plots
stacked_plots_tagged[["BHC"]]
stacked_plots_tagged[["EBT"]]
stacked_plots_tagged[["EMF"]]
stacked_plots_tagged[["RBT"]]
stacked_plots_tagged[["ZM"]]
#############################################################
out_dir <- file.path("..", "AIS_Manuscript", "figures")
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# Set consistent export size
fig_width  <- 6.8
fig_height <- 3.2   # adjust to 2.8–3.0 if panels feel cramped

# Export each stacked plot
for (taxon_name in names(stacked_plots_tagged)) {
  
  p <- stacked_plots_tagged[[taxon_name]]
  
  ggsave(
    filename = file.path(out_dir, paste0("panel_", taxon_name, ".pdf")),
    plot     = p,
    width    = fig_width,
    height   = fig_height,
    units    = "in",
    device   = cairo_pdf  # ensures good font embedding
  )
}


###################################################################################
# -------------------------------
# 1. Prepare FI data
# -------------------------------
fi_top <- results_weighted$scored_replicates %>%
  select(Taxa, spatial_scale, model, starts_with("FI_")) %>%
  pivot_longer(
    cols = starts_with("FI_"),
    names_to = "predictor",
    values_to = "importance"
  ) %>%
  mutate(
    predictor = str_remove(predictor, "^FI_"),
    predictor = str_replace_all(predictor, "_", " "),  # Replace underscores with spaces
    predictor = ifelse(predictor == "Spawn Ideal", "Growing Days", predictor) # 🔑 rename
  ) %>%
  group_by(Taxa, spatial_scale, model, predictor) %>%
  filter(!all(is.na(importance))) %>%
  ungroup() %>%
  group_by(Taxa, spatial_scale, model, predictor) %>%
  summarise(mean_importance = mean(importance, na.rm = TRUE), .groups = "drop") %>%
  group_by(Taxa, spatial_scale, model) %>%
  mutate(rel_importance = mean_importance / sum(mean_importance)) %>%
  ungroup() %>%
  # Merge mean_discrim from composite_df
  left_join(
    results_weighted$composite_df %>%
      select(Taxa, spatial_scale, model, mean_discrim),
    by = c("Taxa", "spatial_scale", "model")
  )

# -------------------------------
# 2. Select top 4 models per taxa/spatial scale
# -------------------------------
top_models <- results_weighted$composite_df %>%
  group_by(Taxa, spatial_scale) %>%
  arrange(desc(mean_discrim), .by_group = TRUE) %>%
  slice(1:4) %>%
  ungroup() %>%
  select(Taxa, spatial_scale, model)

fi_top <- fi_top %>%
  inner_join(top_models, by = c("Taxa", "spatial_scale", "model"))

# -------------------------------
# 3. Rank models within each taxa/spatial scale (join-free)
# -------------------------------
fi_top <- fi_top %>%
  group_by(Taxa, spatial_scale, model) %>%
  mutate(mean_discrim_model = unique(mean_discrim)) %>% # stable value per model
  ungroup() %>%
  group_by(Taxa, spatial_scale) %>%
  mutate(model_rank = dense_rank(desc(mean_discrim_model))) %>% # rank descending
  ungroup()

# -------------------------------
# 4. Format spatial scale + create ordered panel labels
# -------------------------------
fi_top <- fi_top %>%
  mutate(
    spatial_scale = str_to_title(spatial_scale),
    spatial_scale = factor(spatial_scale, levels = c("Local", "State", "Regional")),
    panel_id = interaction(Taxa, spatial_scale, drop = TRUE),
    model_panel = paste(model, panel_id, sep = "__")
  ) %>%
  arrange(Taxa, spatial_scale, model_rank) %>%
  mutate(model_panel = factor(model_panel, levels = rev(unique(model_panel))))

# ---------------------------
# Helper function to calculate mean + 95% CI
# ---------------------------
calc_mean_ci <- function(x) {
  n <- sum(!is.na(x))
  m <- mean(x, na.rm = TRUE)
  se <- sd(x, na.rm = TRUE) / sqrt(n)
  ci95 <- 1.96 * se
  return(data.frame(
    mean = as.numeric(m),
    ci95_low = as.numeric(m - ci95),
    ci95_high = as.numeric(m + ci95)
  ))
}

# ---------------------------
# Prepare FI summary data
# ---------------------------
fi_summary <- fi_top %>%
  group_by(Taxa, spatial_scale, predictor) %>%
  # Keep only predictors that have at least one non-zero value
  filter(any(rel_importance != 0, na.rm = TRUE)) %>%
  summarise(
    stats = list(calc_mean_ci(rel_importance)),
    .groups = "drop"
  ) %>%
  unnest(cols = stats) %>%
  mutate(
    Taxa = toupper(Taxa),
    predictor = str_replace_all(predictor, "_", " "),
    predictor = ifelse(predictor == "Spawn Ideal", "Growing Days", predictor),
    mean = as.numeric(mean),
    ci95_low = as.numeric(ci95_low),
    ci95_high = as.numeric(ci95_high)
  )
# Example: assign predictor types
predictor_type_lookup <- tibble(
  predictor = c('Precip Winter', 'Precip Summer', 'Precip Spring', 'Flashiness', 
                'LST Summer', 'LST Winter', 'LST Fall', 
                'Heat Insolation', 'Topo Diversity', 
                'gHM', 'NDTI', 'NDBI', 'NDCI', 'NDSI', 
                'Growing Days', 'Freeze Up', 'Ice Melt', 
                "Inv Algae", "Inv Crust", "Inv Fish", "Inv Mollusk", "Inv Plants", 'Inv Richness',
                'Ca', 'pH', 'Nitrogen', 'Phosphorus', 'DO',
                'Distance'
  ),
  predictor_type = c("RSD", "RSD", "RSD", "RSD", "RSD", "RSD","RSD", "RSD", "RSD",
                     "RSD","RSD", "RSD", "RSD","RSD", "RSD", "RSD", "RSD",
                     "Biological", "Biological", "Biological", "Biological", "Biological", "Biological",
                     "Chemistry", "Chemistry", "Chemistry", "Chemistry", "Chemistry",
                     "Dispersal")
)


# Define all predictor types globally
all_types <- c("RSD", "Chemistry", "Biological", "Dispersal")

# Ensure predictor_type is assigned for all rows before filtering
fi_summary <- fi_summary %>%
  left_join(predictor_type_lookup, by = "predictor") %>%
  mutate(predictor_type = factor(predictor_type, levels = all_types)) %>%
  group_by(Taxa, predictor) %>%
  filter(any(mean >= 0.03, na.rm = TRUE)) %>%
  ungroup()

# Loop over each taxon and scale
scales <- unique(fi_summary$spatial_scale)
taxa_list <- unique(fi_summary$Taxa)
fi_plot_list <- list()
# Loop over each taxon
for (tx in taxa_list) {
  
  fi_taxon <- fi_summary %>% filter(Taxa == tx)
  
  # Order predictors by overall mean across scales
  predictor_order <- fi_taxon %>%
    group_by(predictor) %>%
    summarise(overall_mean = mean(mean, na.rm = TRUE)) %>%
    arrange(desc(overall_mean)) %>%
    pull(predictor)
  
  fi_taxon <- fi_taxon %>%
    mutate(
      predictor = factor(predictor, levels = predictor_order),
      spatial_scale = factor(spatial_scale, levels = scales)
    )
  predictor_colors <- c(
    "RSD"        = "#54A24B",  # green
    "Chemistry"  = "#F58518",  # orange
    "Biological" = "#B279A2",  # purple
    "Dispersal"  = "#E7298A"   # 
  )
  # Determine y-offset for labels
  max_y <- max(fi_taxon$ci95_high, na.rm = TRUE)
  y_offset <- max_y * 0.05
  
  # Use dodge by spatial_scale
  dodge <- position_dodge(width = 0.75)  # smaller width = more space within group
  
  p <- ggplot(fi_taxon, aes(x = predictor, y = mean, fill = predictor_type)) +
    
    # dodge by spatial_scale
    geom_col(aes(group = spatial_scale),
             position = dodge, width = 0.35, alpha = 0.8) +
    
    geom_errorbar(aes(ymin = ci95_low, ymax = ci95_high, group = spatial_scale),
                  position = dodge, width = 0.1, color = "black") +
    
    geom_text(aes(y = ci95_high + y_offset,
                  label = round(mean, 2),
                  group = spatial_scale),
              position = dodge,
              size = 2.5,
              angle = 45,        # rotate text 45 degrees
              vjust = 0.5,         # anchor at bottom of text
              hjust = 0.5, 
              color = "black") +
    
    scale_fill_manual(values = predictor_colors) +
    scale_x_discrete(expand = expansion(mult = c(0.075, 0.075))) +
    
    labs(
      x = "Predictor Variables",
      y = "Predictor Importance (±95% CI)",
      fill = "Predictor Type",
      title = ""
    ) +
    
    theme_bw() +
    theme(
      plot.title = element_text(face = "bold", size = 12),
      axis.text.x = element_text(size = 10, angle = 45, hjust = 1, face = "bold", color = "black"),
      axis.text.y = element_text(size = 10, color = "black", face = "bold"),
      axis.title.x = element_text(size = 12, face = "bold", color = "black",
                                  margin = margin(t = 10)),  # 10 points space above ticks),
      axis.title.y = element_text(size = 12, face = "bold", color = "black"),
      strip.text = element_text(face = "bold", size = 12),
      panel.background = element_rect(fill = "grey85", color = "black"),
      panel.grid.major = element_line(color = "grey95"),
      panel.grid.minor = element_line(color = "grey95"),
      legend.position = c(0.97, 0.97),
      legend.justification = c("right", "top"),
      legend.background = element_rect(fill = alpha("white", 0.6), color = NA),
      legend.key.size = unit(0.5, "cm"),
      legend.text = element_text(size = 8),
      legend.title = element_text(face = "bold", size = 9)
    ) +
    
    coord_cartesian(ylim = c(0, max_y * 1.1))
  
  fi_plot_list[[tx]] <- p
}
fi_plot_list[2]
# Set consistent export size
fig_width  <- 6.8
fig_height <- 3.5   # adjust to 2.8–3.0 if panels feel cramped

# Loop over each stacked plot and export
for (taxon_name in names(fi_plot_list)) {
  
  # Start with your stacked plot
  p <- fi_plot_list[[taxon_name]]
  
  # Add upper-right tag directly
  p_tagged <- ggdraw(p) +
    draw_label(
      taxon_tags[[taxon_name]],
      x = 0.98, y = 0.98,  # 
      hjust = 1, vjust = 1,
      fontface = "bold",
      size = 18
    )
  
  # Save the plot
  ggsave(
    filename = file.path(out_dir, paste0("fi_panel_", taxon_name, ".pdf")),
    plot     = p_tagged,
    width    = fig_width,
    height   = fig_height,
    units    = "in",
    device   = cairo_pdf  # ensures good font embedding
  )
}
#######################################################################
# ---------------------------
# Filter to EBT + Local
# ---------------------------
library(dplyr)
library(ggplot2)
library(stringr)

# ---------------------------
# Filter to EBT + Local + rename
# ---------------------------
fi_plot <- fi_summary %>%
  filter(Taxa == "EBT", spatial_scale == "Local") %>%
  mutate(
    predictor = str_replace(predictor, "Topo Diversity", "Elevation")
  ) %>%
  arrange(desc(mean)) %>%
  slice_head(n = 6)

# ---------------------------
# Order predictors
# ---------------------------
fi_plot <- fi_plot %>%
  mutate(predictor = factor(predictor, levels = rev(predictor)))

# ---------------------------
# Colors
# ---------------------------
predictor_colors <- c(
  "RSD"        = "#54A24B",
  "Chemistry"  = "#F58518",
  "Biological" = "#B279A2",
  "Dispersal"  = "#E7298A"
)

# ---------------------------
# Plot
# ---------------------------
p <- ggplot(fi_plot, aes(x = predictor, y = mean, fill = predictor_type)) +
  
  geom_col(width = 0.6, alpha = 0.85) +
  
  geom_errorbar(
    aes(ymin = ci95_low, ymax = ci95_high),
    width = 0.15,
    color = "black"
  ) +
  
  coord_flip() +
  
  scale_fill_manual(values = predictor_colors) +
  
  labs(
    x = "",
    y = "Relative Importance (±95% CI)",
    fill = "Predictor Type",
    title = "Key Drivers of Brook Trout Spread (Local Scale)"
  ) +
  
  theme_bw() +
  theme(
    plot.title = element_text(face = "bold", size = 12),
    axis.text.y = element_text(size = 10, face = "bold"),
    axis.text.x = element_text(size = 10, face = "bold"),
    axis.title.y = element_blank(),
    legend.position = "top",
    legend.title = element_text(face = "bold")
  )

print(p)


########################################################################
# -------------------------------
# 5. Order predictors globally per taxon
# -------------------------------
predictor_levels_by_taxa <- fi_top %>%
  group_by(Taxa, predictor) %>%
  summarise(avg_imp = mean(rel_importance), .groups = "drop") %>%
  arrange(Taxa, desc(avg_imp)) %>%
  group_by(Taxa) %>%
  mutate(order_rank = row_number()) %>%
  ungroup()

# -------------------------------
# 6. Determine global fill limits for consistent legend
# -------------------------------
global_fill_limits <- range(fi_top$rel_importance, na.rm = TRUE)

# -------------------------------
# 7. Generate a list of plots per taxon
# -------------------------------
taxa_list <- unique(fi_top$Taxa)
taxa_plots <- list()

for (t in taxa_list) {
  
  fi_top_subset <- fi_top %>%
    filter(Taxa == t) %>%
    left_join(predictor_levels_by_taxa %>% filter(Taxa == t) %>% select(predictor, order_rank),
              by = "predictor") %>%
    arrange(order_rank) %>%
    mutate(predictor = factor(predictor, levels = unique(predictor)))
  
  taxa_label <- toupper(t)
  
  p <- ggplot(fi_top_subset, aes(x = predictor, y = model_panel, fill = rel_importance)) +
    geom_tile(color = "white") +
    ggh4x::facet_nested(
      rows = vars(spatial_scale),
      scales = "free_y",
      space = "free_y"
    ) +
    scale_y_discrete(labels = function(x) sub("__.*", "", x)) +
    scale_fill_viridis_c(
      option = "plasma",
      direction = -1,
      name = paste0("(", taxa_label, ")\nRelative\nFeature\nImportance"),
      limits = global_fill_limits
    ) +
    theme_bw() +
    theme(
      axis.text.x = element_text(size = 10, angle = 45, hjust = 1, face = "bold", color = "black"),
      axis.text.y = element_text(size = 10, face = "bold", color = "black"),
      axis.title = element_blank(),
      strip.text.y = element_text(size = 12, face = "bold", color = "black"),
      strip.background = element_blank(),
      panel.background = element_rect(fill = "grey92", color = "black"),
      panel.grid = element_blank(),
      legend.position = "right",
      legend.title = element_text(color = "black"),
      legend.text = element_text(color = "black")
    )
  
  taxa_plots[[t]] <- p
}
# Example: display plot for first taxon
taxa_plots[[1]]
taxa_plots[[2]]
taxa_plots[[3]]
taxa_plots[[4]]
taxa_plots[[5]]

add_panel_letter <- function(plot_obj, tag_value = NULL, tag_size = 14, x = 0.89, y = 0.98) {
  # plot_obj: a single ggplot object
  # tag_value: panel letter (e.g., "a")
  # x, y: position in 0–1 normalized coordinates
  if (!is.null(tag_value)) {
    plot_obj <- ggdraw(plot_obj) +
      draw_plot_label(
        label = tag_value,
        x = x,
        y = y,
        hjust = 0,
        vjust = 1,
        fontface = "bold",
        size = tag_size
      )
  }
  return(plot_obj)
}
# Make sure taxa_plots has uppercase names
names(taxa_plots) <- toupper(names(taxa_plots))

# Define panel letters
taxon_tags <- c(BHC = "a", EBT = "b", EMF = "c", RBT = "d", ZM = "e")

# Apply panel letters
fi_plots_tagged <- list()

for (t in names(taxa_plots)) {
  fi_plots_tagged[[t]] <- add_panel_letter(
    plot_obj = taxa_plots[[t]],
    tag_value = taxon_tags[[t]],  # now matches exactly
    tag_size = 16
  )
}

# Check
fi_plots_tagged[["BHC"]]
fi_plots_tagged[["EBT"]]
fi_plots_tagged[["EMF"]]
fi_plots_tagged[["RBT"]]
fi_plots_tagged[["ZM"]]
###################################################################################








################################################################################
library(dplyr)
library(tools)

# Compute mean and 95% CI for discrim, calibration, and spatial
composite_summary <- results_weighted$scored_replicates %>%
  filter(!is.na(discrim_score),
         !is.na(calib_score),
         !is.na(spatial_score)) %>%
  group_by(Taxa, spatial_scale, model) %>%
  summarise(
    # -------------------------
    # Discrimination
    # -------------------------
    mean_discrim = mean(discrim_score, na.rm = TRUE),
    se_discrim = sd(discrim_score, na.rm = TRUE) / sqrt(n()),
    ci_discrim_lower = mean_discrim - 1.96 * se_discrim,
    ci_discrim_upper = mean_discrim + 1.96 * se_discrim,
    
    # -------------------------
    # Calibration
    # -------------------------
    mean_calib = mean(calib_score, na.rm = TRUE),
    se_calib = sd(calib_score, na.rm = TRUE) / sqrt(n()),
    ci_calib_lower = mean_calib - 1.96 * se_calib,
    ci_calib_upper = mean_calib + 1.96 * se_calib,
    
    # -------------------------
    # Spatial
    # -------------------------
    mean_spatial = mean(spatial_score, na.rm = TRUE),
    se_spatial = sd(spatial_score, na.rm = TRUE) / sqrt(n()),
    ci_spatial_lower = mean_spatial - 1.96 * se_spatial,
    ci_spatial_upper = mean_spatial + 1.96 * se_spatial,
    
    .groups = "drop"
  ) %>%
  mutate(
    Taxa = toupper(Taxa),
    spatial_scale = toTitleCase(spatial_scale),
    
    # -------------------------
    # FORMAT STRINGS (Mean + 95% CI only)
    # -------------------------
    discrim_fmt = sprintf("%.2f [%.2f; %.2f]",
                          mean_discrim,
                          ci_discrim_lower, ci_discrim_upper),
    
    calib_fmt = sprintf("%.2f [%.2f; %.2f]",
                        mean_calib,
                        ci_calib_lower, ci_calib_upper),
    
    spatial_fmt = sprintf("%.2f [%.2f; %.2f]",
                          mean_spatial,
                          ci_spatial_lower, ci_spatial_upper)
  ) %>%
  # Keep only formatted columns for export
  select(Taxa, spatial_scale, model,
         discrim_fmt, calib_fmt, spatial_fmt) %>%
  arrange(Taxa, spatial_scale, model)

# Export
#write.csv(composite_summary, "composite_summary_table.csv", row.names = FALSE)
#############################################################################
# Helper function for 95% CI
calc_mean_ci <- function(x) {
  n <- sum(!is.na(x))
  m <- mean(x, na.rm = TRUE)
  se <- sd(x, na.rm = TRUE) / sqrt(n)
  ci95 <- 1.96 * se
  return(c(mean = m, se = se, ci95_low = m - ci95, ci95_high = m + ci95))
}

# List of individual metrics
discrim_metrics <- c("tss", "f1_score", "auc")
calib_metrics   <- c("boyce", "ebi", "brier")
spatial_metrics <- c("moran_i", "log_loss")

all_metrics <- c(discrim_metrics, calib_metrics, spatial_metrics)

# Generate summary table with mean + 95% CI, 2 decimals, no SE
supp_metrics_summary <- results_weighted$scored_replicates %>%
  group_by(Taxa, spatial_scale, model) %>%
  summarise(
    across(all_of(all_metrics), 
           ~ {
             stats <- calc_mean_ci(.x)  # returns a named vector: mean, se, ci95_low, ci95_high
             # Format: mean [ci_low; ci_high], 2 decimals
             sprintf("%.2f [%.2f; %.2f]", stats["mean"], stats["ci95_low"], stats["ci95_high"])
           }, 
           .names = "{.col}")
  ) %>%
  ungroup() %>%
  # -------------------------
# Format Taxa and spatial_scale like composite_summary
# -------------------------
mutate(
  Taxa = toupper(Taxa),
  spatial_scale = toTitleCase(spatial_scale),
  # Replace commas in CI with semicolons for consistency
  across(all_of(all_metrics), ~ str_replace_all(.x, ",", ";"))
)

# Export
#write.csv(supp_metrics_summary, "supp_metrics_summary.csv", row.names = FALSE)
# Helper: replace "_" with space and title-case

# ----------------------------------------
# 1) Discrimination table (TSS, AUC, F1 + composite)
# ----------------------------------------
discrim_table <- supp_metrics_summary %>%
  select(Taxa, spatial_scale, model, tss, auc, f1_score) %>%
  left_join(
    composite_summary %>% select(Taxa, spatial_scale, model, discrim_fmt),
    by = c("Taxa", "spatial_scale", "model")
  ) %>%
  rename(Discrim_Composite = discrim_fmt)



write.csv(discrim_table, "table_discrimination.csv", row.names = FALSE)

# ----------------------------------------
# 2) Calibration table (Boyce, EBI, Brier, Log Loss + composite)
# ----------------------------------------
calib_table <- supp_metrics_summary %>%
  select(Taxa, spatial_scale, model, boyce, ebi, brier) %>%
  left_join(
    composite_summary %>% select(Taxa, spatial_scale, model, calib_fmt),
    by = c("Taxa", "spatial_scale", "model")
  ) %>%
  rename(Calib_Composite = calib_fmt)


write.csv(calib_table, "table_calibration.csv", row.names = FALSE)


# ----------------------------------------
# 3) Spatial table (Moran's I + composite)
# ----------------------------------------
spatial_table <- supp_metrics_summary %>%
  select(Taxa, spatial_scale, model, moran_i, log_loss) %>%
  left_join(
    composite_summary %>% select(Taxa, spatial_scale, model, spatial_fmt),
    by = c("Taxa", "spatial_scale", "model")
  ) %>%
  rename(Spatial_Composite = spatial_fmt)


write.csv(spatial_table, "table_spatial.csv", row.names = FALSE)







#############################################################
fi_top2 <- results_weighted$scored_replicates %>%
  select(Taxa, spatial_scale, model, starts_with("FI_")) %>%
  pivot_longer(
    cols = starts_with("FI_"),
    names_to = "predictor",
    values_to = "importance"
  ) %>%
  mutate(
    predictor = str_remove(predictor, "^FI_")  # ✅ ONLY change
  ) %>%
  group_by(Taxa, spatial_scale, model, predictor) %>%
  filter(!all(is.na(importance))) %>%
  ungroup() %>%
  group_by(Taxa, spatial_scale, model, predictor) %>%
  summarise(mean_importance = mean(importance, na.rm = TRUE), .groups = "drop") %>%
  group_by(Taxa, spatial_scale, model) %>%
  mutate(rel_importance = mean_importance / sum(mean_importance)) %>%
  ungroup() %>%
  left_join(
    results_weighted$composite_df %>%
      select(Taxa, spatial_scale, model, mean_discrim),
    by = c("Taxa", "spatial_scale", "model")
  )

# -------------------------------
# 2. Select top 4 models per taxa/spatial scale
# -------------------------------
top_models2 <- results_weighted$composite_df %>%
  group_by(Taxa, spatial_scale) %>%
  arrange(desc(mean_discrim), .by_group = TRUE) %>%
  slice(1:4) %>%
  ungroup() %>%
  select(Taxa, spatial_scale, model)

fi_top2 <- fi_top2 %>%
  inner_join(top_models2, by = c("Taxa", "spatial_scale", "model"))

# -------------------------------
# 3. Rank models within each taxa/spatial scale (join-free)
# -------------------------------
fi_top2 <- fi_top2 %>%
  group_by(Taxa, spatial_scale, model) %>%
  mutate(mean_discrim_model = unique(mean_discrim)) %>% # stable value per model
  ungroup() %>%
  group_by(Taxa, spatial_scale) %>%
  mutate(model_rank = dense_rank(desc(mean_discrim_model))) %>% # rank descending
  ungroup()

# -------------------------------
# 4. Format spatial scale + create ordered panel labels
# -------------------------------
fi_top2 <- fi_top2 %>%
  mutate(
    spatial_scale = str_to_title(spatial_scale),
    spatial_scale = factor(spatial_scale, levels = c("Local", "State", "Regional")),
    panel_id = interaction(Taxa, spatial_scale, drop = TRUE),
    model_panel = paste(model, panel_id, sep = "__")
  ) %>%
  arrange(Taxa, spatial_scale, model_rank) %>%
  mutate(model_panel = factor(model_panel, levels = rev(unique(model_panel))))


fi_summary <- fi_top2 %>%
  group_by(Taxa, spatial_scale, predictor) %>%
  summarise(
    mean_rel_importance = mean(rel_importance, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  # Optional: round for easier viewing
  mutate(mean_rel_importance = round(mean_rel_importance, 3))

# Ready to export
write.csv(fi_summary, "FI_summary_top4_long.csv", row.names = FALSE)
##############################################################################
summarize_sample_sizes <- function(scored_replicates) {
  
  library(dplyr)
  
  sample_summary <- scored_replicates %>%
    group_by(Taxa, spatial_scale, replicate) %>%
    summarise(
      Train_Pos = mean(Train_Pos, na.rm = TRUE),
      Train_Neg = mean(Train_Neg, na.rm = TRUE),
      Test_Pos  = mean(Test_Pos,  na.rm = TRUE),
      Test_Neg  = mean(Test_Neg,  na.rm = TRUE),
      prevalence_train = mean(prevalence_train, na.rm = TRUE),
      prevalence_test  = mean(prevalence_test,  na.rm = TRUE),
      .groups = "drop"
    ) %>%
    group_by(Taxa, spatial_scale) %>%
    summarise(
      mean_train_pos = mean(Train_Pos),
      mean_train_neg = mean(Train_Neg),
      mean_test_pos  = mean(Test_Pos),
      mean_test_neg  = mean(Test_Neg),
      mean_prev_train = mean(prevalence_train),
      mean_prev_test  = mean(prevalence_test),
      .groups = "drop"
    )
  
  return(sample_summary)
}
sampl_size <- summarize_sample_sizes(results_weighted$scored_replicates)
write.csv(sampl_size, "supp_sample_size_summary.csv", row.names = FALSE)
#####################################################################################

##################################################################

##################################################################################
# Directory with your CSVs
dir_path <- "predictions"

# Get all summary CSVs
files <- list.files(
  path = dir_path,
  pattern = "summary_stats\\.csv$",
  full.names = TRUE
)

# Read and bind
all_stats <- files %>%
  map_dfr(read_csv) %>%
  mutate(
    Taxa = toupper(taxa),                     # all uppercase
    spatial_scale = toTitleCase(scale)  # capitalize first letter of each word
  )%>%
  # Drop the original columns if they had different names
  select(-c(taxa, scale))
    

# Check
write.csv(all_stats, "pred_summary.csv", row.names = FALSE)

############################################################################

