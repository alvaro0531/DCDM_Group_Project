# PHENOME | IMPC

### Group 14 — Data Cleaning and Data Management

**Application Execution and Reproducibility Guide**

---

## 1. Project Overview

PHENOME | IMPC is an interactive R Shiny dashboard developed to
support the exploration of knockout mouse phenotypic data from
the International Mouse Phenotyping Consortium (IMPC).

The application provides three complementary analytical visualisations:

- **Gene Explorer:** Investigates phenotypic associations for
  selected gene knockout models.
- **Phenotype Explorer:** Compares knockout models associated
  with a selected phenotype.
- **Gene Clustering:** Identifies similarities between genes or
  knockout models using phenotype-group statistical profiles.

---

## 2. Software Requirements

The following software is required:

- R
- RStudio
- Quarto (for rendering supporting documentation)
- A web browser

The application was tested using R version 4.6.2.

Install any missing R packages using the following command
in the R Console:

```r
packages <- c(
  "shiny", "bslib", "plotly", "DT",
  "dplyr", "tidyr", "ggplot2",
  "htmltools", "htmlwidgets", "tibble",
  "rmarkdown", "knitr"
)

missing_packages <- packages[
  !packages %in% rownames(installed.packages())
]

if (length(missing_packages) > 0) {
  install.packages(missing_packages)
}
```

---

## 3. Launching the Application

1. Extract the supplied ZIP archive.
2. Retain the original project directory structure.
3. Open `Group14_RShiny.Rproj` in RStudio.
4. Ensure the required packages are installed.
5. Execute the following command in the R Console:

```r
shiny::runApp(launch.browser = TRUE)
```

The application will open in the default web browser.

Alternatively, open `app.R` and select **Run App** in RStudio.

All application data are accessed using relative file paths.
No manual modification of absolute file paths is required when
the original directory structure is preserved.

**The Quarto development documents do not need to be executed
before launching the application.**

---

## 4. Project Structure

The project follows a modular directory structure that separates
application execution, reusable analytical functions, interface
styling, cleaned datasets, configuration files and supporting
development documentation.

The original directory structure must be preserved to ensure
successful application execution and reproducibility.

```text
Group14_RShiny/
├── 01_Gene_Explorer_Development.qmd
├── 02_Phenotype_Explorer_Development.qmd
├── 03_Gene_Clustering_Development.qmd
├── 04_Dashboard_Design_and_Final_Validation.qmd
├── app.R
├── cleaned_data/
│   ├── Group14_Cleaned_Imputed_Dataset.csv
│   ├── Parameters.csv
│   ├── Procedures.csv
│   ├── bespokeTask.csv
│   ├── Disease_information.csv
│   ├── chrom2.csv
│   ├── parameter_group.csv
│   └── parameter_group_member.csv
├── config/
│   ├── original_genes_of_interest.csv
│   └── research_priority_genes.csv
├── Group14_RShiny.Rproj
├── R/
│   └── data_functions.R
├── README.md
└── www/
    └── styles.css
```

### 4.1. Application Components

| File or directory | Purpose |
|---|---|
| `app.R` | Main application script containing the user interface, reactive server logic and visualisation integration. |
| `R/data_functions.R` | Centralised analytical functions for data preparation, statistical scoring, phenotype grouping, hierarchical clustering and visualisation. |
| `www/styles.css` | Custom dashboard styling, typography, colour palette, navigation and interface layout. |
| `cleaned_data/` | Cleaned datasets and phenotype-group reference files. |
| `config/` | Original and final research-priority gene configurations. |
| `Group14_RShiny.Rproj` | RStudio project configuration supporting project-relative file paths. |
| `.qmd` files | Development methodology, analytical investigations and validation records. |

### 4.2. Application Architecture

The application separates analytical processing, interactive
functionality and visual presentation.

Reusable analytical functions are maintained within
`R/data_functions.R` and sourced by `app.R`. This avoids
unnecessary duplication of analytical code and supports
consistent statistical processing across the visualisations.

The external stylesheet, `www/styles.css`, separates visual
presentation from analytical functionality, allowing interface
refinements without modifying statistical calculations.

Configuration files permit the research-priority selection to
be maintained independently of the application source code.

---

## 5. Supporting Development Documentation

The development workflow was divided into four main Quarto
documents, reflecting the sequential development of the
three analytical visualisations and their final integration
within a unified dashboard.

### 5.1. Main Development Documentation

| Document | Contents |
|---|---|
| `01_Gene_Explorer_Development.qmd` | Data import, data preparation, statistical transformation, Gene Explorer development and analytical validation. |
| `02_Phenotype_Explorer_Development.qmd` | Phenotype Explorer development, methodological justification, interactive visualisation and validation. |
| `03_Gene_Clustering_Development.qmd` | Exploratory clustering, phenotype-group aggregation, methodological comparison, heatmap development, analytical validation and application integration. |
| `04_Dashboard_Design_and_Final_Validation.qmd` | Collaborator-specific genotype refinement, interface design, technical implementation, regression testing and application reproducibility. |

### 5.2. Rendering the Quarto Documents

To independently reproduce the supporting documentation:

