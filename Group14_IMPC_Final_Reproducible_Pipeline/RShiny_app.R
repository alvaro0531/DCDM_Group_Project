# PHENOME | IMPC
# Group 14 — Interactive phenotypic exploration dashboard

# HOW TO RUN (any computer with R and an internet connection)
#   Option A, no download needed. In the R console:
#     shiny::runApp(source("https://raw.githubusercontent.com/alvaro0531/DCDM_Group_Project/main/RShiny_Dashboard/app.R")$value, launch.browser = TRUE)
#   Option B, from a downloaded or cloned copy: open this file in RStudio and click "Run App",
#     or run shiny::runApp("path/to/RShiny_Dashboard", launch.browser = TRUE)
# The app uses the project files next to this script when they exist (cloned repository)
# and otherwise reads them directly from the group's GitHub repository.

# 0. Packages and file locations ----

# Install any required package that is missing on this computer
required_packages <- c("shiny", "bslib", "plotly", "DT", "dplyr",
                       "tidyr", "ggplot2", "htmltools")
missing_packages <- required_packages[
  !vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)
]
if (length(missing_packages) > 0) {
  install.packages(missing_packages)
}

# Location of the R Shiny project in the group's GitHub repository
github_base <- "https://raw.githubusercontent.com/alvaro0531/DCDM_Group_Project/main/RShiny_Dashboard"

# Path of a project file: the local copy if it exists, otherwise the GitHub copy
project_file <- function(path) {
  if (file.exists(path)) path else paste(github_base, path, sep = "/")
}

# 1. Packages and data preparation ----
library(shiny)
library(bslib)
library(plotly)
library(DT)

# Load reusable functions (local = TRUE keeps them inside this app)
source(project_file("R/data_functions.R"), local = TRUE)

# Read the cleaned data files from the local project folder or from GitHub
# (replaces the load_data() in data_functions.R, which only reads local files)
load_data <- function(filename) {
  read.csv(project_file(file.path("cleaned_data", filename)))
}

# Prepare IMPC data
shiny_data <- prepare_data(
  load_data("Group14_Cleaned_Imputed_Dataset.csv"),
  alpha = 0.0001
)

# Load research-priority gene configuration
priority_panel <- read.csv(
  project_file(file.path("config", "research_priority_genes.csv")),
  stringsAsFactors = FALSE
)

stopifnot(
  "gene_symbol" %in% names(priority_panel),
  nrow(priority_panel) > 0,
  !anyNA(priority_panel$gene_symbol),
  anyDuplicated(priority_panel$gene_symbol) == 0
)

priority_lookup <- unique(
  shiny_data[
    shiny_data$gene_symbol %in% priority_panel$gene_symbol,
    c("gene_symbol", "gene_accession_id")
  ]
)

stopifnot(
  setequal(
    priority_lookup$gene_symbol,
    priority_panel$gene_symbol
  ),
  nrow(priority_lookup) == nrow(priority_panel),
  !anyNA(priority_lookup$gene_accession_id),
  anyDuplicated(priority_lookup$gene_accession_id) == 0
)

priority_gene_ids <- priority_lookup$gene_accession_id

# Visualisation 3: Prepare phenotype-group scores once at startup
cl_reference <- load_group_reference()
cl_data <- prepare_group_data(shiny_data, cl_reference)
cl_gene_scores <- aggregate_group_scores(cl_data$eligible, unit = "gene")
cl_model_scores <- aggregate_group_scores(cl_data$eligible, unit = "model")

# 2. Dashboard theme and components ----

# Dashboard stylesheet (www/styles.css), read locally or from GitHub
dashboard_css <- paste(
  readLines(project_file("www/styles.css"), warn = FALSE, encoding = "UTF-8"),
  collapse = "\n"
)

dashboard_theme <- bs_theme(
  version = 5,
  bg = "#F2F4F7",
  fg = "#142B40",
  primary = "#237C80",
  secondary = "#64748B",
  base_font = font_collection("Inter", "Arial", "sans-serif")
)

# Reusable summary card
metric_card <- function(label, output_id, symbol) {
  div(
    class = "metric-card",
    div(
      style = "color: #237C80; font-size: 18px;",
      icon(symbol)
    ),
    div(
      class = "metric-value",
      textOutput(output_id)
    ),
    div(
      class = "metric-label",
      label
    )
  )
}

# Reusable statistical coverage indicator
coverage_card <- function(label, output_id, colour) {
  div(
    class = "coverage-card",
    div(
      class = "coverage-value",
      style = paste0("color: ", colour, ";"),
      textOutput(output_id)
    ),
    div(
      class = "coverage-label",
      label
    )
  )
}

# 2.1. Overview and landing page components ----

# Calculate overview statistics directly from the loaded data
home_metric <- function(label, value, symbol) {
  div(class = "home-metric",
      icon(symbol),
      tags$strong(format(value, big.mark = ",", scientific = FALSE, trim = TRUE)),
      tags$span(label))
}

# Reusable exploration card
home_module <- function(id, title, description, symbol) {
  actionButton(
    id,
    label = tagList(
      span(
        class = "home-module-content",
        style = paste(
          "display: flex; flex-direction: column;",
          "align-items: flex-start; flex: 1 1 auto;",
          "width: 100%; gap: 12px; min-width: 0;"
        ),
        span(class = "home-module-icon", icon(symbol)),
        span(
          class = "home-module-title",
          style = paste(
            "display: block; width: 100%; font-family: inherit;",
            "font-size: 21px; font-weight: 650; line-height: 1.3;"
          ),
          title
        ),
        span(
          class = "home-module-description",
          style = paste(
            "display: block; width: 100%; font-family: inherit;",
            "font-size: 15px; font-weight: 400; line-height: 1.6;"
          ),
          description
        ),
        span(class = "home-module-link", "Explore", icon("arrow-right"))
      )
    ),
    class = "home-module",
    style = "height: 100%; min-height: 230px; font-family: inherit;"
  )
}

# Decorative DNA illustration generated locally; no external assets
home_dna <- function() {
  y <- seq(12, 208, length.out = 100)
  x <- 90 + 52 * sin(seq(0, 7.2, length.out = 100))
  points <- function(x) paste(sprintf("%.2f,%.2f", x, y), collapse = " ")
  idx <- seq(1, 100, length.out = 20)
  svg_tag <- function(name, ...) htmltools::tag(name, list(...))
  svg_tag("svg", viewBox = "0 0 180 220", role = "presentation", `aria-hidden` = "true",
          lapply(round(idx), function(i) svg_tag("line", x1 = x[i], x2 = 180-x[i], y1 = y[i], y2 = y[i], stroke = "#82C7C8", `stroke-opacity` = .5, `stroke-width` = 1.4)),
          svg_tag("polyline", points = points(x), fill = "none", stroke = "#82C7C8", `stroke-width` = 2.5),
          svg_tag("polyline", points = points(180-x), fill = "none", stroke = "#527F9B", `stroke-width` = 2.5),
          lapply(round(idx), function(i) tagList(
            svg_tag("circle", cx = x[i], cy = y[i], r = 3, fill = "#A3DFDE"),
            svg_tag("circle", cx = 180-x[i], cy = y[i], r = 3, fill = "#6998B1")
          ))
  )
}

