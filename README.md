[README.md](https://github.com/user-attachments/files/35810083/README.md)
# Group 14 | IMPC Data Cleaning and Data Management

**King’s College London · MSc Applied Bioinformatics · 7BBG1003**

This repository contains Group 14’s reproducible workflow for cleaning, imputing, validating and integrating International Mouse Phenotyping Consortium (IMPC) data, alongside a MySQL database and the interactive **PHENOME | IMPC** dashboard.

## Start here — final submission

The [Group14_IMPC_Final_Reproducible_Pipeline](Group14_IMPC_Final_Reproducible_Pipeline/) folder is the primary entry point for assessment. Use the files below rather than earlier development versions elsewhere in the repository.

| To do this… | Open this file or folder |
|---|---|
| Reproduce the complete computational workflow | [Group14_IMPC_Final_Reproducible_Script.qmd](Group14_IMPC_Final_Reproducible_Pipeline/Group14_IMPC_Final_Reproducible_Script.qmd) |
| Restore the final submitted MySQL database | [database14.sql](Group14_IMPC_Final_Reproducible_Pipeline/database14.sql) |
| Inspect the six collaborator query results | [Query Outputs](Group14_IMPC_Final_Reproducible_Pipeline/Query%20Outputs/) |
| Launch the dashboard independently | [RShiny_app.R](Group14_IMPC_Final_Reproducible_Pipeline/RShiny_app.R) |

**The three execution routes below are independent.** MySQL is not required to reproduce the core R workflow or launch the dashboard. Restoring the SQL dump does not require running the QMD first.

## 1. Requirements

- R and RStudio; Quarto is required to render the QMD as HTML.
- Internet access to retrieve datasets and application files from GitHub and install missing R packages.
- MySQL Server and either the MySQL command-line client or DBeaver, only for database operations. The supplied dump was generated with MySQL 9.7.2; use a compatible server.
- A web browser for the interactive dashboard.

The QMD and standalone dashboard launcher include automatic checks for missing R package dependencies. Access to this repository is required for automated downloads.

## 2. Reproduce the complete workflow (recommended)

1. On the [GitHub repository](https://github.com/alvaro0531/DCDM_Group_Project), select **Code → Download ZIP** (or clone the repository).
2. Extract the ZIP into a new local folder, for example on the Desktop. Preserve its internal folder structure.
3. Open the `Group14_IMPC_Final_Reproducible_Pipeline` folder.
4. Open `Group14_IMPC_Final_Reproducible_Script.qmd` in RStudio.
5. Start a clean R session using **Session → Restart R**. Do not load a saved workspace.
6. Execute the R chunks sequentially from top to bottom, skipping chunks marked `#| eval: false` and any manual SQL or shell commands. Alternatively, select **Render** in RStudio to execute the core workflow and generate an HTML report; rendering automatically skips the disabled chunks.
7. Inspect the intermediate summaries, final validation outputs and visualisation results.

The document downloads raw data and supporting resources directly from GitHub and processes them within R’s temporary directory. No manual modification of input paths is needed. The core workflow performs data cleaning, imputation, quality control, reference-data integration, parameter grouping, preparation of 19 relational tables in R and the dashboard analyses.

When executed interactively, the final R chunk opens PHENOME | IMPC in a browser using the regenerated cleaned datasets. This launch is skipped during rendering. To reopen the temporary dashboard in the same interactive R session, run:

```r
shiny::runApp(shiny_dir, launch.browser = TRUE)
```

Keep that R session open while using the temporary dashboard. Its files are not intended for permanent storage.

> **Optional database operations:** the QMD also documents CSV exports, schema creation, MySQL population, database export and collaborator queries. These are manual operations requiring appropriate permissions and, where applicable, a running MySQL server. They are not required for the core workflow. Do not use an indiscriminate “Run All” operation if it would execute disabled/manual chunks. In particular, the documented schema creation SQL drops `Data_base_merged` before rebuilding it.

## 3. Restore the final MySQL database

Use `Group14_IMPC_Final_Reproducible_Pipeline/database14.sql` as the definitive submitted database snapshot. There is no need to regenerate the import tables or rebuild the schema to inspect this database.

### Option A — MySQL command line

With MySQL Server running, open a terminal in the **extracted repository root** (the folder containing `Group14_IMPC_Final_Reproducible_Pipeline`). Check that the MySQL command-line client is available by running `mysql --version`.

Choose the instructions for your operating system below. Replace `root` with your authorised MySQL username if appropriate and enter your password when prompted.

**Important:** Run the database creation command first. Proceed with the import only if creation succeeds. If `database14` already exists, stop and choose a different, new empty schema name in both commands rather than overwriting existing work.

#### macOS / Linux

```bash
mysql -u root -p -e "CREATE DATABASE database14 CHARACTER SET utf8mb4;"
mysql -u root -p database14 < Group14_IMPC_Final_Reproducible_Pipeline/database14.sql
```

#### Windows — Command Prompt (cmd)

In File Explorer, open the extracted repository root, type `cmd` into the address bar and press Enter. Run the following commands individually:

```cmd
mysql -u root -p -e "CREATE DATABASE database14 CHARACTER SET utf8mb4;"
mysql -u root -p database14 < "Group14_IMPC_Final_Reproducible_Pipeline\database14.sql"
```

#### Windows — PowerShell

Open PowerShell in the extracted repository root and run the following commands individually. Use MySQL's `source` command rather than the `<` input-redirection syntax, which is not supported in PowerShell.

```powershell
mysql -u root -p -e "CREATE DATABASE database14 CHARACTER SET utf8mb4;"
mysql -u root -p database14 -e "source Group14_IMPC_Final_Reproducible_Pipeline/database14.sql"
```

See the [MySQL batch-mode documentation](https://dev.mysql.com/doc/refman/9.7/en/batch-mode.html) for the `source` syntax.

**Windows troubleshooting:** If `mysql` is not recognised, ensure the compatible MySQL command-line client (`mysql.exe`) is installed and its `bin` directory is on your Windows PATH, then reopen Command Prompt or PowerShell. Alternatively, use DBeaver (Option B). If the client cannot connect, check that MySQL Server is running and that your connection credentials are correct. Do not continue if database creation or import reports an error.

After importing successfully, follow **Verify the restored database** below. The Windows commands follow documented MySQL syntax but have not been independently tested on Windows.

### Option B — DBeaver

1. Connect to your running MySQL server.
2. Create a new, empty database named `database14` (or a distinct test schema if that name already exists).
3. Select the new database and use **Tools → Restore database**, where available, to select and import the final `database14.sql` file. Configure a compatible local MySQL client if prompted. Alternatively, use the command-line method above.
4. Refresh the database navigator and confirm that the 19 tables are present.

The dump originated from `Data_base_merged` but does not contain a `CREATE DATABASE` or `USE` statement, so it can be restored into `database14`. The dump contains table-level `DROP TABLE IF EXISTS` statements: always restore into an empty schema.

### Verify the restored database

Run the following queries in a SQL editor connected to the restored schema (replace `database14` if you used a different name):

```sql
SELECT COUNT(*) AS table_count
FROM information_schema.tables
WHERE table_schema = 'database14'
  AND table_type = 'BASE TABLE';

SELECT COUNT(*) AS analysis_count
FROM database14.clean_data;
```

Expected results: **19 tables** and **28,660 analyses**.

### Run the collaborator queries

The six SQL queries are documented in the final QMD and their exported results are provided in [Query Outputs](Group14_IMPC_Final_Reproducible_Pipeline/Query%20Outputs/). To run the SQL manually, select the restored database as the active schema and use the query statements in the QMD. If a statement explicitly references `Data_base_merged`, replace that schema reference with your restored database name. If using the optional R query chunks, also update the connection settings and database name as required. Do not run the schema-rebuilding or population chunks against the restored snapshot simply to execute queries.

The exported results can be inspected without installing MySQL.

## 4. Launch PHENOME | IMPC independently

The dashboard does not require a database connection or execution of the QMD. The standalone launcher uses the published cleaned datasets rather than regenerating them.

### Option A — Launch directly from GitHub

Open RStudio, restart R and paste the following into the **R Console** with internet access:

```r
if (!requireNamespace("shiny", quietly = TRUE)) {
  install.packages("shiny")
}

shiny::runApp(
  source("https://raw.githubusercontent.com/alvaro0531/DCDM_Group_Project/main/Group14_IMPC_Final_Reproducible_Pipeline/RShiny_app.R")$value,
  launch.browser = TRUE
)
```

### Option B — Launch from the downloaded repository

1. Open `RShiny_app.R` inside `Group14_IMPC_Final_Reproducible_Pipeline` in RStudio.
2. Select **Session → Set Working Directory → To Source File Location** so that the working directory is the folder containing the launcher.
3. Paste the following into the R Console:

```r
if (!requireNamespace("shiny", quietly = TRUE)) {
  install.packages("shiny")
}

shiny::runApp(source("RShiny_app.R")$value, launch.browser = TRUE)
```

Both launcher methods retrieve required application resources from GitHub when local copies are unavailable. The full local application is also available in [RShiny_Dashboard](RShiny_Dashboard/). To use that version, open `Group14_RShiny.Rproj`, follow its [README](RShiny_Dashboard/README.md) for dependencies and execute `shiny::runApp(launch.browser = TRUE)` from the project root.

### Dashboard features

| Visualisation | Purpose |
|---|---|
| Gene Explorer | Explore phenotype associations for a gene and its knockout models. |
| Phenotype Explorer | Compare knockout models for a selected phenotype. |
| Gene Clustering | Explore statistical profile similarity using phenotype-group scores, interactive heatmaps and hierarchical clustering. |

The four research-priority genes are *Grk5*, *Parpbp*, *Rhbdl2* and *Scx*. *Muc5ac* remains available for unrestricted exploration. Statistical association scores do not represent effect magnitude or direction; missing and reported-zero p-values are handled separately from finite scores.

## 5. Reference outcomes and validation

The workflow documents pre- and post-imputation quality control, revised eSOP checks, relational validation and dashboard testing. The following are reference outcomes reported by the group:

| Measure | Expected outcome |
|---|---:|
| Raw analysis files | 28,715 |
| Unique cleaned analyses | 28,660 |
| Genes in the cleaned analysis dataset | 2,851 |
| Phenotype groups | 11 |
| Relational tables | 19 |
| Analyses for the four priority genes | 438 |

External-resource integration was limited by the absence of group-specific data; the relevant table was retained but not populated. Imputation uncertainty, SQL numerical precision loss and clustering sensitivity should be considered when interpreting the results. The QMD and supporting documentation provide the methodological rationale and validation details.

## 6. Supporting repository files

| Directory | Contents |
|---|---|
| [Raw Data](Raw%20Data/) | Original analysis archive, eSOPs and reference datasets. |
| [Cleaned Data_Ready for DB import](Cleaned%20Data_Ready%20for%20DB%20import/) | Cleaned/imputed datasets and integration documentation. |
| [SQL](SQL/) | Database development scripts, import-ready tables and documentation. |
| [The Database](The%20Database/) | Supporting database snapshot and description. |
| [RShiny_Dashboard](RShiny_Dashboard/) | Complete dashboard project, datasets, functions, styling and documentation. |
| [Shiny_Phenotype_Results](Shiny_Phenotype_Results/) | Exported dashboard results. |

These folders support traceability and documentation; the final pipeline folder remains the primary assessment entry point.

## 7. Contributors

Group 14: Alvaro, Ifrah, Hang Li and Juliana. Individual contributions to data retrieval, cleaning, imputation, validation, relational database development, SQL querying, dashboard development and reproducibility are documented in the coursework authorship statement.
