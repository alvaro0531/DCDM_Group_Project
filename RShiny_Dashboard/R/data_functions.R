
# PHENOME | IMPC
# Group 14 — Reusable analytical functions

# 1. Data import and preparation ----

# Load source data
load_data <- function(filename) {
  read.csv(file.path("cleaned_data", filename))
}

# Prepare biological and statistical variables
prepare_data <- function(data, alpha = 0.05) {
  
  data <- data[, c(
    "analysis_id",
    "gene_accession_id",
    "gene_symbol",
    "allele_symbol",
    "strain_name",
    "parameter_id",
    "parameter_name",
    "p_value",
    "mouse_life_stage"
  )]
  
  p <- data$p_value
  
  data$score <- NA_real_
  positive <- !is.na(p) & p > 0
  
  data$score[positive] <- -log10(p[positive])
  
  data$significance <- ifelse(
    is.na(p),
    "Missing",
    ifelse(
      p == 0,
      "Reported zero",
      ifelse(
        p < alpha,
        "Significant",
        "Non-significant"
      )
    )
  )
  
  data$model_label <- paste(
    ifelse(
      is.na(data$allele_symbol),
      "Unknown allele",
      data$allele_symbol
    ),
    ifelse(
      is.na(data$strain_name),
      "Unknown strain",
      data$strain_name
    ),
    sep = " | "
  )
  
  data
}


# 2. Visualisation 1: Gene Explorer ----

# Group matching phenotype results
group_phenotypes <- function(data) {
  
  data |>
    dplyr::group_by(
      parameter_id,
      parameter_name,
      mouse_life_stage,
      p_value,
      score,
      significance
    ) |>
    dplyr::summarise(
      n_analyses = dplyr::n(),
      analysis_ids = paste(
        analysis_id,
        collapse = ", "
      ),
      .groups = "drop"
    )
}