home_panel <- nav_panel(
  "Overview", value = "overview", icon = icon("house"),
  div(class = "phenome-home",
      div(class = "home-hero",
          div(class = "home-hero-copy",
              div(class = "home-kicker", "INTEGRATIVE MOUSE PHENOTYPING"),
              tags$h1("Explore the relationship between genes and phenotypes."),
              tags$p("An interactive analytical dashboard for investigating knockout models, phenotypic associations and shared patterns of statistical evidence."),
              actionButton("home_start", tagList("Start exploring", icon("arrow-right")), class = "home-start")
          ),
          div(class = "home-illustration", home_dna())
      ),
      div(class = "home-metrics",
          home_metric("Analysis records", nrow(shiny_data), "database"),
          home_metric("Unique genes", dplyr::n_distinct(shiny_data$gene_accession_id, na.rm = TRUE), "dna"),
          home_metric("Knockout models", dplyr::n_distinct(shiny_data$gene_accession_id, shiny_data$model_label), "mouse"),
          home_metric("Phenotype groups", nrow(cl_reference$groups), "layer-group")
      ),
      div(class = "home-section",
          tags$h2("Explore the data", style = "margin-bottom: 20px;"),
          div(class = "home-modules",
              home_module("home_gene", "Gene Explorer", "Explore phenotypes associated with a selected knockout model.", "dna"),
              home_module("home_phenotype", "Phenotype Explorer", "Identify knockout models associated with a selected phenotype.", "chart-bar"),
              home_module("home_cluster", "Gene Clustering", "Explore similarities in phenotypic profiles across genes.", "project-diagram")
          )
      ),
      div(class = "home-method",
          icon("shield-halved"),
          div(tags$h3("Designed for transparent analysis"),
              tags$p("Quality-controlled data, reproducible workflows, configurable statistical thresholds and transparent missing-score handling. Statistical scores represent evidence, not effect magnitude or direction."))
      ),
      div(class = "home-footer", tags$strong("PHENOME | IMPC"),
          tags$span("King's College London · MSc Applied Bioinformatics"),
          tags$span("Data Cleaning and Data Management · Group 14"))
  )
)

