-- =============================================================================
-- AMR Sentinel — Real-Data Step 2D: Hardened Offline Import SQL Draft
-- =============================================================================
-- Dataset: ICMR-AMRSN Annual Report 2023 (Tables 3.10, 3.11, 7.3, 7.9)
-- Eligible records included: 551 susceptible (% S) observations
--   - Table 3.10 (E. coli RC-wise):        173
--   - Table 3.11 (K. pneumoniae RC-wise):  172
--   - Table 7.3  (S. aureus RC-wise):      192
--   - Table 7.9  (MRSA 2017–2023 trend):    14
-- Quarantined & EXCLUDED: 61 rows
--   (32 suppressed % only, 14 zero-denom only, 12 both, 3 PDF printing errors)
--
-- Prerequisites:
--   - Migrations 0001–0005 MUST already be applied on target Supabase DB.
--   - Safe to run before or after pilot 2023 (164 rows) and Step 2A (90 rows).
--
-- Safety Guarantees:
--   - Atomic single transaction (BEGIN ... COMMIT); any failed assertion rolls back.
--   - Fully idempotent (ON CONFLICT DO NOTHING); never overwrites live pilot data.
--   - Strict polarity preservation: reported_measure_type = 'susceptible',
--     number_resistant = NULL, reported_resistance_pct = NULL.
--   - Exact verbatim reported_percentage preserved as printed in the 2023 PDF.
--   - Every new row inserted with:
--       data_quality_status  = 'pending'
--       publication_eligible = false
--       is_published         = false
--
-- DO NOT EXECUTE AUTOMATICALLY. Gate G2 remains pending.
-- =============================================================================

BEGIN;

-- 1. Ensure country, data source, and 2023 dataset exist (unpublished draft)
INSERT INTO public.countries (iso3_code, iso2_code, numeric_code, name, official_name, is_published)
VALUES ('IND', 'IN', '356', 'India', 'Republic of India', false)
ON CONFLICT (iso3_code) DO NOTHING;

INSERT INTO public.data_sources (code, name, acronym, source_type, is_published)
VALUES ('icmr-amrsn', 'Indian Council of Medical Research — Antimicrobial Resistance Surveillance & Research Network', 'ICMR-AMRSN', 'national_surveillance', false)
ON CONFLICT (code) DO NOTHING;

INSERT INTO public.datasets (
  data_source_id, slug, title, version, coverage_start_year, coverage_end_year,
  status, validation_status, record_count, is_published
)
SELECT ds.id, 'icmr-amrsn-annual-report-2023', 'ICMR-AMRSN Annual Report 2023 (Pilot Subset — Tables 3.7, 4.1, 5.1, 5.2)', '2023-pilot-v1', 2017, 2023, 'draft', 'pending', 164, false
FROM public.data_sources ds WHERE ds.code = 'icmr-amrsn'
ON CONFLICT (slug) DO NOTHING;

