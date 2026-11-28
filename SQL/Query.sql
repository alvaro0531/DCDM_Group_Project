
USE Data_base_merged;

-- 1a: 5 candidate genes (keeping Muc5ac flagged as excluded)
SELECT
    qg.gene_accession_id,
    qg.gene_symbol,
    CASE WHEN qg.gene_symbol = 'Muc5ac' THEN 'Excluded' ELSE 'Active (4-gene set)' END AS gene_status,
    COUNT(DISTINCT g.analysis_id) AS total_tests,
    MIN(g.p_value) AS min_p_value,
    CASE WHEN MIN(g.p_value) < 0.05 THEN 'Significant' WHEN MIN(g.p_value) >= 0.05 THEN 'Not significant' ELSE 'Missing' END AS min_p_significance
FROM group14_query_genes qg
LEFT JOIN group14_cleaned_imputed g
    ON qg.gene_accession_id = g.gene_accession_id
WHERE qg.gene_symbol IN ('Grk5', 'Parpbp', 'Rhbdl2', 'Scx', 'Muc5ac')
GROUP BY qg.gene_accession_id, qg.gene_symbol, gene_status
ORDER BY gene_status, qg.gene_symbol;

-- 1b: procedures, parameters and p-values for the 4 active genes
-- LEFT JOIN keeps test rows even if lookup tables miss; COALESCE falls back to g.parameter_name
SELECT
    qg.gene_symbol,
    qg.gene_accession_id,
    g.analysis_id,
    g.allele_symbol,
    g.strain_name,
    g.mouse_life_stage,
    pr.procedure_code,
    pr.procedure_name,
    p.parameter_id,
    COALESCE(p.parameter_name, g.parameter_name) AS parameter_name,
    g.p_value,
    CASE WHEN g.p_value < 0.05 THEN 'Significant' WHEN g.p_value >= 0.05 THEN 'Not significant' ELSE 'Missing' END AS p_value_status
FROM group14_query_genes qg
LEFT JOIN group14_cleaned_imputed g ON qg.gene_accession_id = g.gene_accession_id
LEFT JOIN parameters p ON g.parameter_id = p.parameter_id
LEFT JOIN procedures pr ON p.procedure_code = pr.procedure_code
WHERE qg.gene_symbol IN ('Grk5', 'Parpbp', 'Rhbdl2', 'Scx')
ORDER BY qg.gene_symbol, g.p_value, pr.procedure_name;


-- 2: parameter groups & external data
-- INNER JOIN on g keeps only genes with cleaned test rows; DISTINCT stops repeats across group/external links
SELECT DISTINCT -- Removing duplicates stops the same gene-to-disease or gene-to-group link from repeating across joined rows, keeping collaborator's results and RShiny table clean and easy to read.
    qg.gene_symbol,
    qg.gene_accession_id,
    p.parameter_id,
    COALESCE(p.parameter_name, g.parameter_name) AS parameter_name,
    pr.procedure_name,
    pg.group_id,
    pg.group_name,
    pged.resource_name,
    pged.external_id,
    pged.term_or_label
FROM group14_query_genes qg
INNER JOIN group14_cleaned_imputed g ON qg.gene_accession_id = g.gene_accession_id
LEFT JOIN parameters p ON g.parameter_id = p.parameter_id
LEFT JOIN procedures pr ON p.procedure_code = pr.procedure_code
LEFT JOIN parameter_group_member pgm ON p.parameter_id = pgm.parameter_id
LEFT JOIN parameter_group pg ON pgm.group_id = pg.group_id
LEFT JOIN parameter_group_external_data pged
    ON pg.group_id = pged.group_id
   AND (pged.gene_accession_id IS NULL OR pged.gene_accession_id = qg.gene_accession_id)
WHERE qg.gene_symbol IN ('Grk5', 'Parpbp', 'Rhbdl2', 'Scx')
ORDER BY qg.gene_symbol, pg.group_name, parameter_name;


-- 3: disease info + genotype bridge
SELECT DISTINCT
    qg.gene_symbol,
    qg.gene_accession_id,
    dis.disease_row_id,
    dis.do_term_id,
    dis.do_term_name,
    dis.hgnc_id,
    dis.human_gene_symbol,
    dis.human_gene_name,
    mgb.mouse_genotype_ids