# 3. Dashboard user interface ----
ui <- page_navbar(
  
  title = div(class = "phenome-brand", icon("dna"),
              div(span(class = "phenome-brand-name", "PHENOME | IMPC"),
                  span(class = "phenome-brand-subtitle", "PHENOTYPIC DATA EXPLORATION"))),
  id = "main_nav",
  selected = "overview",
  theme = dashboard_theme,
  bg = "#142B40",
  inverse = TRUE,
  fillable = FALSE,
  
  # Stylesheet included directly in the page, read locally or from GitHub
  header = tags$head(
    tags$style(HTML(dashboard_css))
  ),
  
  # 3.1. Overview interface ----
  home_panel,
  
  # 3.2. Gene Explorer interface ----
  nav_panel(
    "Gene Explorer",
    value = "gene_explorer",
    icon = icon("dna"),
    
    layout_sidebar(
      fillable = FALSE,
      
      sidebar = sidebar(
        width = 300,
        
        title = span(
          class = "filter-heading",
          icon("sliders"),
          span("Selection & filters")
        ),
        
        div(
          class = "sidebar-section-heading",
          "Biological selection"
        ),
        
        radioButtons(
          "gene_scope",
          "Gene selection mode",
          choices = c(
            "All available genes" = "all",
            "Research-priority genes" = "priority"
          ),
          selected = "all"
        ),
        
        div(
          class = "method-note",
          textOutput("gene_scope_note")
        ),
        
        selectizeInput(
          "gene",
          "Knockout gene",
          choices = NULL
        ),
        
        selectizeInput(
          "model",
          "Knockout model",
          choices = NULL,
          options = list(
            render = I("{
              item: function(item, escape) {
                return '<div style=\"white-space: normal; overflow-wrap: anywhere;\">' +
                  escape(item.label) + '</div>';
              },
              option: function(item, escape) {
                return '<div style=\"white-space: normal; overflow-wrap: anywhere;\">' +
                  escape(item.label) + '</div>';
              }
            }"),
            valueField = "value",
            labelField = "label",
            searchField = "label"
          )
        ),
        
        tags$hr(),
        
        div(
          class = "sidebar-section-heading",
          "Statistical settings"
        ),
        
        selectInput(
          "alpha",
          "Significance threshold",
          choices = c(
            "IMPC convention (p < 0.0001)" = "0.0001",
            "Conventional exploratory (p < 0.05)" = "0.05"
          ),
          selected = "0.0001",
          selectize = FALSE
        ),
        
        selectInput(
          "status",
          "Statistical results",
          choices = c(
            "All results",
            "Significant",
            "Non-significant",
            "Reported zero",
            "Missing"
          )
        ),
        
        tags$hr(),
        
        div(
          class = "method-note",
          icon("circle-info"),
          "Threshold selection changes statistical classifications, not the original p-values."
        )
      ),
      
      div(
        class = "section-eyebrow",
        "01 / Gene Explorer"
      ),
      
      h2(
        "Gene-specific phenotype associations",
        style = "font-size: 32px; margin-bottom: 4px;"
      ),
      
      div(
        class = "page-description",
        "Identify phenotypes associated with a selected knockout model."
      ),
      
      # Selected biological model
      card(
        fill = FALSE,
        
        div(
          class = "section-eyebrow",
          "Selected knockout model"
        ),
        
        h3(
          textOutput("selected_gene"),
          style = "margin: 8px 0;"
        ),
        
        div(
          class = "section-description",
          style = "overflow-wrap: anywhere;",
          textOutput("selected_model")
        ),
        
        div(
          class = "method-note",
          textOutput("threshold_note")
        )
      ),
      
      # Compact summary cards
      layout_columns(
        col_widths = c(4, 4, 4),
        
        metric_card(
          "Phenotypes tested",
          "n_phenotypes",
          "chart-line"
        ),
        
        metric_card(
          "Grouped significant results",
          "n_significant",
          "chart-bar"
        ),
        
        metric_card(
          "Analysis records",
          "n_analyses",
          "database"
        )
      ),
      
      # Statistical coverage panel
      card(
        fill = FALSE,
        card_header("Statistical Result Coverage"),
        
        div(
          class = "section-description",
          "Distribution of original analysis records."
        ),
        
        uiOutput("coverage_bar"),
        
        layout_columns(
          col_widths = c(3, 3, 3, 3),
          
          coverage_card(
            "Significant",
            "coverage_significant",
            "#237C80"
          ),
          
          coverage_card(
            "Non-significant",
            "coverage_nonsignificant",
            "#64748B"
          ),
          
          coverage_card(
            "Reported zero",
            "coverage_zero",
            "#986B35"
          ),
          
          coverage_card(
            "Missing",
            "coverage_missing",
            "#75658F"
          )
        ),
        
        div(
          class = "method-note",
          icon("circle-info"),
          "Missing and reported-zero p-values remain
          available in the results table but are excluded
          from the numerical plot."
        )
      ),
      
      # Phenotypic association profile
      card(
        fill = FALSE,
        card_header("Phenotypic Association Profile"),
        
        div(
          class = "section-description",
          "Ranked statistical evidence across tested phenotypes."
        ),
        
        div(
          class = "method-note",
          textOutput("plot_threshold_note")
        ),
        
        div(
          class = "plot-scroll",
          uiOutput("gene_plot_container")
        ),
        
        tags$hr(),
        
        div(
          class = "method-note",
          icon("circle-info"),
          "Transformed p-values represent statistical
          evidence, not the magnitude or direction
          of phenotypic effects."
        )
      ),
      
      # Interactive analysis results table
      card(
        fill = FALSE,
        card_header("Detailed Phenotype Results"),
        
        div(
          class = "section-description",
          "Search, sort and export individual analysis records."
        ),
        
        div(
          style = "margin: 8px 0 16px;",
          downloadButton(
            "download_results",
            "Download results (CSV)"
          )
        ),
        
        DTOutput("results_table"),
        
        div(
          class = "method-note",
          style = "margin-top: 12px;",
          "All matching records are retained. CSV export
          includes all records matching the sidebar
          filters and the active significance threshold."
        )
      ),
      
      # Dashboard footer
      div(
        class = "method-note",
        style = paste(
          "text-align: center;",
          "padding: 16px 0;",
          "border-top: 1px solid #E2E8F0;"
        ),
        "PHENOME | IMPC — Group 14",
        tags$br(),
        "Data Cleaning and Data Management · King's College London"
      )
    )
  ),
  
  # 3.3. Phenotype Explorer interface ----
  nav_panel(
    "Phenotype Explorer",
    value = "phenotype_explorer",
    icon = icon("chart-bar"),
    
    layout_sidebar(
      fillable = FALSE,
      
      sidebar = sidebar(
        width = 300,
        
        title = span(
          class = "filter-heading",
          icon("sliders"),
          span("Selection & filters")
        ),
        
        div(
          class = "sidebar-section-heading",
          "Biological selection"
        ),
        
        radioButtons(
          "ph_gene_scope",
          "Gene selection mode",
          choices = c(
            "All available genes" = "all",
            "Research-priority genes" = "priority"
          ),
          selected = "all"
        ),
        
        div(
          class = "method-note",
          textOutput("ph_scope_note"),
          textOutput("ph_available_count")
        ),
        
        selectizeInput(
          "ph_id",
          "Phenotype",
          choices = NULL
        ),
        
        selectInput(
          "ph_stage",
          "Mouse life stage",
          choices = "All stages"
        ),
        
        tags$hr(),
        
        div(
          class = "sidebar-section-heading",
          "Statistical settings"
        ),
        
        selectInput(
          "ph_alpha",
          "Significance threshold",
          choices = c(
            "IMPC convention (p < 0.0001)" = "0.0001",
            "Conventional exploratory (p < 0.05)" = "0.05"
          ),
          selected = "0.0001",
          selectize = FALSE
        ),
        
        selectInput(
          "ph_status",
          "Statistical results",
          choices = c(
            "All results",
            "Significant",
            "Non-significant",
            "Reported zero",
            "Missing"
          )
        ),
        
        tags$hr(),
        
        div(
          class = "method-note",
          icon("circle-info"),
          "Threshold selection changes statistical classifications, not the original p-values."
        )
      ),
      
      div(
        class = "section-eyebrow",
        "02 / Phenotype Explorer"
      ),
      
      h2(
        "Phenotype-specific knockout associations",
        style = "font-size: 32px; margin-bottom: 4px;"
      ),
      
      div(
        class = "page-description",
        "Identify gene knockouts associated with a selected phenotype."
      ),
      
      # Selected phenotype
      card(
        fill = FALSE,
        
        div(
          class = "section-eyebrow",
          "Selected phenotype"
        ),
        
        h3(
          textOutput("ph_name"),
          style = "margin: 8px 0;"
        ),
        
        div(
          class = "section-description",
          textOutput("ph_parameter")
        ),
        
        div(
          class = "method-note",
          textOutput("ph_threshold")
        ),
        
        div(
          class = "method-note",
          textOutput("ph_active_panel")
        )
      ),
      
      # Phenotype summary cards
      layout_columns(
        col_widths = c(4, 4, 4),
        
        metric_card(
          "Knockout models",
          "ph_models",
          "dna"
        ),
        
        metric_card(
          "Grouped significant results",
          "ph_significant",
          "chart-bar"
        ),
        
        metric_card(
          "Analysis records",
          "ph_records",
          "database"
        )
      ),
      
      # Statistical coverage panel
      card(
        fill = FALSE,
        card_header("Statistical Result Coverage"),
        
        div(
          class = "section-description",
          "Original analysis records for the selected phenotype,
          gene panel and life stage, before statistical status filtering."
        ),
        
        uiOutput("ph_coverage_bar"),
        
        layout_columns(
          col_widths = c(3, 3, 3, 3),
          
          coverage_card(
            "Significant",
            "ph_cov_sig",
            "#237C80"
          ),
          
          coverage_card(
            "Non-significant",
            "ph_cov_non",
            "#64748B"
          ),
          
          coverage_card(
            "Reported zero",
            "ph_cov_zero",
            "#986B35"
          ),
          
          coverage_card(
            "Missing",
            "ph_cov_missing",
            "#75658F"
          )
        ),
        
        div(
          class = "method-note",
          icon("circle-info"),
          "Summary cards and coverage reflect the selected
          gene panel and life stage before status filtering.
          Missing and reported-zero p-values are retained
          in the table but not plotted."
        )
      ),
      
      # Knockout association dot plot
      card(
        fill = FALSE,
        card_header("Knockout Association Profile"),
        
        div(
          class = "section-description",
          "Models ranked by their strongest displayed statistical
          score. Numbered labels distinguish models of the same gene."
        ),
        
        div(
          class = "method-note",
          textOutput("ph_cutoff")
        ),
        
        div(
          class = "plot-scroll",
          uiOutput("ph_plot_container")
        ),
        
        tags$hr(),
        
        div(
          class = "method-note",
          icon("circle-info"),
          "Scores measure statistical evidence, not effect
          magnitude or direction. Distinct results may overlap
          at identical coordinates; all original records remain
          in the table."
        )
      ),
      
      # Detailed knockout results
      card(
        fill = FALSE,
        card_header("Detailed Knockout Results"),
        
        div(
          class = "section-description",
          "Search, sort and export individual analysis records."
        ),
        
        div(
          style = "margin: 8px 0 16px;",
          downloadButton(
            "ph_download",
            "Download results (CSV)"
          )
        ),
        
        DTOutput("ph_table"),
        
        div(
          class = "method-note",
          "CSV export includes all records matching the sidebar
          filters, regardless of table search or pagination."
        )
      ),
      
      # Unresolved parameter records
      card(
        fill = FALSE,
        card_header("Unresolved Parameter Records"),
        
        div(
          class = "section-description",
          textOutput("ph_unresolved_note")
        ),
        
        div(
          class = "method-note",
          "These records cannot be reliably assigned to a
          parameter ID. They are not combined by phenotype
          name and are excluded from the comparative plot."
        ),
        
        checkboxInput(
          "ph_show_unresolved",
          "Show unresolved records",
          FALSE
        ),
        
        conditionalPanel(
          "input.ph_show_unresolved",
          
          downloadButton(
            "ph_unresolved_download",
            "Download unresolved records (CSV)"
          ),
          
          DTOutput("ph_unresolved_table")
        )
      ),
      
      # Dashboard footer
      div(
        class = "method-note",
        style = paste(
          "text-align: center;",
          "padding: 16px 0;",
          "border-top: 1px solid #E2E8F0;"
        ),
        "PHENOME | IMPC — Group 14",
        tags$br(),
        "Data Cleaning and Data Management · King's College London"
      )
    )
  ),
  
  # 3.4. Gene Clustering interface ----
  nav_panel(
    "Gene Clustering",
    value = "gene_clustering",
    icon = icon("project-diagram"),
    layout_sidebar(
      fillable = FALSE,
      sidebar = sidebar(
        width = 300,
        title = span(class = "filter-heading", icon("sliders"),
                     span("Selection & filters")),
        div(class = "sidebar-section-heading", "Biological selection"),
        radioButtons("cl_scope", "Gene selection mode",
                     choices = c("All available genes" = "all",
                                 "Research-priority genes" = "priority"),
                     selected = "all"),
        selectInput("cl_unit", "Clustering unit",
                    choices = c("Knockout models" = "model", "Genes" = "gene"),
                    selected = "model", selectize = FALSE),
        tags$hr(),
        div(class = "sidebar-section-heading", "Clustering settings"),
        selectInput("cl_min_core", "Minimum core groups (of six)",
                    choices = c(4, 5, 6), selected = 5, selectize = FALSE),
        selectInput("cl_linkage", "Hierarchical linkage",
                    choices = c("Ward.D2 (exploratory)" = "ward.D2",
                                "Average linkage" = "average"),
                    selectize = FALSE),
        selectInput("cl_alpha", "Adjusted p-value threshold",
                    choices = c("Strict (p < 0.0001)" = "0.0001",
                                "Exploratory (p < 0.05)" = "0.05"),
                    selectize = FALSE),
        checkboxInput("cl_sig", "Require at least one significant group", FALSE),
        uiOutput("cl_k_control"),
        div(class = "method-note", "Ward.D2 is exploratory with pairwise missing-aware distances; average linkage is an alternative. Scores measure statistical evidence, not effect magnitude or direction.")
      ),
      div(class = "section-eyebrow", "03 / Gene Clustering"),
      h2("Explore phenotypic similarities", style = "font-size: 32px; margin-bottom: 4px;"),
      div(class = "page-description", "Compare patterns of statistical evidence across eleven phenotype groups."),
      layout_columns(col_widths = c(4, 4, 4),
                     metric_card("Eligible profiles", "cl_n", "dna"),
                     metric_card("Phenotype groups", "cl_groups", "chart-bar"),
                     metric_card("Active clusters", "cl_n_clusters", "project-diagram")
      ),
      card(fill = FALSE,
           card_header("Clustered Phenotype Profiles"),
           div(class = "section-description", textOutput("cl_note")),
           layout_columns(col_widths = c(6, 6),
                          radioButtons("cl_view", "Viewing mode",
                                       choices = c("Overview" = "overview", "Detailed" = "detail"),
                                       selected = "overview", inline = TRUE),
                          uiOutput("cl_cluster_control")
           ),
           uiOutput("cl_plot_container"),
           uiOutput("cl_legend"),
           div(class = "method-note", "Grey cells indicate no eligible statistical score, not necessarily an untested phenotype. Cluster exploration retains original assignments. Hover for group scores, adjusted p-values and contributing tests.")
      ),
      card(fill = FALSE,
           card_header("Cluster Membership"),
           div(class = "section-description", "Search profiles and inspect their original cluster assignments. The cluster selection also filters this table."),
           downloadButton("cl_download", "Download membership (CSV)"),
           DTOutput("cl_membership")
      ),
      card(fill = FALSE,
           card_header("Cluster Statistical Summary"),
           div(class = "section-description", "Mean and median scores are calculated using observed scores only; represented profiles are reported for each group."),
           downloadButton("cl_score_download", "Download group scores (CSV)"),
           DTOutput("cl_summary")
      ),
      card(fill = FALSE,
           card_header("Clustering Eligibility and Coverage"),
           div(class = "section-description", textOutput("cl_coverage_note")),
           checkboxInput("cl_show_coverage", "Show eligibility details", FALSE),
           conditionalPanel("input.cl_show_coverage", DTOutput("cl_coverage"))
      ),
      div(class = "method-note", style = "text-align:center; padding:16px 0; border-top:1px solid #E2E8F0;",
          "PHENOME | IMPC — Group 14", tags$br(),
          "Data Cleaning and Data Management · King's College London")
    )
  )
)