# Construct gene-specific phenotype profile
plot_gene_profile <- function(data, alpha = 0.05) {
  
  data <- group_phenotypes(data)
  
  data <- subset(data, is.finite(score))
  
  data$phenotype_label <- make.unique(
    data$parameter_name
  )
  
  data$tooltip <- paste0(
    "<b>",
    htmltools::htmlEscape(data$parameter_name),
    "</b>",
    "<br>Parameter ID: ", data$parameter_id,
    "<br>P-value: ",
    formatC(data$p_value, format = "e", digits = 3),
    "<br>Statistical score: ", round(data$score, 3),
    "<br>Life stage: ",
    ifelse(
      is.na(data$mouse_life_stage),
      "Not reported",
      data$mouse_life_stage
    ),
    "<br>Statistical status: ", data$significance,
    "<br>Analysis records: ", data$n_analyses
  )
  
  ggplot2::ggplot(
    data,
    ggplot2::aes(
      x = score,
      y = reorder(phenotype_label, score),
      colour = significance
    )
  ) +
    ggplot2::geom_segment(
      ggplot2::aes(
        x = 0,
        xend = score,
        yend = reorder(phenotype_label, score)
      ),
      linewidth = 0.7
    ) +
    ggplot2::geom_point(
      ggplot2::aes(text = tooltip),
      size = 3
    ) +
    ggplot2::geom_vline(
      xintercept = -log10(alpha),
      linetype = "dashed",
      colour = "#C28B52"
    ) +
    ggplot2::scale_colour_manual(
      values = c(
        "Significant" = "#237C80",
        "Non-significant" = "#94A3B8"
      )
    ) +
    ggplot2::labs(
      title = "Phenotypic Association Profile",
      x = "-log10(p-value)",
      y = NULL,
      colour = NULL
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(
      panel.grid.major.y = ggplot2::element_blank(),
      panel.grid.minor = ggplot2::element_blank(),
      plot.title = ggplot2::element_text(
        face = "bold",
        colour = "#142B40"
      ),
      legend.position = "bottom"
    )
}


# 3. Visualisation 2: Phenotype Explorer ----

# Separate available and unresolved parameter IDs
split_phenotype_records <- function(data) {
  
  valid_id <- !is.na(data$parameter_id) &
    trimws(data$parameter_id) != ""
  
  list(
    valid = data[valid_id, , drop = FALSE],
    unresolved = data[!valid_id, , drop = FALSE]
  )
}

# Generate searchable phenotype choices
get_phenotype_choices <- function(data) {
  
  data <- split_phenotype_records(data)$valid
  
  choices <- data |>
    dplyr::distinct(
      parameter_id,
      parameter_name
    ) |>
    dplyr::arrange(
      parameter_name,
      parameter_id
    )
  
  setNames(
    choices$parameter_id,
    paste0(
      choices$parameter_name,
      " | ",
      choices$parameter_id
    )
  )
}

# Group matching knockout model results
group_phenotype_models <- function(data) {
  
  data |>
    dplyr::group_by(
      parameter_id,
      parameter_name,
      gene_accession_id,
      gene_symbol,
      allele_symbol,
      strain_name,
      model_label,
      mouse_life_stage,
      p_value,
      score,
      significance
    ) |>
    dplyr::summarise(
      n_analyses = dplyr::n(),
      analysis_ids = paste(
        analysis_id,
        collapse = ", "
      ),
      .groups = "drop"
    )
}

# Prepare plotting labels and tooltips
prepare_phenotype_plot <- function(
    data,
    model_reference = data
) {
  
  grouped_data <- group_phenotype_models(data)
  
  model_lookup <- model_reference |>
    dplyr::distinct(
      gene_accession_id,
      gene_symbol,
      model_label
    ) |>
    dplyr::arrange(
      gene_symbol,
      gene_accession_id,
      model_label
    ) |>
    dplyr::group_by(gene_symbol) |>
    dplyr::mutate(
      model_number = dplyr::row_number(),
      models_per_gene = dplyr::n(),
      plot_label = dplyr::if_else(
        models_per_gene > 1,
        paste0(
          gene_symbol,
          " (",
          model_number,
          ")"
        ),
        gene_symbol
      )
    ) |>
    dplyr::ungroup()
  
  model_lookup$plot_label <- make.unique(
    model_lookup$plot_label
  )
  
  plot_data <- grouped_data |>
    dplyr::left_join(
      model_lookup,
      by = c(
        "gene_accession_id",
        "gene_symbol",
        "model_label"
      )
    ) |>
    dplyr::filter(is.finite(score)) |>
    dplyr::arrange(
      dplyr::desc(score),
      plot_label,
      mouse_life_stage,
      analysis_ids
    )
  
  escape_text <- function(x) {
    htmltools::htmlEscape(
      ifelse(is.na(x), "Not reported", x)
    )
  }
  
  plot_data$tooltip <- paste0(
    "<b>",
    escape_text(plot_data$gene_symbol),
    "</b>",
    "<br>Gene accession ID: ",
    escape_text(plot_data$gene_accession_id),
    "<br>Allele: ",
    escape_text(plot_data$allele_symbol),
    "<br>Strain: ",
    escape_text(plot_data$strain_name),
    "<br>Phenotype: ",
    escape_text(plot_data$parameter_name),
    "<br>Parameter ID: ",
    escape_text(plot_data$parameter_id),
    "<br>P-value: ",
    formatC(
      plot_data$p_value,
      format = "e",
      digits = 3
    ),
    "<br>Statistical score: ",
    round(plot_data$score, 3),
    "<br>Life stage: ",
    escape_text(plot_data$mouse_life_stage),
    "<br>Statistical status: ",
    escape_text(plot_data$significance),
    "<br>Analysis records: ",
    plot_data$n_analyses
  )
  
  plot_data
}

# Construct phenotype-specific knockout profile
plot_phenotype_profile <- function(
    data,
    alpha = 0.0001,
    model_reference = data
) {
  
  plot_data <- prepare_phenotype_plot(
    data,
    model_reference = model_reference
  )
  
  ggplot2::ggplot(
    plot_data,
    ggplot2::aes(
      x = score,
      y = reorder(plot_label, score, FUN = max),
      colour = significance
    )
  ) +
    ggplot2::geom_point(
      ggplot2::aes(text = tooltip),
      size = 2.5
    ) +
    ggplot2::geom_vline(
      xintercept = -log10(alpha),
      linetype = "dashed",
      colour = "#C28B52",
      linewidth = 0.6
    ) +
    ggplot2::scale_colour_manual(
      values = c(
        "Significant" = "#237C80",
        "Non-significant" = "#94A3B8"
      )
    ) +
    ggplot2::labs(
      title = "Knockout Association Profile",
      x = "-log10(p-value)",
      y = NULL,
      colour = NULL
    ) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(
      plot.title = ggplot2::element_text(
        face = "bold",
        colour = "#142B40"
      ),
      axis.text = ggplot2::element_text(
        size = 10,
        colour = "#475569"
      ),
      panel.grid.major.y = ggplot2::element_blank(),
      panel.grid.minor = ggplot2::element_blank(),
      legend.position = "top"
    )
}


# 4. Visualisation 3: Phenotype group references ----

# Define the six core phenotype groups
get_core_group_names <- function() {
  
  c(
    "Weight",
    "Images",
    "Haematology and immunophenotyping",
    "Behaviour",
    "Clinical chemistry and metabolism",
    "Dysmorphology and general observation"
  )
}

# Import and validate phenotype group reference files
load_group_reference <- function() {
  
  groups <- load_data("parameter_group.csv")
  members <- load_data("parameter_group_member.csv")
  
  stopifnot(
    all(
      c("group_id", "group_name") %in%
        names(groups)
    ),
    all(
      c("parameter_id", "group_id") %in%
        names(members)
    )
  )
  
  groups <- groups[, c(
    "group_id",
    "group_name"
  )]
  
  members <- members[, c(
    "parameter_id",
    "group_id"
  )]
  
  stopifnot(
    nrow(groups) == 11,
    !anyNA(groups),
    !anyNA(members),
    all(nzchar(trimws(groups$group_name))),
    all(nzchar(trimws(members$parameter_id))),
    anyDuplicated(groups$group_id) == 0,
    anyDuplicated(groups$group_name) == 0,
    anyDuplicated(members$parameter_id) == 0,
    setequal(members$group_id, groups$group_id),
    all(
      c("Weight", "Images", "Brain") %in%
        groups$group_name
    ),
    all(
      get_core_group_names() %in%
        groups$group_name
    )
  )
  
  reference <- members |>
    dplyr::left_join(
      groups,
      by = "group_id"
    )
  
  group_order <- groups |>
    dplyr::arrange(group_id) |>
    dplyr::pull(group_name)
  
  list(
    groups = groups,
    members = members,
    reference = reference,
    group_order = group_order,
    core_groups = get_core_group_names()
  )
}

# Integrate mappings and classify statistical eligibility
prepare_group_data <- function(data, reference) {
  
  grouped <- data |>
    dplyr::left_join(
      reference$reference,
      by = "parameter_id"
    ) |>
    dplyr::mutate(
      scoring_status = dplyr::case_when(
        
        is.na(group_id) ~
          "Unassigned phenotype group",
        
        is.na(p_value) ~
          "Missing p-value",
        
        !is.finite(p_value) |
          p_value < 0 |
          p_value > 1 ~
          "Invalid p-value",
        
        p_value == 0 ~
          "Reported-zero p-value",
        
        TRUE ~ "Eligible"
      )
    )
  
  stopifnot(
    nrow(grouped) == nrow(data),
    identical(grouped$analysis_id, data$analysis_id),
    identical(grouped$p_value, data$p_value),
    anyDuplicated(grouped$analysis_id) == 0
  )
  
  eligible <- grouped |>
    dplyr::filter(scoring_status == "Eligible")
  
  scoring_summary <- grouped |>
    dplyr::count(
      scoring_status,
      name = "analysis_records"
    )
  
  list(
    all_records = grouped,
    eligible = eligible,
    scoring_summary = scoring_summary
  )
}


# 5. Phenotype group statistical scoring ----

# Aggregate gene-level or model-level statistical scores
aggregate_group_scores <- function(
    data,
    unit = c("gene", "model"),
    score_cap = 10
) {
  
  unit <- match.arg(unit)
  
  stopifnot(
    length(score_cap) == 1,
    is.finite(score_cap),
    score_cap > 0,
    all(is.finite(data$p_value)),
    all(data$p_value > 0 & data$p_value <= 1)
  )
  
  grouping_columns <- c(
    "gene_accession_id",
    "gene_symbol"
  )
  
  if (unit == "model") {
    
    grouping_columns <- c(
      grouping_columns,
      "allele_symbol",
      "strain_name",
      "model_label"
    )
  }
  
  grouping_columns <- c(
    grouping_columns,
    "group_id",
    "group_name"
  )
  
  scores <- data |>
    dplyr::group_by(
      dplyr::across(
        dplyr::all_of(grouping_columns)
      )
    ) |>
    dplyr::summarise(
      n_tests = dplyr::n(),
      unique_parameters =
        dplyr::n_distinct(parameter_id),
      knockout_models =
        dplyr::n_distinct(model_label),
      min_p = min(p_value),
      .groups = "drop"
    ) |>
    dplyr::mutate(
      adjusted_p = pmin(1, min_p * n_tests),
      uncapped_score = -log10(adjusted_p),
      group_score = pmin(
        score_cap,
        uncapped_score
      ),
      unit_id = if (unit == "gene") {
        gene_accession_id
      } else {
        paste(
          gene_accession_id,
          model_label,
          sep = " | "
        )
      }
    ) |>
    dplyr::arrange(unit_id, group_id)
  
  stopifnot(
    sum(scores$n_tests) == nrow(data),
    anyDuplicated(
      scores[, c("unit_id", "group_id")]
    ) == 0,
    all(is.finite(scores$group_score)),
    all(
      scores$group_score >= 0 &
        scores$group_score <= score_cap
    )
  )
  
  scores
}


# 6. Coverage assessment and matrix construction ----

# Calculate phenotype group coverage
get_clustering_coverage <- function(
    scores,
    unit = c("gene", "model"),
    alpha = 0.0001,
    biological_reference = NULL
) {
  
  unit <- match.arg(unit)
  core_names <- get_core_group_names()
  
  grouping_columns <- c(
    "unit_id",
    "gene_accession_id",
    "gene_symbol"
  )
  
  if (unit == "model") {
    
    grouping_columns <- c(
      grouping_columns,
      "model_label"
    )
  }
  
  coverage <- scores |>
    dplyr::group_by(
      dplyr::across(
        dplyr::all_of(grouping_columns)
      )
    ) |>
    dplyr::summarise(
      total_groups = dplyr::n_distinct(group_name),
      core_groups = dplyr::n_distinct(
        group_name[group_name %in% core_names]
      ),
      significant = any(adjusted_p < alpha),
      .groups = "drop"
    )
  
  # Retain profiles without eligible statistical scores
  if (!is.null(biological_reference)) {
    
    reference_units <- biological_reference |>
      dplyr::mutate(
        unit_id = if (unit == "gene") {
          gene_accession_id
        } else {
          paste(
            gene_accession_id,
            model_label,
            sep = " | "
          )
        }
      ) |>
      dplyr::select(
        dplyr::all_of(grouping_columns)
      ) |>
      dplyr::distinct()
    
    coverage <- reference_units |>
      dplyr::left_join(
        coverage,
        by = grouping_columns
      ) |>
      dplyr::mutate(
        total_groups = dplyr::coalesce(
          total_groups, 0L
        ),
        core_groups = dplyr::coalesce(
          core_groups, 0L
        ),
        significant = dplyr::coalesce(
          significant, FALSE
        )
      )
  }
  
  coverage |>
    dplyr::arrange(
      gene_symbol,
      unit_id
    )
}

# Construct the clustering score matrix
build_group_clustering_matrix <- function(
    data,
    group_order,
    unit = c("gene", "model"),
    min_core = 5,
    alpha = 0.0001,
    only_significant = FALSE,
    selected_gene_ids = NULL,
    biological_reference = NULL
) {
  
  unit <- match.arg(unit)
  
  stopifnot(
    length(min_core) == 1,
    min_core %in% 4:6,
    length(alpha) == 1,
    is.finite(alpha),
    alpha > 0,
    alpha <= 1,
    length(group_order) == 11,
    anyDuplicated(group_order) == 0
  )
  
  if (!is.null(selected_gene_ids)) {
    
    data <- data |>
      dplyr::filter(
        gene_accession_id %in% selected_gene_ids
      )
    
    if (!is.null(biological_reference)) {
      
      biological_reference <- biological_reference |>
        dplyr::filter(
          gene_accession_id %in% selected_gene_ids
        )
    }
  }
  
  coverage <- get_clustering_coverage(
    data,
    unit = unit,
    alpha = alpha,
    biological_reference = biological_reference
  )
  
  coverage <- coverage |>
    dplyr::mutate(
      eligibility = dplyr::case_when(
        
        total_groups == 0 ~
          "No eligible statistical scores",
        
        core_groups < min_core ~
          "Insufficient coverage",
        
        only_significant & !significant ~
          "No significant group",
        
        TRUE ~ "Eligible"
      )
    )
  
  eligibility <- coverage |>
    dplyr::filter(
      eligibility == "Eligible"
    )
  
  selected_scores <- data |>
    dplyr::filter(
      unit_id %in% eligibility$unit_id
    )
  
  # Preserve eligibility information for empty selections
  if (nrow(eligibility) == 0) {
    
    return(list(
      matrix = matrix(
        numeric(0),
        nrow = 0,
        ncol = length(group_order),
        dimnames = list(
          NULL,
          group_order
        )
      ),
      scores = selected_scores,
      eligibility = eligibility,
      coverage = coverage,
      unit = unit
    ))
  }
  
  matrix_data <- selected_scores |>
    dplyr::select(
      unit_id,
      group_name,
      group_score
    ) |>
    tidyr::pivot_wider(
      names_from = group_name,
      values_from = group_score
    ) |>
    dplyr::arrange(unit_id)
  
  missing_groups <- setdiff(
    group_order,
    names(matrix_data)
  )
  
  for (group in missing_groups) {
    matrix_data[[group]] <- NA_real_
  }
  
  score_matrix <- as.matrix(
    matrix_data[
      , group_order,
      drop = FALSE
    ]
  )
  
  rownames(score_matrix) <- matrix_data$unit_id
  
  stopifnot(
    nrow(score_matrix) == nrow(eligibility),
    all(
      rowSums(
        !is.na(
          score_matrix[
            , get_core_group_names(),
            drop = FALSE
          ]
        )
      ) >= min_core
    ),
    all(
      is.finite(
        score_matrix[!is.na(score_matrix)]
      )
    ),
    all(score_matrix >= 0, na.rm = TRUE)
  )
  
  list(
    matrix = score_matrix,
    scores = selected_scores,
    eligibility = eligibility,
    coverage = coverage,
    unit = unit
  )
}


# 7. Hierarchical clustering and summary statistics ----

# Calculate missing-aware Euclidean distances
calculate_group_distances <- function(score_matrix) {
  
  if (nrow(score_matrix) < 2) {
    stop(
      "At least two eligible profiles are required."
    )
  }
  
  shared_groups <- tcrossprod(
    1L * !is.na(score_matrix)
  )
  
  overlap <- shared_groups[
    lower.tri(shared_groups)
  ]
  
  distances <- stats::dist(
    score_matrix,
    method = "euclidean"
  )
  
  stopifnot(
    all(overlap > 0),
    all(is.finite(distances))
  )
  
  list(
    distance = distances,
    minimum_overlap = min(overlap),
    median_overlap = median(overlap),
    maximum_overlap = max(overlap)
  )
}

# Generate hierarchical cluster assignments
run_group_clustering <- function(
    result,
    k = 6,
    linkage = c("ward.D2", "average")
) {
  
  linkage <- match.arg(linkage)
  nr <- nrow(result$matrix)
  
  if (nr < 2) {
    
    stop(
      "Insufficient eligible profiles for clustering."
    )
  }
  
  stopifnot(
    length(k) == 1,
    is.finite(k),
    k == as.integer(k),
    k >= 2,
    k <= nr
  )
  
  distances <- calculate_group_distances(
    result$matrix
  )
  
  if (all(distances$distance == 0)) {
    
    stop(
      paste(
        "All calculated pairwise dissimilarities are zero.",
        "No meaningful separation is available."
      )
    )
  }
  
  cluster_object <- stats::hclust(
    distances$distance,
    method = linkage
  )
  
  assignments <- stats::cutree(
    cluster_object,
    k = k
  )
  
  list(
    clustering = cluster_object,
    assignments = assignments,
    distances = distances,
    linkage = linkage,
    k = k
  )
}

# Generate cluster membership table
get_cluster_membership <- function(
    result,
    clustering
) {
  
  membership <- result$eligibility
  
  membership$cluster <- unname(
    clustering$assignments[
      membership$unit_id
    ]
  )
  
  stopifnot(
    !anyNA(membership$cluster),
    nrow(membership) == nrow(result$matrix)
  )
  
  membership |>
    dplyr::arrange(
      cluster,
      gene_symbol,
      unit_id
    )
}

# Calculate cluster-level summary statistics
get_cluster_summary <- function(
    result,
    clustering
) {
  
  result$scores |>
    dplyr::mutate(
      cluster = unname(
        clustering$assignments[unit_id]
      )
    ) |>
    dplyr::group_by(
      cluster,
      group_name
    ) |>
    dplyr::summarise(
      represented_units = dplyr::n(),
      mean_score = mean(group_score),
      median_score = median(group_score),
      .groups = "drop"
    ) |>
    dplyr::arrange(
      cluster,
      group_name
    )
}


# 8. Heatmap visualisation helpers ----

# Extract hierarchical dendrogram coordinates
get_dendrogram_coordinates <- function(
    tree,
    positions
) {
  
  segments <- list()
  
  traverse <- function(node) {
    
    if (is.leaf(node)) {
      
      return(list(
        x = 0,
        y = unname(
          positions[
            attr(node, "label")
          ]
        )
      ))
    }
    
    children <- lapply(
      node,
      traverse
    )
    
    parent_x <- attr(node, "height")
    
    child_y <- vapply(
      children,
      function(child) child$y,
      numeric(1)
    )
    
    parent_y <- mean(child_y)
    
    for (child in children) {
      
      segments[[length(segments) + 1]] <<-
        data.frame(
          x = child$x,
          y = child$y,
          xend = parent_x,
          yend = child$y
        )
    }
    
    segments[[length(segments) + 1]] <<-
      data.frame(
        x = parent_x,
        y = min(child_y),
        xend = parent_x,
        yend = max(child_y)
      )
    
    list(
      x = parent_x,
      y = parent_y
    )
  }
  
  traverse(tree)
  
  do.call(
    rbind,
    segments
  )
}

# Define consistent cluster annotation colours
get_cluster_colours <- function(k) {
  
  palette <- c(
    "#237C80",
    "#C28B52",
    "#75658F",
    "#477FAD",
    "#729D75",
    "#926D60",
    "#D17C8C",
    "#64748B",
    "#A3A653",
    "#A17BBF"
  )
  
  colours <- if (k <= length(palette)) {
    
    palette[seq_len(k)]
    
  } else {
    
    grDevices::colorRampPalette(palette)(k)
  }
  
  setNames(
    colours,
    seq_len(k)
  )
}

# Determine plot height according to viewing mode
get_cluster_plot_height <- function(
    nr,
    view = c("overview", "detail")
) {
  
  view <- match.arg(view)
  
  if (view == "overview") {
    
    return(
      if (nr <= 10) 460 else 560
    )
  }
  
  max(
    460,
    nr * 20 + 120
  )
}


# 9. Interactive clustered heatmap ----

plot_group_clustering_heatmap <- function(
    result,
    clustering,
    view = c("overview", "detail"),
    selected_cluster = NULL,
    score_cap = 10
) {
  
  view <- match.arg(view)
  
  cluster_object <- clustering$clustering
  k <- clustering$k
  
  # Retrieve hierarchical row order
  row_order <- cluster_object$labels[
    cluster_object$order
  ]
  
  stopifnot(
    setequal(
      row_order,
      rownames(result$matrix)
    )
  )
  
  score_matrix <- result$matrix[
    row_order,
    ,
    drop = FALSE
  ]
  
  # Define matrix dimensions
  nr <- nrow(score_matrix)
  nc <- ncol(score_matrix)
  
  stopifnot(
    nr >= 2,
    nc == 11,
    length(row_order) == nr
  )
  
  assignments <- clustering$assignments[
    row_order
  ]
  
  # Match biological identifiers to matrix rows
  identifiers <- result$eligibility
  
  identifiers <- identifiers[
    match(
      row_order,
      identifiers$unit_id
    ),
    ,
    drop = FALSE
  ]
  
  stopifnot(
    !anyNA(identifiers$unit_id),
    !anyNA(assignments)
  )
  
  row_labels <- identifiers$gene_symbol
  
  # Generate compact knockout model labels
  if (result$unit == "model") {
    
    model_numbers <- ave(
      seq_len(nr),
      identifiers$gene_accession_id,
      FUN = seq_along
    )
    
    model_counts <- ave(
      rep(1L, nr),
      identifiers$gene_accession_id,
      FUN = length
    )
    
    row_labels <- ifelse(
      model_counts > 1,
      paste0(
        row_labels,
        " (M",
        model_numbers,
        ")"
      ),
      row_labels
    )
  }
  
  row_labels <- make.unique(row_labels)
  
  # Select rows without recalculating clustering
  visible_rows <- seq_len(nr)
  
  if (!is.null(selected_cluster)) {
    
    visible_rows <- which(
      assignments == selected_cluster
    )
    
    if (!length(visible_rows)) {
      stop(
        "The selected cluster is unavailable."
      )
    }
  }
  
  first_row <- min(visible_rows)
  last_row <- max(visible_rows)
  visible_count <- length(visible_rows)
  
  y_range <- c(
    last_row + 0.5,
    first_row - 0.5
  )
  
  # Define compact phenotype group labels
  short_labels <- c(
    "Weight" = "Weight",
    "Images" = "Images",
    "Brain" = "Brain",
    "Haematology and immunophenotyping" =
      "Haem.<br>& immunity",
    "Behaviour" = "Behaviour",
    "Clinical chemistry and metabolism" =
      "Clinical<br>chem.",
    "Cardiovascular and respiratory" =
      "Cardio-<br>resp.",
    "Pathology" = "Pathology",
    "Dysmorphology and general observation" =
      "Dysmorph.",
    "Hearing" = "Hearing",
    "Viability and fertility" =
      "Viability<br>& fertility"
  )
  
  phenotype_labels <- unname(
    short_labels[colnames(score_matrix)]
  )
  
  # Construct interactive tooltips
  tooltip_data <- expand.grid(
    unit_id = rownames(score_matrix),
    group_name = colnames(score_matrix),
    stringsAsFactors = FALSE
  ) |>
    dplyr::left_join(
      result$scores |>
        dplyr::select(
          unit_id,
          group_name,
          group_score,
          min_p,
          adjusted_p,
          n_tests,
          unique_parameters,
          uncapped_score
        ),
      by = c(
        "unit_id",
        "group_name"
      )
    )
  
  stopifnot(
    nrow(tooltip_data) == nr * nc
  )
  
  index <- match(
    tooltip_data$unit_id,
    row_order
  )
  
  escape_text <- function(x) {
    
    htmltools::htmlEscape(
      ifelse(
        is.na(x),
        "Not reported",
        x
      )
    )
  }
  
  heading <- paste0(
    "<b>",
    escape_text(
      identifiers$gene_symbol[index]
    ),
    "</b>",
    "<br>Accession: ",
    escape_text(
      identifiers$gene_accession_id[index]
    ),
    "<br>Cluster: ",
    assignments[index],
    "<br>Phenotype group: ",
    escape_text(
      tooltip_data$group_name
    )
  )
  
  if (result$unit == "model") {
    
    heading <- paste0(
      heading,
      "<br>Model: ",
      escape_text(
        identifiers$model_label[index]
      )
    )
  }
  
  tooltip_text <- ifelse(
    
    is.na(tooltip_data$group_score),
    
    paste0(
      heading,
      "<br>Score: Unavailable",
      "<br>No eligible statistical score"
    ),
    
    paste0(
      heading,
      "<br>Group score: ",
      round(
        tooltip_data$group_score,
        4
      ),
      "<br>Uncapped score: ",
      round(
        tooltip_data$uncapped_score,
        4
      ),
      "<br>Minimum p-value: ",
      formatC(
        tooltip_data$min_p,
        format = "e",
        digits = 3
      ),
      "<br>Adjusted p-value: ",
      formatC(
        tooltip_data$adjusted_p,
        format = "e",
        digits = 3
      ),
      "<br>Contributing tests: ",
      tooltip_data$n_tests,
      "<br>Unique parameters: ",
      tooltip_data$unique_parameters
    )
  )
  
  tooltip_matrix <- matrix(
    tooltip_text,
    nrow = nr,
    ncol = nc
  )
  
  # Preserve missing scores using a display-only sentinel
  display_matrix <- score_matrix
  
  display_matrix[
    is.na(display_matrix)
  ] <- -1
  
  # Define statistical colour scale
  zero_position <- 1 / (score_cap + 1)
  
  colour_scale <- list(
    list(0, "#D5D5D5"),
    list(
      zero_position - 0.000001,
      "#D5D5D5"
    ),
    list(
      zero_position,
      "#F2F4F7"
    ),
    list(
      (1 + score_cap * 0.1) / (score_cap + 1),
      "#DCEBEB"
    ),
    list(
      (1 + score_cap * 0.2) / (score_cap + 1),
      "#A7CECF"
    ),
    list(
      (1 + score_cap * 0.4) / (score_cap + 1),
      "#65A9AB"
    ),
    list(
      (1 + score_cap * 0.6) / (score_cap + 1),
      "#237C80"
    ),
    list(1, "#142B40")
  )
  
  # Construct dendrogram coordinates
  coordinates <- get_dendrogram_coordinates(
    as.dendrogram(cluster_object),
    setNames(
      seq_len(nr),
      row_order
    )
  )
  
  dendrogram_x <- as.vector(
    rbind(
      coordinates$x,
      coordinates$xend,
      NA_real_
    )
  )
  
  dendrogram_y <- as.vector(
    rbind(
      coordinates$y,
      coordinates$yend,
      NA_real_
    )
  )
  
  # Construct cluster annotation colour scale
  cluster_colours <- get_cluster_colours(k)
  
  strip_scale <- unlist(
    lapply(
      seq_len(k),
      function(i) {
        
        list(
          list(
            (i - 1) / k,
            unname(cluster_colours[i])
          ),
          list(
            i / k,
            unname(cluster_colours[i])
          )
        )
      }
    ),
    recursive = FALSE
  )
  
  # Configure overview and detailed viewing modes
  show_row_labels <-
    visible_count <= 20 ||
    view == "detail"
  
  row_gap <- if (
    view == "detail" ||
    visible_count <= 20
  ) {
    2
  } else {
    0
  }
  
  plot_height <- get_cluster_plot_height(
    visible_count,
    view = view
  )
  
  # Prepare explicit axis coordinates
  row_positions <- seq_len(nrow(score_matrix))
  column_positions <- seq_len(ncol(score_matrix))
  
  # Construct the interactive Plotly figure
  fig <- plotly::plot_ly() |>
    
    plotly::add_trace(
      x = dendrogram_x,
      y = dendrogram_y,
      type = "scatter",
      mode = "lines",
      xaxis = "x",
      yaxis = "y",
      line = list(
        color = "#64748B",
        width = 1
      ),
      connectgaps = FALSE,
      hoverinfo = "skip",
      showlegend = FALSE,
      inherit = FALSE
    ) |>
    
    plotly::add_trace(
      x = 1,
      y = row_positions,
      z = matrix(
        unname(assignments),
        ncol = 1
      ),
      type = "heatmap",
      xaxis = "x2",
      yaxis = "y",
      colorscale = strip_scale,
      zmin = 0.5,
      zmax = k + 0.5,
      showscale = FALSE,
      ygap = row_gap,
      text = matrix(
        paste0(
          escape_text(
            identifiers$gene_symbol
          ),
          "<br>Cluster: ",
          assignments
        ),
        ncol = 1
      ),
      hoverinfo = "text",
      inherit = FALSE
    ) |>
    
    plotly::add_trace(
      x = column_positions,
      y = row_positions,
      z = display_matrix,
      type = "heatmap",
      xaxis = "x3",
      yaxis = "y",
      colorscale = colour_scale,
      zmin = -1,
      zmax = score_cap,
      showscale = TRUE,
      text = tooltip_matrix,
      hoverinfo = "text",
      xgap = 2,
      ygap = row_gap,
      colorbar = list(
        x = 0.99,
        y = 0.5,
        len = 0.85,
        thickness = 11,
        tickvals = c(
          -1,
          seq(
            0,
            score_cap,
            length.out = 6
          )
        ),
        ticktext = c(
          "NA",
          round(
            seq(
              0,
              score_cap,
              length.out = 6
            ),
            2
          )
        ),
        tickfont = list(
          size = 10
        ),
        title = list(
          text = "Score",
          side = "top"
        )
      ),
      inherit = FALSE
    ) |>
    
    plotly::layout(
      
      height = plot_height,
      autosize = TRUE,
      
      xaxis = list(
        domain = c(0, 0.13),
        anchor = "y",
        autorange = "reversed",
        visible = FALSE,
        fixedrange = TRUE
      ),
      
      xaxis2 = list(
        domain = c(0.14, 0.17),
        anchor = "y",
        range = c(0.5, 1.5),
        visible = FALSE,
        fixedrange = TRUE
      ),
      
      xaxis3 = list(
        domain = c(
          0.18,
          if (show_row_labels) 0.82 else 0.94
        ),
        anchor = "y",
        tickmode = "array",
        tickvals = column_positions,
        ticktext = phenotype_labels,
        tickangle = -45,
        tickfont = list(size = 10),
        range = c(
          0.5,
          nc + 0.5
        ),
        title = "",
        showgrid = FALSE,
        zeroline = FALSE,
        fixedrange = TRUE
      ),
      
      yaxis = list(
        anchor = "x3",
        side = "right",
        range = y_range,
        autorange = FALSE,
        tickmode = "array",
        tickvals = if (show_row_labels) {
          visible_rows
        } else {
          numeric(0)
        },
        ticktext = if (show_row_labels) {
          paste0(
            escape_text(
              row_labels[visible_rows]
            ),
            " (C",
            assignments[visible_rows],
            ")"
          )
        } else {
          character(0)
        },
        showticklabels = show_row_labels,
        tickfont = list(size = 10),
        ticks = "",
        showgrid = FALSE,
        zeroline = FALSE,
        title = "",
        fixedrange = TRUE
      ),
      
      margin = list(
        l = 10,
        r = 60,
        t = 25,
        b = 110
      ),
      
      font = list(
        family = "Arial, sans-serif",
        size = 11,
        color = "#142B40"
      ),
      
      hoverlabel = list(
        bgcolor = "#142B40",
        bordercolor = "#142B40",
        font = list(
          color = "#FFFFFF",
          size = 12
        ),
        align = "left"
      ),
      
      paper_bgcolor = "#FFFFFF",
      plot_bgcolor = "#FFFFFF",
      showlegend = FALSE,
      dragmode = FALSE
    ) |>
    
    plotly::config(
      responsive = TRUE,
      displaylogo = FALSE,
      scrollZoom = FALSE
    )
  
  # Build the widget within the function scope
  plotly::plotly_build(fig)
}