1. Stop any running Shiny application.
2. Open the relevant Quarto document within the RStudio project.
3. Save the document.
4. Restart the R session using **Session > Restart R**.
5. Select **Render** in RStudio.
6. Inspect the generated HTML document and validation outputs.

Rendering is recommended over manually executing individual
chunks because the development documents contain sequential
analytical dependencies.

Each document should be rendered independently from a fresh
R session.

Application launch commands and explicitly manual testing
steps should be executed separately where indicated.

Rendered HTML documents and temporary visualisation previews may be
generated during execution; these are not required to launch the
application.

### 5.3. Development and Final Implementation

The Quarto documents preserve the chronological development
process, including preliminary investigations, alternative
methodologies, intermediate visualisations and analytical
validation.

The final consolidated application scripts represent the
production implementation of the dashboard.

Intermediate visualisations within the development documentation
may differ in appearance from the final application because
they document earlier stages of analytical and interface
development.

---

## 6. Research-Priority Genotypes

The original five genes of interest are preserved within:

`config/original_genes_of_interest.csv`

The final collaborator-specific selection is stored within:

`config/research_priority_genes.csv`

The four prioritised genes are:

- Grk5
- Parpbp
- Rhbdl2
- Scx

These genes were prioritised based on their greater phenotypic
coverage. Muc5ac remains accessible through unrestricted
dataset exploration.

The selection represents a documented analytical decision in
response to the requirement for four collaborator-specific
genotypes.

The original five-gene configuration is retained to support
reproduction of the historical development investigations.

---

## 7. Analytical Visualisations

### 7.1. Gene Explorer

Allows users to select a gene knockout model and investigate
its associated phenotype profiles.

An interactive horizontal lollipop plot displays statistical
scores across tested phenotypes, with significance
classifications supporting identification of statistically
significant associations.

### 7.2. Phenotype Explorer

Allows users to select a phenotype and compare statistical
scores across associated knockout models.

An interactive ranked dot plot supports comparative
interpretation of statistical evidence across genes and
knockout models. In research-priority mode, up to four knockout
models can be displayed, depending on the selected phenotype and
active filters.

### 7.3. Gene Clustering

Allows users to investigate similarities between genes or
knockout models using phenotype-group statistical profiles.

Hierarchical clustering and interactive heatmaps display
patterns of statistical evidence across eleven phenotype groups.

Phenotype-group aggregation, coverage filtering and
missing-value handling were implemented to address the
sparsity of the original phenotype-level dataset.

The methodological investigations and limitations of the
clustering approach are documented in
`03_Gene_Clustering_Development.qmd`.

---

## 8. Statistical Interpretation

Positive p-values are transformed using -log10(p) to
facilitate comparative visualisation.

Missing and reported-zero p-values are retained as separate
statistical classifications and excluded from finite numerical
score calculations.

The application supports configurable significance thresholds,
including:

- IMPC threshold: alpha = 0.0001
- Conventional threshold: alpha = 0.05

Phenotype-group clustering uses aggregated statistical evidence
to investigate similarities between biological profiles.

Group-level scores are calculated using the minimum eligible
p-value adjusted for the number of contributing tests, with
adjusted p-values capped at 1 before negative logarithmic
transformation. Resulting statistical scores are capped at 10.

Statistical scores represent evidence of phenotypic associations
rather than biological effect magnitude or direction.

Grey heatmap cells represent unavailable eligible statistical
scores, not necessarily untested phenotypes.

Clustering results should be interpreted as exploratory
patterns of statistical evidence rather than confirmation of
shared biological mechanisms.

---

## 9. Troubleshooting

| Issue | Recommended action |
|---|---|
| Package not found | Install the required packages using the installation command in Section 2. |
| File not found | Confirm that the `.Rproj` file was opened and the original directory structure was preserved. |
| Object not found during manual chunk execution | Restart R and render the complete Quarto document sequentially. |
| Execution pauses at application launch | Stop the running Shiny server before continuing documentation execution. |
| Interactive plot appears clipped | View the visualisation in an external browser where applicable. |
| Deprecation warnings | Inspect the warning and confirm that the application or analytical output remains operational. |
| Unexpected analytical validation error | Confirm that the latest application scripts, datasets and configuration files are being used. Investigate the first reported error before proceeding. |

Do not modify the cleaned datasets, statistical functions or
configuration files solely to bypass a validation error.

---

## 10. Reproducibility and Validation

The application incorporates centralised analytical functions,
relative file paths, external configuration files and
documented validation procedures.

Validation activities included:

- Data preparation and statistical transformation checks.
- Gene-level and knockout-model-level grouping validation.
- Phenotype-group aggregation checks.
- Clustering matrix and cluster membership validation.
- Independent reproduction of three reference clustering matrices.
- Functional testing of all three analytical visualisations.
- Research-priority configuration validation.
- Final dashboard regression testing.
- Independent application execution from an extracted ZIP archive.

All sixteen final dashboard regression checks passed during
development. Application portability was additionally
demonstrated through successful execution from an independently
extracted ZIP archive on the development machine.

Cross-computer testing was undertaken to identify and resolve
dependencies within the development documentation.

Supporting analytical and development validation is documented
within the corresponding Quarto files.

---

**Group 14 | MSc Applied Bioinformatics**