# 4. Reactive server functionality ----
server <- function(input, output, session) {
  
  # 4.1. Overview navigation ----
  observeEvent(input$home_start, nav_select("main_nav", "gene_explorer", session = session))
  observeEvent(input$home_gene, nav_select("main_nav", "gene_explorer", session = session))
  observeEvent(input$home_phenotype, nav_select("main_nav", "phenotype_explorer", session = session))
  observeEvent(input$home_cluster, nav_select("main_nav", "gene_clustering", session = session))
  
  # 4.2. Gene Explorer server ----
  
  # Prepare complete gene selector
  genes <- unique(shiny_data[, c(
    "gene_accession_id", "gene_symbol"
  )])
  
  genes <- genes[order(genes$gene_symbol), ]
  
  # Determine available genes
  available_genes <- reactive({
    
    req(input$gene_scope)
    
    if (input$gene_scope == "priority") {
      
      return(
        genes[
          genes$gene_accession_id %in% priority_gene_ids,
          ,
          drop = FALSE
        ]
      )
    }
    
    genes
  })
  
  # Populate gene selector according to selection mode
  observeEvent(input$gene_scope, {
    
    available <- available_genes()
    
    current_gene <- isolate(input$gene)
    
    selected_gene <- if (
      length(current_gene) == 1 &&
      current_gene %in% available$gene_accession_id
    ) {
      current_gene
    } else {
      available$gene_accession_id[1]
    }
    
    freezeReactiveValue(input, "gene")
    
    updateSelectizeInput(
      session,
      "gene",
      choices = setNames(
        available$gene_accession_id,
        available$gene_symbol
      ),
      selected = selected_gene,
      server = TRUE
    )
  })
  
  # Display available gene coverage
  output$gene_scope_note <- renderText({
    
    paste(
      format(
        nrow(available_genes()),
        big.mark = ","
      ),
      if (input$gene_scope == "priority") {
        "research-priority genes available"
      } else {
        "genes available"
      }
    )
  })
  
  # Update available knockout models
  observeEvent(input$gene, {
    
    req(input$gene)
    
    models <- unique(shiny_data$model_label[
      shiny_data$gene_accession_id %in% input$gene
    ])
    
    models <- sort(models)
    
    req(length(models) > 0)
    
    freezeReactiveValue(input, "model")
    
    updateSelectizeInput(
      session,
      "model",
      choices = models,
      selected = models[1],
      server = TRUE
    )
  })
  
  # Retrieve the selected significance threshold
  significance_threshold <- reactive({
    
    req(input$alpha)
    
    as.numeric(input$alpha)
  })
  
  # Retrieve and classify the selected knockout model
  selected_data <- reactive({
    
    req(input$gene, input$model)
    
    req(
      input$gene %in%
        available_genes()$gene_accession_id
    )
    
    data <- subset(
      shiny_data,
      gene_accession_id == input$gene &
        model_label == input$model
    )
    
    req(nrow(data) > 0)
    
    prepare_data(
      data,
      alpha = significance_threshold()
    )
  })
  
  # Apply statistical filters
  filtered_data <- reactive({
    
    data <- selected_data()
    
    req(input$status)
    
    if (input$status != "All results") {
      
      data <- subset(
        data,
        significance == input$status
      )
    }
    
    data
  })
  
  # Display selected biological model
  output$selected_gene <- renderText({
    
    req(nrow(selected_data()) > 0)
    
    unique(selected_data()$gene_symbol)[1]
  })
  
  output$selected_model <- renderText({
    
    req(selected_data())
    
    input$model
  })
  
  # Display active significance threshold
  output$threshold_note <- renderText({
    
    paste0(
      "Active significance threshold: p < ",
      format(
        significance_threshold(),
        scientific = FALSE
      )
    )
  })
  
  output$plot_threshold_note <- renderText({
    
    paste0(
      "Gold dashed line: p = ",
      format(
        significance_threshold(),
        scientific = FALSE
      ),
      " | Transformed cutoff = ",
      round(
        -log10(significance_threshold()),
        3
      )
    )
  })
  
  # Dynamic summary statistics
  output$n_phenotypes <- renderText({
    
    length(unique(na.omit(
      selected_data()$parameter_id
    )))
  })
  
  output$n_significant <- renderText({
    
    sum(
      group_phenotypes(selected_data())$significance ==
        "Significant"
    )
  })
  
  output$n_analyses <- renderText({
    
    nrow(selected_data())
  })
  
  # Statistical coverage of original analysis records
  coverage_counts <- reactive({
    
    categories <- c(
      "Significant",
      "Non-significant",
      "Reported zero",
      "Missing"
    )
    
    table(
      factor(
        selected_data()$significance,
        levels = categories
      )
    )
  })
  
  output$coverage_significant <- renderText({
    
    as.integer(coverage_counts()["Significant"])
  })
  
  output$coverage_nonsignificant <- renderText({
    
    as.integer(coverage_counts()["Non-significant"])
  })
  
  output$coverage_zero <- renderText({
    
    as.integer(coverage_counts()["Reported zero"])
  })
  
  output$coverage_missing <- renderText({
    
    as.integer(coverage_counts()["Missing"])
  })
  
  # Proportional statistical coverage bar
  output$coverage_bar <- renderUI({
    
    counts <- coverage_counts()
    
    req(sum(counts) > 0)
    
    percentages <- as.numeric(counts) /
      sum(counts) * 100
    
    colours <- c(
      "#237C80",
      "#94A3B8",
      "#C28B52",
      "#A99BC2"
    )
    
    div(
      style = paste(
        "display: flex;",
        "height: 10px;",
        "border-radius: 20px;",
        "overflow: hidden;",
        "margin: 10px 0 16px;",
        "background-color: #E2E8F0;"
      ),
      
      lapply(seq_along(counts), function(i) {
        
        div(
          title = paste0(
            names(counts)[i], ": ",
            counts[i], " records (",
            round(percentages[i], 1), "%)"
          ),
          
          style = paste0(
            "width: ", percentages[i], "%;",
            "background-color: ", colours[i], ";"
          )
        )
      })
    )
  })
  
  # Calculate dynamic plot height
  plot_height <- reactive({
    
    data <- group_phenotypes(filtered_data())
    
    n_results <- sum(is.finite(data$score))
    
    max(450, n_results * 34 + 120)
  })
  
  # Dynamic plot container
  output$gene_plot_container <- renderUI({
    
    plotlyOutput(
      "gene_plot",
      height = paste0(plot_height(), "px"),
      fill = FALSE
    )
  })
  
  # Interactive phenotypic association plot
  output$gene_plot <- renderPlotly({
    
    data <- filtered_data()
    
    validate(need(
      nrow(data) > 0,
      "No analysis records match the selected filter."
    ))
    
    validate(need(
      any(is.finite(data$score)),
      paste(
        "The selected records do not have finite",
        "statistical scores and cannot be plotted.",
        "Refer to the statistical coverage panel",
        "and detailed results table."
      )
    ))
    
    p <- plot_gene_profile(
      data,
      alpha = significance_threshold()
    ) +
      ggplot2::labs(
        title = NULL,
        x = "-log10(p-value)"
      ) +
      ggplot2::theme(
        text = ggplot2::element_text(
          family = "sans",
          colour = "#142B40"
        ),
        axis.text = ggplot2::element_text(
          colour = "#475569",
          size = 10
        ),
        axis.title.x = ggplot2::element_text(
          margin = ggplot2::margin(t = 12)
        ),
        panel.grid.major.x = ggplot2::element_line(
          colour = "#E2E8F0",
          linewidth = 0.4
        ),
        plot.background = ggplot2::element_rect(
          fill = "#FFFFFF",
          colour = NA
        ),
        panel.background = ggplot2::element_rect(
          fill = "#FFFFFF",
          colour = NA
        ),
        legend.position = "top"
      )
    
    fig <- ggplotly(
      p,
      tooltip = "text",
      height = plot_height()
    )
    
    fig <- plotly_build(fig)
    
    for (i in seq_along(fig$x$data)) {
      
      if (isTRUE(fig$x$data[[i]]$mode == "markers")) {
        
        fig$x$data[[i]]$marker$size <- 7
      }
    }
    
    fig |>
      plotly::layout(
        paper_bgcolor = "#FFFFFF",
        plot_bgcolor = "#FFFFFF",
        font = list(
          family = "Arial, sans-serif",
          color = "#142B40"
        ),
        legend = list(
          orientation = "h",
          x = 0,
          y = 1.03,
          xanchor = "left",
          yanchor = "bottom"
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
        margin = list(
          t = 65,
          b = 80,
          r = 30
        ),
        xaxis = list(
          automargin = TRUE
        ),
        yaxis = list(
          automargin = TRUE
        )
      ) |>
      plotly::config(
        displaylogo = FALSE
      )
  })
  
  # Prepare individual analysis records for the table
  table_data <- reactive({
    
    data <- filtered_data()[, c(
      "analysis_id",
      "parameter_name",
      "parameter_id",
      "mouse_life_stage",
      "p_value",
      "score",
      "significance"
    )]
    
    names(data) <- c(
      "Analysis ID",
      "Phenotype",
      "Parameter ID",
      "Life stage",
      "P-value",
      "Statistical score",
      "Statistical status"
    )
    
    data
  })
  
  # Interactive results table
  output$results_table <- renderDT({
    
    datatable(
      table_data(),
      rownames = FALSE,
      escape = TRUE,
      selection = "none",
      class = "stripe hover compact",
      options = list(
        pageLength = 10,
        lengthMenu = c(10, 25, 50, 100),
        scrollX = TRUE,
        autoWidth = TRUE,
        order = list(),
        language = list(
          search = "Search records:",
          emptyTable =
            "No records match the selected filter."
        )
      )
    ) |>
      formatSignif(
        columns = "P-value",
        digits = 4
      ) |>
      formatRound(
        columns = "Statistical score",
        digits = 3
      ) |>
      formatStyle(
        "Statistical status",
        color = styleEqual(
          c(
            "Significant",
            "Non-significant",
            "Reported zero",
            "Missing"
          ),
          c(
            "#237C80",
            "#64748B",
            "#986B35",
            "#75658F"
          )
        ),
        fontWeight = "bold"
      )
    
  }, server = TRUE)
  
  # Download original filtered analysis records
  output$download_results <- downloadHandler(
    
    filename = function() {
      
      gene <- unique(selected_data()$gene_symbol)[1]
      
      paste0(
        "PHENOME_",
        gene,
        "_results.csv"
      )
    },
    
    content = function(file) {
      
      data <- filtered_data()
      
      data$significance_threshold <- rep(
        significance_threshold(),
        nrow(data)
      )
      
      data$gene_selection_mode <- rep(
        input$gene_scope,
        nrow(data)
      )
      
      write.csv(
        data,
        file,
        row.names = FALSE,
        na = "NA"
      )
    }
  )
  
  # 4.3. Phenotype Explorer server ----
  
  # Separate valid and unresolved parameter records
  ph_parts <- split_phenotype_records(shiny_data)
  
  # Prepare all phenotype options
  ph_choices <- get_phenotype_choices(shiny_data)
  
  # Prepare research-priority phenotype records
  ph_priority_data <- ph_parts$valid[
    ph_parts$valid$gene_accession_id %in% priority_gene_ids,
    ,
    drop = FALSE
  ]
  
  # Prepare research-priority phenotype options
  ph_priority_choices <- get_phenotype_choices(
    ph_priority_data
  )
  
  # Validate available phenotype choices
  stopifnot(
    length(ph_choices) > 0,
    length(ph_priority_choices) > 0,
    anyDuplicated(unname(ph_choices)) == 0,
    anyDuplicated(unname(ph_priority_choices)) == 0,
    all(
      unname(ph_priority_choices) %in%
        unname(ph_choices)
    )
  )
  
  # Determine available phenotypes for selected gene panel
  available_phenotypes <- reactive({
    
    req(input$ph_gene_scope)
    
    if (input$ph_gene_scope == "priority") {
      
      return(ph_priority_choices)
    }
    
    ph_choices
  })
  
  # Dynamically update the phenotype selector
  observeEvent(input$ph_gene_scope, {
    
    choices <- available_phenotypes()
    
    req(length(choices) > 0)
    
    current_phenotype <- isolate(input$ph_id)
    
    selected_phenotype <- if (
      length(current_phenotype) == 1 &&
      current_phenotype %in% unname(choices)
    ) {
      
      current_phenotype
      
    } else if (
      "IMPC_EYE_012_001" %in% unname(choices)
    ) {
      
      "IMPC_EYE_012_001"
      
    } else {
      
      unname(choices)[1]
    }
    
    freezeReactiveValue(input, "ph_id")
    
    updateSelectizeInput(
      session,
      "ph_id",
      choices = choices,
      selected = selected_phenotype,
      server = TRUE
    )
  })
  
  # Display available gene panel
  output$ph_scope_note <- renderText({
    
    req(input$ph_gene_scope)
    
    if (input$ph_gene_scope == "priority") {
      
      paste(
        length(priority_gene_ids),
        "research-priority genes in panel"
      )
      
    } else {
      
      paste(
        format(
          dplyr::n_distinct(
            shiny_data$gene_accession_id
          ),
          big.mark = ","
        ),
        "genes available"
      )
    }
  })
  
  # Display number of available phenotype options
  output$ph_available_count <- renderText({
    
    paste(
      format(
        length(available_phenotypes()),
        big.mark = ","
      ),
      "phenotype options available"
    )
  })
  
  # Display active gene panel
  output$ph_active_panel <- renderText({
    
    req(input$ph_gene_scope)
    
    if (input$ph_gene_scope == "priority") {
      
      paste0(
        "Gene panel: Research-priority genes (",
        paste(
          sort(priority_panel$gene_symbol),
          collapse = ", "
        ),
        ")"
      )
      
    } else {
      
      "Gene panel: All available genes"
    }
  })
  
  # Independent significance threshold
  ph_alpha <- reactive({
    
    req(input$ph_alpha)
    
    as.numeric(input$ph_alpha)
  })
  
  # Retrieve all records for selected phenotype
  ph_reference <- reactive({
    
    req(input$ph_id)
    
    req(
      input$ph_id %in%
        unname(available_phenotypes())
    )
    
    data <- ph_parts$valid[
      ph_parts$valid$parameter_id == input$ph_id,
      ,
      drop = FALSE
    ]
    
    req(nrow(data) > 0)
    
    prepare_data(
      data,
      alpha = ph_alpha()
    )
  })
  
  # Apply research-priority gene filtering
  ph_scope_data <- reactive({
    
    data <- ph_reference()
    
    req(input$ph_gene_scope)
    
    if (input$ph_gene_scope == "priority") {
      
      data <- data[
        data$gene_accession_id %in% priority_gene_ids,
        ,
        drop = FALSE
      ]
    }
    
    data
  })
  
  # Update available mouse life stages
  observeEvent(
    list(input$ph_id, input$ph_gene_scope),
    {
      
      req(input$ph_id, input$ph_gene_scope)
      
      req(
        input$ph_id %in%
          unname(available_phenotypes())
      )
      
      data <- ph_parts$valid[
        ph_parts$valid$parameter_id == input$ph_id,
        ,
        drop = FALSE
      ]
      
      if (input$ph_gene_scope == "priority") {
        
        data <- data[
          data$gene_accession_id %in% priority_gene_ids,
          ,
          drop = FALSE
        ]
      }
      
      stages <- sort(unique(
        data$mouse_life_stage[
          !is.na(data$mouse_life_stage) &
            nzchar(trimws(data$mouse_life_stage))
        ]
      ))
      
      choices <- c(
        "All stages" = "__all__",
        setNames(stages, stages)
      )
      
      if (any(
        is.na(data$mouse_life_stage) |
        !nzchar(trimws(data$mouse_life_stage))
      )) {
        
        choices <- c(
          choices,
          "Not reported" = "__missing__"
        )
      }
      
      freezeReactiveValue(input, "ph_stage")
      
      updateSelectInput(
        session,
        "ph_stage",
        choices = choices,
        selected = "__all__"
      )
    }
  )
  
  # Apply mouse life stage filter
  ph_selected <- reactive({
    
    data <- ph_scope_data()
    
    stage <- input$ph_stage
    
    if (
      is.null(stage) ||
      length(stage) == 0 ||
      stage %in% c("__all__", "All stages")
    ) {
      
      return(data)
    }
    
    missing <- is.na(data$mouse_life_stage) |
      !nzchar(trimws(data$mouse_life_stage))
    
    keep <- if (stage == "__missing__") {
      
      missing
      
    } else {
      
      !missing & data$mouse_life_stage == stage
    }
    
    data[keep, , drop = FALSE]
  })
  
  # Apply statistical status filter
  ph_filtered <- reactive({
    
    data <- ph_selected()
    
    req(input$ph_status)
    
    if (input$ph_status != "All results") {
      
      data <- data[
        data$significance == input$ph_status,
        ,
        drop = FALSE
      ]
    }
    
    data
  })
  
  # Display selected phenotype
  output$ph_name <- renderText({
    
    req(nrow(ph_reference()) > 0)
    
    unique(ph_reference()$parameter_name)[1]
  })
  
  output$ph_parameter <- renderText({
    
    req(ph_reference())
    
    input$ph_id
  })
  
  # Display active significance threshold
  output$ph_threshold <- renderText({
    
    paste0(
      "Active significance threshold: p < ",
      format(ph_alpha(), scientific = FALSE)
    )
  })
  
  output$ph_cutoff <- renderText({
    
    paste0(
      "Gold dashed line: p = ",
      format(ph_alpha(), scientific = FALSE),
      " | Transformed cutoff = ",
      round(-log10(ph_alpha()), 3)
    )
  })
  
  # Dynamic summary statistics
  output$ph_models <- renderText({
    
    dplyr::n_distinct(
      ph_selected()$gene_accession_id,
      ph_selected()$model_label
    )
  })
  
  output$ph_significant <- renderText({
    
    sum(
      group_phenotype_models(ph_selected())$significance ==
        "Significant"
    )
  })
  
  output$ph_records <- renderText({
    
    nrow(ph_selected())
  })
  
  # Statistical coverage
  ph_counts <- reactive({
    
    table(
      factor(
        ph_selected()$significance,
        levels = c(
          "Significant",
          "Non-significant",
          "Reported zero",
          "Missing"
        )
      )
    )
  })
  
  output$ph_cov_sig <- renderText({
    
    as.integer(ph_counts()[1])
  })
  
  output$ph_cov_non <- renderText({
    
    as.integer(ph_counts()[2])
  })
  
  output$ph_cov_zero <- renderText({
    
    as.integer(ph_counts()[3])
  })
  
  output$ph_cov_missing <- renderText({
    
    as.integer(ph_counts()[4])
  })
  
  # Proportional coverage bar
  output$ph_coverage_bar <- renderUI({
    
    counts <- ph_counts()
    
    if (!sum(counts)) {
      
      return(
        div(
          class = "method-note",
          "No analysis records are available for the selected phenotype, gene panel and life stage."
        )
      )
    }
    
    percentages <- 100 * as.numeric(counts) /
      sum(counts)
    
    colours <- c(
      "#237C80",
      "#94A3B8",
      "#C28B52",
      "#A99BC2"
    )
    
    div(
      style = paste(
        "display: flex;",
        "height: 10px;",
        "border-radius: 20px;",
        "overflow: hidden;",
        "margin: 10px 0 16px;",
        "background-color: #E2E8F0;"
      ),
      
      lapply(seq_along(counts), function(i) {
        
        div(
          title = paste0(
            names(counts)[i], ": ",
            counts[i], " records (",
            round(percentages[i], 1), "%)"
          ),
          
          style = paste0(
            "width: ", percentages[i], "%;",
            "background-color: ", colours[i], ";"
          )
        )
      })
    )
  })
  
  # Calculate dynamic phenotype plot height
  ph_height <- reactive({
    
    data <- ph_filtered()
    
    data <- data[
      is.finite(data$score),
      ,
      drop = FALSE
    ]
    
    n_models <- dplyr::n_distinct(
      data$gene_accession_id,
      data$model_label
    )
    
    max(450, n_models * 34 + 120)
  })
  
  # Dynamic phenotype plot container
  output$ph_plot_container <- renderUI({
    
    plotlyOutput(
      "ph_plot",
      height = paste0(ph_height(), "px"),
      fill = FALSE
    )
  })
  
  # Interactive horizontal dot plot
  output$ph_plot <- renderPlotly({
    
    data <- ph_filtered()
    
    validate(need(
      nrow(data) > 0,
      "No analysis records match the selected filters."
    ))
    
    validate(need(
      any(is.finite(data$score)),
      paste(
        "No finite statistical scores for this selection.",
        "Refer to the detailed results table."
      )
    ))
    
    p <- plot_phenotype_profile(
      data,
      alpha = ph_alpha(),
      model_reference = ph_reference()
    ) +
      ggplot2::labs(
        title = NULL
      ) +
      ggplot2::theme(
        text = ggplot2::element_text(
          family = "sans",
          colour = "#142B40"
        ),
        
        axis.title.x = ggplot2::element_text(
          margin = ggplot2::margin(t = 12)
        ),
        
        panel.grid.major.x = ggplot2::element_line(
          colour = "#E2E8F0",
          linewidth = 0.4
        ),
        
        plot.background = ggplot2::element_rect(
          fill = "#FFFFFF",
          colour = NA
        ),
        
        panel.background = ggplot2::element_rect(
          fill = "#FFFFFF",
          colour = NA
        )
      )
    
    fig <- ggplotly(
      p,
      tooltip = "text",
      height = ph_height()
    )
    
    fig <- plotly_build(fig)
    
    for (i in seq_along(fig$x$data)) {
      
      if (isTRUE(fig$x$data[[i]]$mode == "markers")) {
        
        fig$x$data[[i]]$marker$size <- 7
      }
    }
    
    fig |>
      plotly::layout(
        paper_bgcolor = "#FFFFFF",
        plot_bgcolor = "#FFFFFF",
        
        font = list(
          family = "Arial, sans-serif",
          color = "#142B40"
        ),
        
        legend = list(
          orientation = "h",
          x = 0,
          y = 1.03,
          xanchor = "left",
          yanchor = "bottom"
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
        
        margin = list(
          t = 65,
          b = 80,
          r = 30
        ),
        
        xaxis = list(
          automargin = TRUE
        ),
        
        yaxis = list(
          automargin = TRUE
        )
      ) |>
      plotly::config(
        displaylogo = FALSE
      )
  })
  
  # Reusable formatting for phenotype results tables
  ph_table_format <- function(data) {
    
    data <- data[, c(
      "analysis_id",
      "gene_symbol",
      "gene_accession_id",
      "allele_symbol",
      "strain_name",
      "parameter_name",
      "parameter_id",
      "mouse_life_stage",
      "p_value",
      "score",
      "significance"
    )]
    
    names(data) <- c(
      "Analysis ID",
      "Gene",
      "Gene accession ID",
      "Allele",
      "Strain",
      "Phenotype",
      "Parameter ID",
      "Life stage",
      "P-value",
      "Statistical score",
      "Statistical status"
    )
    
    datatable(
      data,
      rownames = FALSE,
      escape = TRUE,
      selection = "none",
      class = "stripe hover compact",
      options = list(
        pageLength = 10,
        lengthMenu = c(10, 25, 50, 100),
        scrollX = TRUE,
        autoWidth = TRUE,
        order = list(),
        language = list(
          search = "Search records:",
          emptyTable =
            "No records match the selected filters."
        )
      )
    ) |>
      formatSignif(
        columns = "P-value",
        digits = 4
      ) |>
      formatRound(
        columns = "Statistical score",
        digits = 3
      ) |>
      formatStyle(
        "Statistical status",
        color = styleEqual(
          c(
            "Significant",
            "Non-significant",
            "Reported zero",
            "Missing"
          ),
          c(
            "#237C80",
            "#64748B",
            "#986B35",
            "#75658F"
          )
        ),
        fontWeight = "bold"
      )
  }
  
  # Interactive phenotype results table
  output$ph_table <- renderDT({
    
    ph_table_format(ph_filtered())
    
  }, server = TRUE)
  
  # Download phenotype results
  output$ph_download <- downloadHandler(
    
    filename = function() {
      
      paste0(
        "PHENOME_",
        input$ph_id,
        "_",
        input$ph_gene_scope,
        "_results.csv"
      )
    },
    
    content = function(file) {
      
      data <- ph_filtered()
      
      data$significance_threshold <- rep(
        ph_alpha(),
        nrow(data)
      )
      
      data$gene_selection_mode <- rep(
        input$ph_gene_scope,
        nrow(data)
      )
      
      write.csv(
        data,
        file,
        row.names = FALSE,
        na = "NA"
      )
    }
  )
  
  # Prepare unresolved parameter records separately
  ph_unresolved <- reactive({
    
    prepare_data(
      ph_parts$unresolved,
      alpha = ph_alpha()
    )
  })
  
  # Display unresolved record coverage
  output$ph_unresolved_note <- renderText({
    
    paste(
      nrow(ph_parts$unresolved),
      "records lack a usable parameter ID.",
      "This separate collection is not restricted by",
      "phenotype, gene panel, life stage or status filters;",
      "classifications use the active Phenotype Explorer threshold."
    )
  })
  
  # Interactive unresolved records table
  output$ph_unresolved_table <- renderDT({
    
    req(input$ph_show_unresolved)
    
    ph_table_format(ph_unresolved())
    
  }, server = TRUE)
  
  # Download unresolved parameter records
  output$ph_unresolved_download <- downloadHandler(
    
    filename = function() {
      
      "PHENOME_unresolved_parameter_records.csv"
    },
    
    content = function(file) {
      
      data <- ph_unresolved()
      
      data$significance_threshold <- rep(
        ph_alpha(),
        nrow(data)
      )
      
      write.csv(
        data,
        file,
        row.names = FALSE,
        na = "NA"
      )
    }
  )
  
  # 4.4. Gene Clustering server ----
  cl_result <- reactive({
    req(input$cl_unit, input$cl_scope, input$cl_min_core, input$cl_alpha)
    scores <- if (input$cl_unit == "gene") cl_gene_scores else cl_model_scores
    build_group_clustering_matrix(
      scores, group_order = cl_reference$group_order,
      unit = input$cl_unit, min_core = as.integer(input$cl_min_core),
      alpha = as.numeric(input$cl_alpha), only_significant = isTRUE(input$cl_sig),
      selected_gene_ids = if (input$cl_scope == "priority") priority_gene_ids else NULL,
      biological_reference = shiny_data
    )
  })
  
  output$cl_k_control <- renderUI({
    n <- nrow(cl_result()$matrix)
    if (n < 2) return(div(class = "method-note", "At least two eligible profiles are required."))
    max_k <- min(10L, n)
    default_k <- if (input$cl_scope == "priority") 2L else min(6L, max_k)
    selectInput("cl_k", "Number of clusters", choices = seq.int(2L, max_k),
                selected = default_k, selectize = FALSE)
  })
  
  cl_fit <- reactive({
    result <- cl_result()
    n <- nrow(result$matrix)
    validate(need(n >= 2, "Fewer than two eligible profiles. Try broader coverage or disable the significance filter."))
    req(input$cl_linkage)
    k <- suppressWarnings(as.integer(input$cl_k))
    req(length(k) == 1L, !is.na(k), k >= 2, k <= min(10L, n))
    fit <- tryCatch(run_group_clustering(result, k = k, linkage = input$cl_linkage),
                    error = function(e) e)
    validate(need(!inherits(fit, "error"), if (inherits(fit, "error")) conditionMessage(fit) else ""))
    fit
  })
  
  output$cl_cluster_control <- renderUI({
    fit <- cl_fit()
    counts <- table(fit$assignments)
    selectInput("cl_cluster", "Explore existing cluster",
                choices = c("All clusters" = "all",
                            setNames(names(counts), paste0("Cluster ", names(counts), " (", counts, ")"))),
                selected = "all", selectize = FALSE)
  })
  
  cl_selected_cluster <- reactive({
    fit <- cl_fit()
    selected <- input$cl_cluster
    if (is.null(selected) || identical(selected, "all") ||
        !selected %in% as.character(seq_len(fit$k))) return(NULL)
    as.integer(selected)
  })
  
  output$cl_n <- renderText(format(nrow(cl_result()$matrix), big.mark = ","))
  output$cl_groups <- renderText(ncol(cl_result()$matrix))
  output$cl_n_clusters <- renderText({
    if (nrow(cl_result()$matrix) < 2) return("—")
    cl_fit()$k
  })
  output$cl_note <- renderText({
    fit <- cl_fit()
    paste0("Linkage: ", fit$linkage, " | Shared phenotype groups per pair: ",
           fit$distances$minimum_overlap, "–", fit$distances$maximum_overlap,
           " (median ", fit$distances$median_overlap, ").")
  })
  
  output$cl_plot_container <- renderUI({
    fit <- cl_fit()
    selected <- cl_selected_cluster()
    n <- if (is.null(selected)) length(fit$assignments) else sum(fit$assignments == selected)
    view <- input$cl_view
    req(view)
    height <- get_cluster_plot_height(n, view)
    div(class = if (view == "detail") "cl-detail-container" else "cl-overview-container",
        plotlyOutput("cl_heatmap", width = "100%", height = paste0(height, "px"), fill = FALSE))
  })
  
  output$cl_heatmap <- renderPlotly({
    req(input$cl_view)
    plot_group_clustering_heatmap(cl_result(), cl_fit(), view = input$cl_view,
                                  selected_cluster = cl_selected_cluster())
  })
  
  output$cl_legend <- renderUI({
    fit <- cl_fit()
    colours <- get_cluster_colours(fit$k)
    counts <- table(fit$assignments)
    div(class = "cl-legend", lapply(seq_len(fit$k), function(i) {
      span(class = "cl-legend-item",
           span(class = "cl-swatch", style = paste0("background:", colours[i])),
           paste0("C", i, " · ", counts[as.character(i)]))
    }))
  })
  
  cl_members <- reactive({
    members <- get_cluster_membership(cl_result(), cl_fit())
    selected <- cl_selected_cluster()
    if (!is.null(selected)) members <- members[members$cluster == selected, , drop = FALSE]
    members
  })
  
  cl_summary_data <- reactive({
    summary <- get_cluster_summary(cl_result(), cl_fit())
    selected <- cl_selected_cluster()
    if (!is.null(selected)) summary <- summary[summary$cluster == selected, , drop = FALSE]
    summary
  })
  
  cl_table <- function(data) {
    datatable(data, rownames = FALSE, escape = TRUE, selection = "none",
              class = "stripe hover compact", options = list(pageLength = 10,
                                                             lengthMenu = c(10, 25, 50, 100), scrollX = TRUE, order = list()))
  }
  
  output$cl_membership <- renderDT({
    data <- cl_members()
    data$unit_id <- NULL
    cl_table(data)
  }, server = TRUE)
  
  output$cl_summary <- renderDT({
    cl_table(cl_summary_data()) |> formatRound(c("mean_score", "median_score"), 3)
  }, server = TRUE)
  
  output$cl_coverage_note <- renderText({
    coverage <- cl_result()$coverage
    counts <- table(coverage$eligibility)
    paste(paste(names(counts), as.integer(counts), sep = ": "), collapse = " | ")
  })
  
  output$cl_coverage <- renderDT({
    req(input$cl_show_coverage)
    data <- cl_result()$coverage
    data$unit_id <- NULL
    cl_table(data)
  }, server = TRUE)
  
  cl_add_settings <- function(data) {
    fit <- cl_fit()
    settings <- list(clustering_unit = input$cl_unit, gene_selection_mode = input$cl_scope,
                     minimum_core_groups = as.integer(input$cl_min_core),
                     significance_threshold = as.numeric(input$cl_alpha),
                     significant_only = isTRUE(input$cl_sig), linkage = fit$linkage,
                     number_of_clusters = fit$k, score_cap = 10)
    for (nm in names(settings)) data[[nm]] <- rep(settings[[nm]], nrow(data))
    data
  }
  
  output$cl_download <- downloadHandler(
    filename = function() paste0("PHENOME_", input$cl_unit, "_cluster_membership.csv"),
    content = function(file) write.csv(cl_add_settings(cl_members()), file, row.names = FALSE, na = "NA")
  )
  
  output$cl_score_download <- downloadHandler(
    filename = function() paste0("PHENOME_", input$cl_unit, "_group_scores.csv"),
    content = function(file) {
      data <- cl_result()$scores
      fit <- cl_fit()
      data$cluster <- unname(fit$assignments[data$unit_id])
      selected <- cl_selected_cluster()
      if (!is.null(selected)) data <- data[data$cluster == selected, , drop = FALSE]
      write.csv(cl_add_settings(data), file, row.names = FALSE, na = "NA")
    }
  )
}

# 5. Application launch ----
shinyApp(ui, server)