-- 2. Ensure parent species exist before MRSA phenotype subset (unpublished)
INSERT INTO public.organisms (
  code, scientific_name, common_name, taxonomic_rank, gram_status,
  ncbi_taxon_id, who_priority_tier, is_phenotype_subset, description, is_published
) VALUES (
  'escherichia-coli', 'Escherichia coli', 'E. coli',
  'species', 'gram_negative',
  562, NULL,
  false, 'NCBI Taxonomy ID 562 verified in Step 2A-SQL (2026-12-31). WHO priority tier left NULL pending explicit BPPL 2024 mapping check.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.organisms (
  code, scientific_name, common_name, taxonomic_rank, gram_status,
  ncbi_taxon_id, who_priority_tier, is_phenotype_subset, description, is_published
) VALUES (
  'klebsiella-pneumoniae', 'Klebsiella pneumoniae', 'K. pneumoniae',
  'species', 'gram_negative',
  573, NULL,
  false, 'Reused from pilot_2023_organisms_reference.csv (NCBI Taxonomy ID 573).', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.organisms (
  code, scientific_name, common_name, taxonomic_rank, gram_status,
  ncbi_taxon_id, who_priority_tier, is_phenotype_subset, description, is_published
) VALUES (
  'staphylococcus-aureus', 'Staphylococcus aureus', 'S. aureus',
  'species', 'gram_positive',
  1280, NULL,
  false, 'NCBI Taxonomy ID 1280 verified in Step 2A-SQL (2026-12-31). WHO priority tier left NULL pending explicit BPPL 2024 mapping check.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.organisms (
  code, scientific_name, common_name, taxonomic_rank, gram_status,
  ncbi_taxon_id, who_priority_tier, is_phenotype_subset, parent_organism_id, description, is_published
)
SELECT
  'mrsa', 'Staphylococcus aureus (MRSA)', 'MRSA',
  'group', 'gram_positive',
  NULL, NULL, true, p.id,
  'Methicillin-resistant S. aureus phenotype subset; parent_organism_code=''staphylococcus-aureus'' (txid 1280). ncbi_taxon_id left NULL to respect organisms_ncbi_taxon_unique constraint and avoid double-counting with parent species.', false
FROM public.organisms p WHERE p.code = 'staphylococcus-aureus'
ON CONFLICT (code) DO NOTHING;

-- 3. Ensure 19 antibiotics exist (unpublished; ON CONFLICT DO NOTHING)
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'amikacin', 'Amikacin', 'Aminoglycoside',
  NULL, NULL,
  NULL, NULL,
  'Reused from pilot_2023_antibiotics_reference.csv; ATC/AWaRe/EML left NULL pending authoritative verification.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'cefotaxime', 'Cefotaxime', 'Cephalosporin',
  'Third-generation cephalosporin', NULL,
  NULL, NULL,
  'Reused from pilot_2023_antibiotics_reference.csv; ATC/AWaRe/EML left NULL pending authoritative verification.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'cefoxitin', 'Cefoxitin', 'Cephalosporin',
  'Second-generation cephamycin', 'J01DC01',
  'watch', false,
  'Verified in Step 2A-SQL (2026-12-31).', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'ceftazidime', 'Ceftazidime', 'Cephalosporin',
  'Third-generation cephalosporin', NULL,
  NULL, NULL,
  'Reused from pilot_2023_antibiotics_reference.csv; ATC/AWaRe/EML left NULL pending authoritative verification.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'ciprofloxacin', 'Ciprofloxacin', 'Fluoroquinolone',
  'Second-generation fluoroquinolone', NULL,
  NULL, NULL,
  'Reused from pilot_2023_antibiotics_reference.csv; ATC/AWaRe/EML left NULL pending authoritative verification.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'clindamycin', 'Clindamycin', 'Lincosamide',
  NULL, 'J01FF01',
  'access', true,
  'Verified in Step 2A-SQL (2026-12-31).', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'ertapenem', 'Ertapenem', 'Carbapenem',
  NULL, NULL,
  NULL, NULL,
  'Reused from pilot_2023_antibiotics_reference.csv; ATC/AWaRe/EML left NULL pending authoritative verification.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'erythromycin', 'Erythromycin', 'Macrolide',
  NULL, 'J01FA01',
  'watch', NULL,
  'Verified in Step 2A-SQL (2026-12-31); who_essential kept NULL.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'imipenem', 'Imipenem', 'Carbapenem',
  NULL, NULL,
  NULL, NULL,
  'Reused from pilot_2023_antibiotics_reference.csv; ATC/AWaRe/EML left NULL pending authoritative verification.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'levofloxacin', 'Levofloxacin', 'Fluoroquinolone',
  'Third-generation fluoroquinolone', NULL,
  NULL, NULL,
  'Reused from pilot_2023_antibiotics_reference.csv; ATC/AWaRe/EML left NULL pending authoritative verification.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'linezolid', 'Linezolid', 'Oxazolidinone',
  NULL, 'J01XX08',
  'reserve', true,
  'Verified in Step 2A-SQL (2026-12-31).', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'meropenem', 'Meropenem', 'Carbapenem',
  NULL, NULL,
  NULL, NULL,
  'Reused from pilot_2023_antibiotics_reference.csv; ATC/AWaRe/EML left NULL pending authoritative verification.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'oxacillin', 'Oxacillin', 'Beta-lactam',
  'Anti-staphylococcal penicillin', 'J01CF04',
  'access', NULL,
  'WHOCC ATC J01CF04 (systemic); WHO AWaRe 2023: Access (monitoring/therapeutic alternative); who_essential kept NULL pending explicit EML core vs alternative mapping. Verified 2026-12-31.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'piperacillin-tazobactam', 'Piperacillin-tazobactam', 'Beta-lactam / Beta-lactamase inhibitor',
  'Antipseudomonal penicillin combination', NULL,
  NULL, NULL,
  'Reused from pilot_2023_antibiotics_reference.csv; ATC/AWaRe/EML left NULL pending authoritative verification.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'teicoplanin', 'Teicoplanin', 'Glycopeptide',
  NULL, 'J01XA02',
  'watch', false,
  'Verified in Step 2A-SQL (2026-12-31).', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'tetracycline', 'Tetracycline', 'Tetracycline',
  NULL, 'J01AA07',
  'access', NULL,
  'WHOCC ATC J01AA07 (systemic); WHO AWaRe 2023: Access; who_essential kept NULL because systemic vs ophthalmic 1% ointment status differs on WHO eEML. Verified 2026-12-31.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'tigecycline', 'Tigecycline', 'Glycylcycline',
  NULL, 'J01AA12',
  'reserve', false,
  'WHOCC ATC J01AA12 (parenteral); WHO AWaRe 2023: Reserve; removed from core WHO EML in 2019 (tracked in AWaRe). Verified 2026-12-31.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'trimethoprim-sulfamethoxazole', 'Trimethoprim-sulfamethoxazole', 'Sulfonamide / Trimethoprim',
  'Folate pathway inhibitor', NULL,
  NULL, NULL,
  'Reused from pilot_2023_antibiotics_reference.csv (raw label ''cotrimoxazole''); ATC/AWaRe/EML left NULL pending authoritative verification.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'vancomycin', 'Vancomycin', 'Glycopeptide',
  NULL, 'J01XA01',
  'watch', true,
  'WHOCC ATC J01XA01 (parenteral systemic); WHO AWaRe 2023: Watch; WHO EML listed essential medicine. Verified 2026-12-31.', false
) ON CONFLICT (code) DO NOTHING;