FROM group14_query_genes qg
LEFT JOIN disease_information_standardised dis ON qg.gene_accession_id = dis.gene_accession_id
LEFT JOIN mouse_genotype_bridge mgb ON dis.disease_row_id = mgb.disease_row_id
WHERE qg.gene_symbol IN ('Grk5', 'Parpbp', 'Rhbdl2', 'Scx')
ORDER BY qg.gene_symbol, dis.do_term_name, mgb.mouse_genotype_ids;

-- quick check: empty for these 4 genes
SELECT *
FROM disease_information_standardised
WHERE gene_accession_id IN ('MGI:109161', 'MGI:1922567', 'MGI:3608413', 'MGI:102934')
   OR gene_symbol IN ('Grk5', 'Parpbp', 'Rhbdl2', 'Scx');

-- returns 0 rows, then no disease link exists in disease_information_standardised for those four genes


-- 4: bespoke tasks + high-level MP bridge
-- LEFT JOIN keeps Parpbp's row even when there's no high-level MP match
SELECT DISTINCT
    qg.gene_symbol,
    qg.gene_accession_id,
    bts.bespoke_row_id,
    bts.human_gene_symbol,
    bts.human_entrez_gene_id,
    bts.in_impc_dataset,
    btmb.high_level_mp_ids
FROM group14_query_genes qg
LEFT JOIN bespoke_task_standardised bts ON qg.gene_accession_id = bts.gene_accession_id
LEFT JOIN bespoke_task_mp_bridge btmb ON bts.bespoke_row_id = btmb.bespoke_row_id
WHERE qg.gene_symbol IN ('Grk5', 'Parpbp', 'Rhbdl2', 'Scx')
ORDER BY qg.gene_symbol, bts.bespoke_row_id, btmb.high_level_mp_ids;

-- check Parpbp directly
SELECT *
FROM bespoke_task_standardised
WHERE gene_accession_id = 'MGI:1922567'
   OR gene_symbol = 'Parpbp'
   OR human_gene_symbol = 'PARPBP';

-- Parpbp  didn't have a matching high-level MP ID for that row. Hence returned Null originally even though this code above returns a row



-- 5: chrom2 query
SELECT DISTINCT
    qg.gene_symbol,
    qg.gene_accession_id,
    c2.ensembl_gene_id,
    c2.ensembl_transcript_id,
    c2.gene_name,
    c2.ensembl_exon_id,
    c2.exon_start,
    c2.exon_end,
    c2.exon_rank
FROM group14_query_genes qg
LEFT JOIN chrom2 c2 ON qg.gene_accession_id = c2.gene_accession_id
WHERE qg.gene_symbol IN ('Grk5', 'Parpbp', 'Rhbdl2', 'Scx')
ORDER BY qg.gene_symbol, c2.ensembl_transcript_id, c2.exon_rank;

-- empty since these genes are on other chromosomes, not chr2 becuase Grk5 to chromosome 19, Parpbp chromosome 10, scx chromosome 15, we only have chromosome 2
-- how to prove it: 
SELECT *
FROM chrom2
WHERE gene_accession_id IN ('MGI:109161', 'MGI:1922567', 'MGI:3608413', 'MGI:102934')
   OR gene_symbol IN ('Grk5', 'Parpbp', 'Rhbdl2', 'Scx');

-- Bonus query to conduct using our 6 groups (Behaviour, Brain, Clinical_chemistry_and_metabolism, Haematology_and_immunophenotyping, Images, and Weight) for Grk5, Parpbp, Rhbdl2, and Scx from Data_base_merged. 

-- Check all rows in parameter_group contain our 6 groups
SELECT * FROM parameter_group;

-- Query for the 4 active genes explicitly returning group_name
SELECT DISTINCT
    qg.gene_symbol,
    qg.gene_accession_id,
    pgm.parameter_id,
    COALESCE(p.parameter_name, g.parameter_name) AS parameter_name,
    pr.procedure_name,
    pgm.group_id,
    pg.group_name,
    g.p_value
FROM group14_query_genes qg
LEFT JOIN group14_cleaned_imputed g ON qg.gene_accession_id = g.gene_accession_id
LEFT JOIN parameters p ON g.parameter_id = p.parameter_id
LEFT JOIN procedures pr ON p.procedure_code = pr.procedure_code
LEFT JOIN parameter_group_member pgm ON p.parameter_id = pgm.parameter_id
LEFT JOIN parameter_group pg ON pgm.group_id = pg.group_id
WHERE qg.gene_symbol IN ('Grk5', 'Parpbp', 'Rhbdl2', 'Scx')
ORDER BY qg.gene_symbol, pg.group_name, g.p_value;

