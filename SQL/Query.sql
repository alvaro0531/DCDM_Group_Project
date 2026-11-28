USE Data_base_merged;

-- Query 1a 
SELECT
    qg.gene_accession_id,
    qg.gene_symbol,
    CASE
        WHEN qg.gene_symbol = 'Muc5ac' THEN 'Excluded (report limitation)'
        ELSE 'Included (4-gene active set)'
    END AS cohort_status,
    COUNT(DISTINCT g.analysis_id) AS total_tests,
    MIN(g.p_value) AS min_p_value
FROM group14_query_genes AS qg
LEFT JOIN group14_cleaned_imputed AS g
    ON qg.gene_accession_id = g.gene_accession_id
WHERE qg.gene_symbol IN ('Grk5', 'Parpbp', 'Rhbdl2', 'Scx', 'Muc5ac')
GROUP BY
    qg.gene_accession_id,
    qg.gene_symbol,
    cohort_status
ORDER BY
    cohort_status,
    qg.gene_symbol;


-- Query 1b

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
    CASE
        WHEN g.p_value IS NOT NULL AND g.p_value < 0.05 THEN 'Significant (p < 0.05)'
        WHEN g.p_value IS NOT NULL THEN 'Not significant'
        ELSE 'Missing p-value'
    END AS significance_flag
FROM group14_query_genes AS qg
LEFT JOIN group14_cleaned_imputed AS g
    ON qg.gene_accession_id = g.gene_accession_id
LEFT JOIN parameters AS p
    ON g.parameter_id = p.parameter_id
LEFT JOIN procedures AS pr
    ON p.procedure_code = pr.procedure_code
WHERE qg.gene_symbol IN ('Grk5', 'Parpbp', 'Rhbdl2', 'Scx')
ORDER BY
    qg.gene_symbol ASC,
    g.p_value ASC,
    pr.procedure_name ASC;


-- Query 2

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
FROM group14_query_genes AS qg
INNER JOIN group14_cleaned_imputed AS g
    ON qg.gene_accession_id = g.gene_accession_id
LEFT JOIN parameters AS p
    ON g.parameter_id = p.parameter_id
LEFT JOIN procedures AS pr
    ON p.procedure_code = pr.procedure_code
LEFT JOIN parameter_group_member AS pgm
    ON p.parameter_id = pgm.parameter_id
LEFT JOIN parameter_group AS pg
    ON pgm.group_id = pg.group_id
LEFT JOIN parameter_group_external_data AS pged
    ON pg.group_id = pged.group_id
   AND (pged.gene_accession_id IS NULL OR pged.gene_accession_id = qg.gene_accession_id)
WHERE qg.gene_symbol IN ('Grk5', 'Parpbp', 'Rhbdl2', 'Scx')
ORDER BY
    qg.gene_symbol ASC,
    pg.group_name ASC,
    parameter_name ASC;


-- Query 3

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
FROM group14_query_genes AS qg
LEFT JOIN disease_information_standardised AS dis
    ON qg.gene_accession_id = dis.gene_accession_id
LEFT JOIN mouse_genotype_bridge AS mgb
    ON dis.disease_row_id = mgb.disease_row_id
WHERE qg.gene_symbol IN ('Grk5', 'Parpbp', 'Rhbdl2', 'Scx')
ORDER BY
    qg.gene_symbol ASC,
    dis.do_term_name ASC,
    mgb.mouse_genotype_ids ASC;

-- came out null some other columns lets see why 

SELECT *
FROM disease_information_standardised
WHERE gene_accession_id IN ('MGI:109161', 'MGI:1922567', 'MGI:3608413', 'MGI:102934')
   OR LOWER(TRIM(gene_symbol)) IN ('grk5', 'parpbp', 'rhbdl2', 'scx');

-- returns 0 rows, then no disease link exists in disease_information_standardised for those four genes

-- Query 4

SELECT DISTINCT
    qg.gene_symbol,
    qg.gene_accession_id,
    bts.bespoke_row_id,
    bts.human_gene_symbol,
    bts.human_entrez_gene_id,
    bts.in_impc_dataset,
    btmb.high_level_mp_ids
FROM group14_query_genes AS qg
LEFT JOIN bespoke_task_standardised AS bts
    ON qg.gene_accession_id = bts.gene_accession_id
LEFT JOIN bespoke_task_mp_bridge AS btmb
    ON bts.bespoke_row_id = btmb.bespoke_row_id
WHERE qg.gene_symbol IN ('Grk5', 'Parpbp', 'Rhbdl2', 'Scx')
ORDER BY
    qg.gene_symbol ASC,
    bts.bespoke_row_id ASC,
    btmb.high_level_mp_ids ASC;

-- note PARPBP returned null, lets see why 

SELECT *
FROM bespoke_task_standardised
WHERE gene_accession_id = 'MGI:1922567'
   OR LOWER(TRIM(gene_symbol)) = 'parpbp'
   OR LOWER(TRIM(human_gene_symbol)) = 'parpbp';

-- it returned a line of code 
-- Parpbp  didn't have a matching high-level MP ID for that row. Hence returned Null

-- Query 5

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
FROM group14_query_genes AS qg
LEFT JOIN chrom2 AS c2
    ON qg.gene_accession_id = c2.gene_accession_id
WHERE qg.gene_symbol IN ('Grk5', 'Parpbp', 'Rhbdl2', 'Scx')
ORDER BY
    qg.gene_symbol ASC,
    c2.ensembl_transcript_id ASC,
    c2.exon_rank ASC;

-- returned some nulls lets see why 

SELECT *
FROM chrom2
WHERE gene_accession_id IN ('MGI:109161', 'MGI:1922567', 'MGI:3608413', 'MGI:102934')
   OR LOWER(TRIM(gene_symbol)) IN ('grk5', 'parpbp', 'rhbdl2', 'scx');

-- totally empty becuase Grk5 to chromosome 19, Parpbp chromosome 10, scx chromosome 15 we only have chromosome 2