-- 4. Insert 551 eligible susceptible (% S) observations (unpublished, pending)
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  391, 249, 63.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC1:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  391, 42, 10.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC1:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  391, 69, 17.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC1:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  391, 25, 6.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC1:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  391, 163, 41.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC1:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  391, 190, 48.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC1:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  391, 88, 22.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC1:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  391, 201, 51.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC1:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  391, 136, 34.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC1:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  403, 353, 87.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC10:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  403, 111, 27.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC10:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  403, 66, 16.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC10:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  403, 335, 83.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC10:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  322, 261, 81.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC10:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  403, 336, 83.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC10:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  403, 246, 61,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC10:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  111, 57, 51.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC11:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  110, 10, 9.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC11:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  110, 14, 12.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC11:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  111, 8, 7.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC11:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  94, 40, 42.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC11:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  111, 52, 46.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC11:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  110, 11, 10,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC11:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  111, 52, 46.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC11:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  111, 28, 25.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC11:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  182, 95, 52.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC12:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  151, 2, 1.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC12:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  176, 13, 7.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC12:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  182, 2, 1.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC12:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  178, 80, 44.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC12:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  180, 87, 48.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC12:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  163, 6, 3.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC12:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  182, 90, 49.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC12:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  182, 38, 20.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC12:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  109, 81, 74.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC13:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  108, 58, 53.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC13:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  109, 5, 4.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC13:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  35, 23, 65.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC13:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  109, 86, 78.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC13:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  77, 6, 7.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC13:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  109, 91, 83.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC13:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  108, 49, 45.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC13:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  380, 329, 86.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC14:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  380, 68, 17.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC14:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  380, 18, 4.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC14:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  380, 287, 75.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC14:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  380, 323, 85,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC14:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  380, 321, 84.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC14:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  380, 231, 60.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC14:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  310, 270, 87.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC15:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  310, 27, 8.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC15:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  287, 31, 10.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC15:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  310, 13, 4.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC15:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  310, 301, 97.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC15:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  305, 37, 12.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC15:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  310, 300, 96.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC15:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  309, 135, 43.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC15:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  199, 50, 25.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC16:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  199, 6, 3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC16:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  199, 12, 6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC16:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  199, 23, 11.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC16:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  199, 95, 47.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC16:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  199, 80, 40.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC16:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  199, 40, 20.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC16:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  199, 135, 67.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC16:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  198, 15, 7.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC16:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  152, 125, 82.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC17:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  148, 119, 80.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC17:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  152, 113, 74.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC17:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  152, 117, 77,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC17:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  152, 120, 78.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC17:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  152, 119, 78.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC17:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  151, 111, 73.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC17:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC18', NULL, NULL,
  45, 26, 57.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC18:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC18; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC18', NULL, NULL,
  45, 4, 8.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC18:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC18; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC18', NULL, NULL,
  45, 4, 8.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC18:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC18; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC18', NULL, NULL,
  45, 16, 35.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC18:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC18; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC18', NULL, NULL,
  45, 19, 42.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC18:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC18; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC18', NULL, NULL,
  45, 24, 53.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC18:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC18; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC18', NULL, NULL,
  45, 18, 40,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC18:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC18; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC18', NULL, NULL,
  45, 23, 51.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC18:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC18; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC18', NULL, NULL,
  45, 15, 33.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC18:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC18; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  819, 392, 47.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC19:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  818, 29, 3.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC19:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  819, 116, 14.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC19:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  819, 57, 7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC19:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  819, 333, 40.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC19:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  819, 267, 32.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC19:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  819, 82, 10,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC19:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  819, 322, 39.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC19:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  818, 267, 32.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC19:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  1578, 1163, 73.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC2:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  1222, 65, 5.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC2:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  549, 96, 17.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC2:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  1575, 130, 8.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC2:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  961, 458, 47.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC2:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  1578, 771, 48.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC2:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  127, 10, 7.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC2:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  1574, 861, 54.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC2:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  1553, 556, 35.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC2:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  256, 207, 80.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC20:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  242, 12, 5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC20:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  238, 12, 5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC20:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  256, 22, 8.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC20:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  151, 72, 47.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC20:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  232, 136, 58.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC20:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  231, 33, 14.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC20:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  256, 154, 60.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC20:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  256, 45, 17.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC20:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  43, 4, 9.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC21:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  35, 3, 8.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC21:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  38, 4, 10.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC21:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  43, 1, 2.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC21:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  43, 22, 51.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC21:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  39, 3, 7.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC21:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  43, 19, 44.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC21:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  43, 3, 7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  87, '86', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p87:Table 3.10:RC21:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 87 (printed p. 86), Table 3.10; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  504, 318, 63.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC3:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  504, 136, 27,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC3:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  504, 148, 29.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC3:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  504, 138, 27.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC3:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  504, 422, 83.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC3:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  504, 425, 84.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC3:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  504, 149, 29.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC3:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  504, 424, 84.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC3:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  502, 182, 36.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC3:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  1004, 580, 57.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC4:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  977, 207, 21.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC4:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  959, 232, 24.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC4:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  993, 229, 23.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC4:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  204, 133, 65.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC4:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  978, 694, 71,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC4:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  979, 694, 70.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC4:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  988, 521, 52.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC4:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  306, 271, 88.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC5:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  275, 0, 0,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC5:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  306, 28, 9.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC5:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  306, 216, 70.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC5:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  306, 255, 83.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC5:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  306, 243, 79.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC5:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  306, 173, 56.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC5:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  237, 174, 73.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC6:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  237, 2, 0.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC6:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  236, 156, 66.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC6:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  237, 166, 70,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC6:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  237, 162, 68.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC6:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  237, 113, 47.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC6:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  115, 87, 75.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC7:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  44, 4, 9.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC7:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  34, 18, 52.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC7:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  115, 11, 9.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC7:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  100, 79, 79,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC7:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  109, 85, 78,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC7:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  115, 93, 80.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC7:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  111, 62, 55.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC7:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  264, 232, 87.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC8:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  255, 68, 26.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC8:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  263, 87, 33.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC8:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  264, 23, 8.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC8:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  256, 195, 76.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC8:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  264, 215, 81.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC8:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  262, 26, 9.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC8:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  264, 210, 79.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC8:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  264, 163, 61.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC8:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  203, 133, 65.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC9:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  203, 49, 24.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC9:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  203, 69, 34,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC9:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  203, 39, 19.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC9:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  203, 133, 65.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC9:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  203, 126, 62.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC9:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  203, 55, 27.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC9:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  203, 156, 76.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC9:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  203, 116, 57.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.10',
  86, '85', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p86:Table 3.10:RC9:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 86 (printed p. 85), Table 3.10; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  362, 103, 28.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC1:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  362, 42, 11.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC1:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  362, 49, 13.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC1:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  362, 48, 13.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC1:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  362, 92, 25.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC1:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  362, 103, 28.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC1:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  362, 72, 19.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC1:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  362, 99, 27.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC1:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  362, 77, 21.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC1:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  476, 268, 56.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC10:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  475, 169, 35.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC10:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  476, 142, 29.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC10:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  476, 264, 55.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC10:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  373, 169, 45.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC10:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  476, 269, 56.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC10:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  474, 188, 39.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC10:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  290, 33, 11.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC11:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  287, 19, 6.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC11:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  287, 24, 8.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC11:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  289, 15, 5.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC11:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  222, 25, 11.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC11:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  289, 47, 16.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC11:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  282, 23, 8.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC11:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  289, 47, 16.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC11:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  287, 20, 7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC11:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  189, 36, 19,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC12:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  157, 6, 3.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC12:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  178, 17, 9.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC12:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  188, 11, 5.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC12:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  179, 27, 15.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC12:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  188, 29, 15.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC12:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  166, 19, 11.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC12:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  188, 31, 16.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC12:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  187, 24, 12.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC12:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  81, 23, 28.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC13:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  81, 18, 22.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC13:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  81, 3, 3.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC13:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  81, 25, 30.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC13:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  52, 8, 15.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC13:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  81, 28, 34.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC13:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  78, 12, 15.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC13:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  268, 166, 61.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC14:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  268, 104, 38.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC14:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  268, 80, 29.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC14:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  267, 166, 62.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC14:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  268, 171, 63.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC14:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  268, 173, 64.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC14:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  268, 134, 50,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC14:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  377, 110, 29.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC15:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  376, 29, 7.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC15:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  316, 25, 7.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC15:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  377, 27, 7.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC15:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  377, 194, 51.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC15:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  374, 50, 13.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC15:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  377, 188, 49.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC15:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  376, 75, 19.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC15:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  218, 53, 24.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC16:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  218, 6, 2.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC16:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  217, 13, 6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC16:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  218, 30, 13.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC16:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  218, 86, 39.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC16:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  218, 56, 25.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC16:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  216, 54, 25,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC16:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  218, 103, 47.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC16:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  218, 9, 4.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC16:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  141, 74, 52.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC17:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  139, 66, 47.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC17:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  141, 63, 44.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC17:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  141, 63, 44.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC17:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  141, 64, 45.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC17:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  141, 63, 44.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC17:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  141, 54, 38.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC17:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC18', NULL, NULL,
  91, 51, 56,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC18:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC18; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC18', NULL, NULL,
  91, 25, 27.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC18:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC18; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC18', NULL, NULL,
  91, 13, 14.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC18:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC18; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC18', NULL, NULL,
  91, 41, 45.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC18:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC18; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC18', NULL, NULL,
  91, 53, 58.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC18:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC18; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC18', NULL, NULL,
  91, 54, 59.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC18:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC18; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC18', NULL, NULL,
  91, 50, 54.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC18:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC18; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC18', NULL, NULL,
  91, 56, 61.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC18:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC18; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC18', NULL, NULL,
  91, 41, 45.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC18:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC18; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  1132, 281, 24.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC19:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  1131, 28, 2.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC19:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  1132, 86, 7.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC19:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  1132, 56, 4.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC19:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  1132, 270, 23.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC19:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  1132, 235, 20.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC19:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  1132, 105, 9.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC19:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  1132, 246, 21.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC19:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  1131, 219, 19.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC19:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  859, 267, 31.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC2:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  573, 45, 7.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC2:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  431, 68, 15.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC2:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  854, 85, 10,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC2:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  354, 88, 24.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC2:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  854, 181, 21.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC2:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  75, 6, 8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC2:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  854, 208, 24.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC2:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  837, 174, 20.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC2:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  207, 54, 26.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC20:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  190, 15, 7.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC20:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  185, 14, 7.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC20:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  207, 23, 11.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC20:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  126, 19, 15.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC20:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  191, 40, 20.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC20:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  195, 29, 14.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC20:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  207, 42, 20.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC20:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  206, 11, 5.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC20:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  74, 1, 1.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC21:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  68, 12, 17.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC21:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  67, 3, 4.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC21:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  75, 7, 9.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC21:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  74, 25, 33.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC21:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  71, 20, 28.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC21:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  74, 15, 20.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC21:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  74, 1, 1.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  89, '88', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p89:Table 3.11:RC21:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 89 (printed p. 88), Table 3.11; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  143, 69, 48.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC3:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  143, 58, 40.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC3:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  143, 60, 42,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC3:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  143, 61, 42.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC3:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  143, 79, 55.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC3:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  143, 80, 55.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC3:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  143, 62, 43.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC3:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  143, 81, 56.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC3:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  143, 36, 25.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC3:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  1080, 366, 33.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC4:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  1064, 317, 29.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC4:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  1037, 371, 35.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC4:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  1071, 294, 27.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC4:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  167, 48, 28.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC4:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  1065, 578, 54.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC4:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  1066, 578, 54.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC4:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  1076, 427, 39.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC4:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  283, 203, 71.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC5:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  255, 23, 9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC5:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  283, 92, 32.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC5:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  283, 181, 64,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC5:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  283, 186, 65.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC5:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  283, 186, 65.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC5:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  282, 148, 52.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC5:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  413, 115, 27.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC6:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  413, 39, 9.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC6:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  411, 98, 23.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC6:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  413, 105, 25.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC6:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  413, 104, 25.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC6:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  413, 78, 18.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC6:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  143, 55, 38.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC7:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  52, 5, 9.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC7:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  40, 14, 35,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC7:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  142, 24, 16.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC7:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  115, 38, 33,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC7:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  138, 39, 28.3,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC7:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  142, 41, 28.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC7:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  138, 34, 24.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC7:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  279, 109, 39.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC8:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  274, 64, 23.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC8:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  279, 74, 26.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC8:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  279, 59, 21.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC8:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  275, 96, 34.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC8:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  279, 102, 36.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC8:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  277, 57, 20.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC8:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  279, 105, 37.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC8:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  279, 84, 30.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC8:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  251, 102, 40.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC9:amikacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'amikacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  249, 66, 26.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC9:cefotaxime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  250, 73, 29.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC9:ceftazidime', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ceftazidime'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  251, 58, 23.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC9:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  251, 95, 37.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC9:ertapenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  251, 85, 33.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC9:imipenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  250, 91, 36.4,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC9:levofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'levofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  251, 101, 40.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC9:meropenem', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  251, 93, 37.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 3.11',
  88, '87', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p88:Table 3.11:RC9:piperacillin-tazobactam', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 88 (printed p. 87), Table 3.11; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'klebsiella-pneumoniae'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  343, 124, 36.2,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC1:cefoxitin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  343, 44, 12.8,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC1:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  339, 223, 65.8,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC1:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  343, 287, 83.7,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC1:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  343, 132, 38.5,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC1:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  343, 343, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC1:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  343, 274, 79.9,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC1:tetracycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tetracycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  1, 0, 0,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC1:tigecycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tigecycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC1', NULL, NULL,
  343, 343, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC1:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC1; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  408, 275, 67.4,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC10:cefoxitin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  408, 66, 16.2,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC10:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  408, 310, 76,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC10:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  408, 362, 88.7,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC10:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  408, 164, 40.2,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC10:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  408, 408, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC10:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  408, 408, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC10:teicoplanin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'teicoplanin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC10', NULL, NULL,
  408, 408, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC10:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC10; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  231, 63, 27.3,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC11:cefoxitin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  232, 15, 6.5,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC11:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  232, 180, 77.6,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC11:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  232, 126, 54.3,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC11:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  232, 73, 31.5,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC11:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  232, 232, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC11:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  230, 68, 29.6,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC11:oxacillin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'oxacillin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  231, 231, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC11:teicoplanin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'teicoplanin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  232, 183, 78.9,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC11:tetracycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tetracycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  46, 46, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC11:tigecycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tigecycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC11', NULL, NULL,
  232, 232, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC11:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC11; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  187, 91, 48.7,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC12:cefoxitin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  191, 4, 2.1,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC12:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  191, 153, 80.1,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC12:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  191, 92, 48.2,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC12:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  191, 72, 37.7,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC12:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  191, 173, 90.6,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC12:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  183, 87, 47.5,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC12:oxacillin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'oxacillin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  190, 190, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC12:teicoplanin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'teicoplanin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  190, 166, 87.4,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC12:tetracycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tetracycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  189, 189, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC12:tigecycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tigecycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC12', NULL, NULL,
  191, 191, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC12:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC12; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  74, 38, 51.4,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC13:cefoxitin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  76, 10, 13.2,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC13:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  76, 41, 53.9,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC13:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  76, 63, 82.9,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC13:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  75, 13, 17.3,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC13:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  76, 76, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC13:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  49, 39, 79.6,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC13:tetracycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tetracycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC13', NULL, NULL,
  76, 76, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC13:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC13; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  699, 436, 62.4,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC14:cefoxitin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  700, 161, 23,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC14:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  700, 683, 97.6,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC14:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  700, 600, 85.7,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC14:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  700, 304, 43.4,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC14:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  700, 700, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC14:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  700, 437, 62.4,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC14:oxacillin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'oxacillin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  700, 700, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC14:teicoplanin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'teicoplanin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  700, 697, 99.6,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC14:tetracycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tetracycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  700, 700, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC14:tigecycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tigecycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC14', NULL, NULL,
  700, 700, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC14:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC14; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  251, 110, 43.8,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC15:cefoxitin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  251, 24, 9.6,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC15:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  250, 151, 60.4,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC15:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  251, 239, 95.2,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC15:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  251, 84, 33.5,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC15:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  251, 251, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC15:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  251, 224, 89.2,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC15:tetracycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tetracycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC15', NULL, NULL,
  251, 251, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC15:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC15; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  565, 143, 25.3,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC16:cefoxitin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  565, 112, 19.8,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC16:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  565, 349, 61.8,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC16:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  565, 398, 70.4,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC16:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  565, 66, 11.7,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC16:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  565, 545, 96.5,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC16:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  565, 439, 77.7,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC16:tetracycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tetracycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  203, 203, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC16:tigecycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tigecycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC16', NULL, NULL,
  565, 565, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC16:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC16; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  106, 60, 56.6,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC17:cefoxitin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  108, 64, 59.3,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC17:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  108, 70, 64.8,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC17:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  108, 64, 59.3,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC17:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  108, 71, 65.7,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC17:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  108, 108, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC17:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  106, 62, 58.5,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC17:oxacillin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'oxacillin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  108, 108, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC17:teicoplanin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'teicoplanin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  108, 83, 76.9,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC17:tetracycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tetracycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  108, 108, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC17:tigecycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tigecycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC17', NULL, NULL,
  108, 108, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC17:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC17; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  276, 118, 42.8,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC19:cefoxitin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  276, 30, 10.9,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC19:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  276, 143, 51.8,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC19:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  276, 181, 65.6,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC19:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  276, 79, 28.6,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC19:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  276, 275, 99.6,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC19:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  276, 66, 23.9,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC19:tetracycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tetracycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  2, 0, 0,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC19:tigecycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tigecycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC19', NULL, NULL,
  276, 276, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC19:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC19; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  1693, 101, 6,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC2:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  1692, 897, 53,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC2:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  1693, 850, 50.2,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC2:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  1035, 343, 33.1,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC2:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  1693, 1692, 99.9,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC2:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  1692, 577, 34.1,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC2:oxacillin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'oxacillin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  844, 844, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC2:teicoplanin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'teicoplanin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC2', NULL, NULL,
  1693, 1691, 99.9,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC2:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC2; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  60, 3, 5,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC20:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  60, 56, 93.3,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC20:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  60, 49, 81.7,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC20:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  60, 19, 31.7,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC20:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  60, 60, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC20:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  56, 18, 32.1,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC20:oxacillin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'oxacillin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  58, 58, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC20:teicoplanin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'teicoplanin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  60, 59, 98.3,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC20:tetracycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tetracycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  47, 47, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC20:tigecycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tigecycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC20', NULL, NULL,
  60, 60, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC20:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC20; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  69, 8, 11.6,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC21:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  69, 53, 76.8,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC21:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  69, 49, 71,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC21:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  69, 10, 14.5,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC21:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  69, 65, 94.2,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC21:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  67, 40, 59.7,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC21:oxacillin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'oxacillin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  67, 67, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC21:teicoplanin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'teicoplanin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  69, 63, 91.3,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC21:tetracycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tetracycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  64, 64, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC21:tigecycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tigecycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC21', NULL, NULL,
  69, 69, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  169, '168', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p169:Table 7.3:RC21:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 169 (printed p. 168), Table 7.3; regional_centre=RC21; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  338, 189, 55.9,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC3:cefoxitin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  338, 308, 91.1,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC3:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  338, 199, 58.9,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC3:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  338, 320, 94.7,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC3:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  338, 161, 47.6,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC3:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  338, 334, 98.8,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC3:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  216, 200, 92.6,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC3:tetracycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tetracycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC3', NULL, NULL,
  338, 338, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC3:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC3; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  2098, 1531, 73,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC4:cefoxitin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  2099, 809, 38.5,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC4:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  2099, 1801, 85.8,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC4:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  2099, 1952, 93,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC4:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  2099, 1201, 57.2,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC4:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  2099, 2099, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC4:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  371, 62, 16.7,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC4:oxacillin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'oxacillin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  720, 720, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC4:teicoplanin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'teicoplanin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  2099, 1962, 93.5,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC4:tetracycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tetracycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  666, 666, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC4:tigecycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tigecycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC4', NULL, NULL,
  2099, 2099, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC4:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC4; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  231, 139, 60.2,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC5:cefoxitin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  236, 39, 16.5,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC5:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  236, 229, 97,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC5:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  236, 163, 69.1,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC5:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  235, 61, 26,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC5:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  236, 236, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC5:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  236, 144, 61,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC5:oxacillin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'oxacillin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  162, 162, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC5:teicoplanin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'teicoplanin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  226, 195, 86.3,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC5:tetracycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tetracycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC5', NULL, NULL,
  236, 236, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC5:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC5; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  329, 139, 42.2,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC6:cefoxitin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  338, 13, 3.8,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC6:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  338, 228, 67.5,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC6:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  338, 155, 45.9,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC6:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  338, 102, 30.2,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC6:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  338, 336, 99.4,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC6:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  38, 13, 34.2,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC6:oxacillin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'oxacillin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  335, 335, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC6:teicoplanin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'teicoplanin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  320, 272, 85,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC6:tetracycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tetracycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC6', NULL, NULL,
  338, 338, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC6:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC6; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  38, 27, 71.1,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC7:cefoxitin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  77, 10, 13,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC7:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  73, 61, 83.6,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC7:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  77, 46, 59.7,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC7:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  75, 26, 34.7,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC7:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  77, 77, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC7:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  61, 27, 44.3,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC7:oxacillin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'oxacillin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  65, 65, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC7:teicoplanin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'teicoplanin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  73, 61, 83.6,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC7:tetracycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tetracycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  58, 58, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC7:tigecycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tigecycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC7', NULL, NULL,
  77, 77, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC7:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC7; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  257, 170, 66.1,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC8:cefoxitin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  260, 50, 19.2,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC8:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  260, 254, 97.7,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC8:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  260, 199, 76.5,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC8:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  257, 94, 36.6,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC8:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  260, 259, 99.6,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC8:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  260, 170, 65.4,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC8:oxacillin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'oxacillin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  260, 260, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC8:teicoplanin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'teicoplanin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  260, 251, 96.5,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC8:tetracycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tetracycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  260, 260, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC8:tigecycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tigecycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC8', NULL, NULL,
  260, 260, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC8:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC8; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  309, 149, 48.2,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC9:cefoxitin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  309, 46, 14.9,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC9:ciprofloxacin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  291, 244, 83.8,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC9:clindamycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  309, 270, 87.4,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC9:trimethoprim-sulfamethoxazole', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  290, 87, 30,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC9:erythromycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  309, 307, 99.4,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC9:linezolid', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  309, 276, 89.3,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC9:tetracycline', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'tetracycline'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_except_faeces_urine',
  'all', 'RC9', NULL, NULL,
  309, 309, 100,
  NULL, NULL,
  'pending', false, false,
  ARRAY['rc_panel_changed(baseline=2022,added=[],dropped=[RC18])']::text[], '1725536060_annual_report_2023.pdf', 'Table 7.3',
  168, '167', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p168:Table 7.3:RC9:vancomycin', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 168 (printed p. 167), Table 7.3; regional_centre=RC9; all samples except faeces and urine.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'vancomycin'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2017, 2017, 2017, '2017',
  'susceptible', NULL, 'all_samples',
  'all', 'national', NULL, NULL,
  1332, 851, 63.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 7.9',
  175, '174', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p175:Table 7.9:MRSA:trimethoprim-sulfamethoxazole:2017', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 175 (printed p. 174), Table 7.9 ("Year wise susceptibility trends of MRSA from all samples"); retrospective column Year-2017.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'mrsa'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2018, 2018, 2018, '2018',
  'susceptible', NULL, 'all_samples',
  'all', 'national', NULL, NULL,
  3006, 1701, 56.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 7.9',
  175, '174', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p175:Table 7.9:MRSA:trimethoprim-sulfamethoxazole:2018', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 175 (printed p. 174), Table 7.9 ("Year wise susceptibility trends of MRSA from all samples"); retrospective column Year-2018.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'mrsa'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2019, 2019, 2019, '2019',
  'susceptible', NULL, 'all_samples',
  'all', 'national', NULL, NULL,
  4848, 3127, 64.5,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 7.9',
  175, '174', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p175:Table 7.9:MRSA:trimethoprim-sulfamethoxazole:2019', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 175 (printed p. 174), Table 7.9 ("Year wise susceptibility trends of MRSA from all samples"); retrospective column Year-2019.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'mrsa'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2020, 2020, 2020, '2020',
  'susceptible', NULL, 'all_samples',
  'all', 'national', NULL, NULL,
  2449, 1484, 60.6,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 7.9',
  175, '174', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p175:Table 7.9:MRSA:trimethoprim-sulfamethoxazole:2020', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 175 (printed p. 174), Table 7.9 ("Year wise susceptibility trends of MRSA from all samples"); retrospective column Year-2020.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'mrsa'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2021, 2021, 2021, '2021',
  'susceptible', NULL, 'all_samples',
  'all', 'national', NULL, NULL,
  2961, 1796, 60.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 7.9',
  175, '174', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p175:Table 7.9:MRSA:trimethoprim-sulfamethoxazole:2021', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 175 (printed p. 174), Table 7.9 ("Year wise susceptibility trends of MRSA from all samples"); retrospective column Year-2021.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'mrsa'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2022, 2022, 2022, '2022',
  'susceptible', NULL, 'all_samples',
  'all', 'national', NULL, NULL,
  4013, 2771, 69.1,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 7.9',
  175, '174', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p175:Table 7.9:MRSA:trimethoprim-sulfamethoxazole:2022', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 175 (printed p. 174), Table 7.9 ("Year wise susceptibility trends of MRSA from all samples"); retrospective column Year-2022.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'mrsa'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_samples',
  'all', 'national', NULL, NULL,
  4311, 2792, 64.8,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 7.9',
  175, '174', 'pdf_table_verified', 'Note: Table 7.9 (2023) matches Table 7.1 (N=4,311); Table 7.2 prints slightly different denominators (cotrimoxazole N=4,343; linezolid N=4,312).',
  '1725536060_annual_report_2023.pdf#p175:Table 7.9:MRSA:trimethoprim-sulfamethoxazole:2023', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 175 (printed p. 174), Table 7.9 ("Year wise susceptibility trends of MRSA from all samples"); retrospective column Year-2023.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'mrsa'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2017, 2017, 2017, '2017',
  'susceptible', NULL, 'all_samples',
  'all', 'national', NULL, NULL,
  1794, 1779, 99.2,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 7.9',
  175, '174', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p175:Table 7.9:MRSA:linezolid:2017', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 175 (printed p. 174), Table 7.9 ("Year wise susceptibility trends of MRSA from all samples"); retrospective column Year-2017.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'mrsa'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2018, 2018, 2018, '2018',
  'susceptible', NULL, 'all_samples',
  'all', 'national', NULL, NULL,
  3296, 3228, 97.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 7.9',
  175, '174', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p175:Table 7.9:MRSA:linezolid:2018', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 175 (printed p. 174), Table 7.9 ("Year wise susceptibility trends of MRSA from all samples"); retrospective column Year-2018.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'mrsa'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2019, 2019, 2019, '2019',
  'susceptible', NULL, 'all_samples',
  'all', 'national', NULL, NULL,
  5001, 4936, 98.7,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 7.9',
  175, '174', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p175:Table 7.9:MRSA:linezolid:2019', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 175 (printed p. 174), Table 7.9 ("Year wise susceptibility trends of MRSA from all samples"); retrospective column Year-2019.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'mrsa'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2020, 2020, 2020, '2020',
  'susceptible', NULL, 'all_samples',
  'all', 'national', NULL, NULL,
  2500, 2476, 99,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 7.9',
  175, '174', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p175:Table 7.9:MRSA:linezolid:2020', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 175 (printed p. 174), Table 7.9 ("Year wise susceptibility trends of MRSA from all samples"); retrospective column Year-2020.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'mrsa'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2021, 2021, 2021, '2021',
  'susceptible', NULL, 'all_samples',
  'all', 'national', NULL, NULL,
  3319, 3317, 99.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 7.9',
  175, '174', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p175:Table 7.9:MRSA:linezolid:2021', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 175 (printed p. 174), Table 7.9 ("Year wise susceptibility trends of MRSA from all samples"); retrospective column Year-2021.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'mrsa'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2022, 2022, 2022, '2022',
  'susceptible', NULL, 'all_samples',
  'all', 'national', NULL, NULL,
  4173, 4084, 97.9,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 7.9',
  175, '174', 'pdf_table_verified', NULL,
  '1725536060_annual_report_2023.pdf#p175:Table 7.9:MRSA:linezolid:2022', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 175 (printed p. 174), Table 7.9 ("Year wise susceptibility trends of MRSA from all samples"); retrospective column Year-2022.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'mrsa'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
  number_tested, reported_numerator, reported_percentage,
  number_resistant, reported_resistance_pct,
  data_quality_status, publication_eligible, is_published,
  quality_flags, source_report_name, source_table_ref,
  pdf_page, printed_page, extraction_method, source_footnote,
  source_row_ref, provenance_notes
)
SELECT
  d.id, c.id, o.id, a.id,
  2023, 2023, 2023, '2023',
  'susceptible', NULL, 'all_samples',
  'all', 'national', NULL, NULL,
  4311, 4266, 99,
  NULL, NULL,
  'pending', false, false,
  '{}'::text[], '1725536060_annual_report_2023.pdf', 'Table 7.9',
  175, '174', 'pdf_table_verified', 'Note: Table 7.9 (2023) matches Table 7.1 (N=4,311); Table 7.2 prints slightly different denominators (cotrimoxazole N=4,343; linezolid N=4,312).',
  '1725536060_annual_report_2023.pdf#p175:Table 7.9:MRSA:linezolid:2023', 'Verified against 1725536060_annual_report_2023.pdf PDF p. 175 (printed p. 174), Table 7.9 ("Year wise susceptibility trends of MRSA from all samples"); retrospective column Year-2023.'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'mrsa'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'icmr-amrsn-annual-report-2023'
ON CONFLICT DO NOTHING;

-- 5. Hardened per-table, polarity, provenance & quarantine assertions
DO $$
DECLARE
  v_total integer;
  v_t310 integer;
  v_t311 integer;
  v_t73 integer;
  v_t79 integer;
  v_published integer;
  v_eligible integer;
  v_non_pending integer;
  v_bad_polarity integer;
  v_missing_pct integer;
  v_zero_denom integer;
  v_pdf_err_leaks integer;
BEGIN
  SELECT count(*),
         count(*) FILTER (WHERE ro.source_table_ref = 'Table 3.10'),
         count(*) FILTER (WHERE ro.source_table_ref = 'Table 3.11'),
         count(*) FILTER (WHERE ro.source_table_ref = 'Table 7.3'),
         count(*) FILTER (WHERE ro.source_table_ref = 'Table 7.9'),
         count(*) FILTER (WHERE ro.is_published = true),
         count(*) FILTER (WHERE ro.publication_eligible = true),
         count(*) FILTER (WHERE ro.data_quality_status <> 'pending'),
         count(*) FILTER (WHERE ro.reported_measure_type IS DISTINCT FROM 'susceptible' OR ro.number_resistant IS NOT NULL OR ro.reported_resistance_pct IS NOT NULL),
         count(*) FILTER (WHERE ro.reported_percentage IS NULL),
         count(*) FILTER (WHERE ro.number_tested IS NULL OR ro.number_tested <= 0),
         count(*) FILTER (
           WHERE (ro.source_table_ref = 'Table 3.11' AND ro.subnational_region = 'RC7' AND a.code = 'levofloxacin')
              OR (ro.source_table_ref = 'Table 7.3' AND ro.subnational_region = 'RC2' AND a.code = 'tigecycline')
              OR (ro.source_table_ref = 'Table 7.3' AND ro.subnational_region = 'RC3' AND a.code = 'teicoplanin')
         )
  INTO v_total, v_t310, v_t311, v_t73, v_t79, v_published, v_eligible, v_non_pending, v_bad_polarity, v_missing_pct, v_zero_denom, v_pdf_err_leaks
  FROM public.resistance_observations ro
  JOIN public.datasets d ON d.id = ro.dataset_id
  JOIN public.antibiotics a ON a.id = ro.antibiotic_id
  WHERE d.slug = 'icmr-amrsn-annual-report-2023'
    AND ro.source_table_ref IN ('Table 3.10', 'Table 3.11', 'Table 7.3', 'Table 7.9');

  IF v_total <> 551 OR v_t310 <> 173 OR v_t311 <> 172 OR v_t73 <> 192 OR v_t79 <> 14 THEN
    RAISE EXCEPTION 'Step 2D count mismatch: total=% (exp 551), T3.10=%, T3.11=%, T7.3=%, T7.9=%', v_total, v_t310, v_t311, v_t73, v_t79;
  END IF;
  IF v_published > 0 OR v_eligible > 0 OR v_non_pending > 0 THEN
    RAISE EXCEPTION 'Safety check failed: Step 2D rows must stay unpublished, ineligible, and pending';
  END IF;
  IF v_bad_polarity > 0 THEN
    RAISE EXCEPTION 'Polarity leak: % row(s) are not strictly susceptible with NULL resistance cols', v_bad_polarity;
  END IF;
  IF v_missing_pct > 0 OR v_zero_denom > 0 THEN
    RAISE EXCEPTION 'Completeness failed: missing_pct=%, zero_denom=%', v_missing_pct, v_zero_denom;
  END IF;
  IF v_pdf_err_leaks > 0 THEN
    RAISE EXCEPTION 'Quarantine breach: % known PDF-error row(s) leaked', v_pdf_err_leaks;
  END IF;
  RAISE NOTICE 'OK: % Step 2D susceptible rows staged safely (T3.10=%, T3.11=%, T7.3=%, T7.9=%; unpublished, pending, zero leaks).', v_total, v_t310, v_t311, v_t73, v_t79;
END;
$$;

COMMIT;
