-- =============================================================================
-- AMR Sentinel — Real-Data Step 2A-SQL: NARS-Net Staged Import (DRAFT ONLY)
-- =============================================================================
-- Source:
--   - data/processed/narsnet_step2a_validated.csv (90 PDF-verified % R rows)
--   - Quarantined & EXCLUDED: 2 rows (2019 amr37.pdf Table 6 Nitrofurantoin)
-- Prerequisites:
--   - Migrations 0001–0005 MUST be applied before running this file.
-- Guarantees:
--   - Transactional (BEGIN ... COMMIT) with automatic rollback on any error.
--   - Idempotent: ON CONFLICT DO NOTHING prevents duplicate rows on rerun
--     and NEVER overwrites existing pilot 2023 reference rows.
--   - Every observation inserted with:
--       reported_measure_type = 'resistant' (ZERO S/I -> R conversions)
--       is_published = false
--       publication_eligible = false
--       data_quality_status = 'pending'
--   - derived_reported_percentage generated automatically by PostgreSQL.
-- Expected observation rows staged: 90 (2019: 36, 2020: 24, 2021: 30)
--
-- DO NOT EXECUTE AUTOMATICALLY. Gate G2 remains pending.
-- Run manually in Supabase SQL Editor ONLY after explicit human approval.
-- =============================================================================

BEGIN;

-- 1. Ensure India country reference exists (unpublished draft)
INSERT INTO public.countries (iso3_code, iso2_code, numeric_code, name, official_name, is_published)
VALUES ('IND', 'IN', '356', 'India', 'Republic of India', false)
ON CONFLICT (iso3_code) DO NOTHING;

-- 2. Ensure NARS-Net data source exists (unpublished draft)
INSERT INTO public.data_sources (code, name, acronym, source_type, official_url, is_published)
VALUES ('narsnet', 'National Antimicrobial Resistance Surveillance Network (NARS-Net India)', 'NARS-Net', 'national_surveillance', 'https://ncdc.mohfw.gov.in/', false)
ON CONFLICT (code) DO NOTHING;

-- 3. Ensure 3 NARS-Net annual report datasets exist (draft, unpublished)
INSERT INTO public.datasets (
  data_source_id, slug, title, version, coverage_start_year, coverage_end_year,
  source_url, status, validation_status, record_count, is_published
)
SELECT
  ds.id,
  'narsnet-india-annual-report-2019',
  'NARS-Net India Annual Report 2019 (Step 2A Verified % R Subset — Tables 4 & 6)',
  '2019-step2a-v1',
  2019,
  2019,
  'https://ncdc.mohfw.gov.in/uploads/pdf/amr37.pdf',
  'draft',
  'pending',
  36,
  false
FROM public.data_sources ds
WHERE ds.code = 'narsnet'
ON CONFLICT (slug) DO NOTHING;
INSERT INTO public.datasets (
  data_source_id, slug, title, version, coverage_start_year, coverage_end_year,
  source_url, status, validation_status, record_count, is_published
)
SELECT
  ds.id,
  'narsnet-india-annual-report-2020',
  'NARS-Net India Annual Report 2020 (Step 2A Verified % R Subset — Tables 5 & 8)',
  '2020-step2a-v1',
  2020,
  2020,
  'https://ncdc.mohfw.gov.in/uploads/pdf/amr36.pdf',
  'draft',
  'pending',
  24,
  false
FROM public.data_sources ds
WHERE ds.code = 'narsnet'
ON CONFLICT (slug) DO NOTHING;
INSERT INTO public.datasets (
  data_source_id, slug, title, version, coverage_start_year, coverage_end_year,
  source_url, status, validation_status, record_count, is_published
)
SELECT
  ds.id,
  'narsnet-india-annual-report-2021',
  'NARS-Net India Annual Report 2021 (Step 2A Verified % R Subset — Tables 4 & 6)',
  '2021-step2a-v1',
  2021,
  2021,
  'https://ncdc.mohfw.gov.in/uploads/pdf/amr35.pdf',
  'draft',
  'pending',
  30,
  false
FROM public.data_sources ds
WHERE ds.code = 'narsnet'
ON CONFLICT (slug) DO NOTHING;

-- 4. Ensure 2 NCBI-verified NARS-Net organisms exist (unpublished)
INSERT INTO public.organisms (
  code, scientific_name, common_name, taxonomic_rank, gram_status,
  ncbi_taxon_id, who_priority_tier, is_phenotype_subset, description, is_published
) VALUES (
  'escherichia-coli', 'Escherichia coli', 'E. coli',
  'species', 'gram_negative',
  562, NULL,
  false, 'NCBI Taxonomy ID 562 verified via NCBI Taxonomy (2026-12-31). WHO priority tier left NULL pending explicit BPPL 2024 mapping check.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.organisms (
  code, scientific_name, common_name, taxonomic_rank, gram_status,
  ncbi_taxon_id, who_priority_tier, is_phenotype_subset, description, is_published
) VALUES (
  'staphylococcus-aureus', 'Staphylococcus aureus', 'S. aureus',
  'species', 'gram_positive',
  1280, NULL,
  false, 'NCBI Taxonomy ID 1280 verified via NCBI Taxonomy (2026-12-31). WHO priority tier left NULL pending explicit BPPL 2024 mapping check.', false
) ON CONFLICT (code) DO NOTHING;

-- 5. Ensure 20 antibiotics exist (unpublished; 10 WHO-verified new + 10 reused pilot refs left NULL)
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'ampicillin', 'Ampicillin', 'Beta-lactam',
  'Aminopenicillin', NULL,
  NULL, NULL,
  'Reused from pilot_2023_antibiotics_reference.csv; ATC/AWaRe/EML left NULL pending authoritative verification.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'cefepime', 'Cefepime', 'Cephalosporin',
  'Fourth-generation cephalosporin', NULL,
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
  'WHOCC ATC J01DC01 (parenteral); WHO AWaRe 2023: Watch; not listed on WHO EML (tracked for monitoring). Verified 2026-12-31.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'cefuroxime', 'Cefuroxime', 'Cephalosporin',
  'Second-generation cephalosporin', 'J01DC02',
  'watch', true,
  'WHOCC ATC J01DC02 (systemic); WHO AWaRe 2023: Watch; WHO EML listed (second-choice surgical prophylaxis). Verified 2026-12-31.', false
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
  'WHOCC ATC J01FF01 (systemic); WHO AWaRe 2023 (global WHO eEML): Access; listed on WHO EML (specific indications such as bone/joint infections and necrotising fasciitis). Note: some national adaptations classify clindamycin under Watch. Verified 2026-12-31.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'colistin', 'Colistin', 'Polymyxin',
  'Polymyxin E', NULL,
  NULL, NULL,
  'Reused from pilot_2023_antibiotics_reference.csv; ATC/AWaRe/EML left NULL pending authoritative verification.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'doxycycline', 'Doxycycline', 'Tetracycline',
  NULL, 'J01AA02',
  'access', true,
  'WHOCC ATC J01AA02 (systemic); WHO AWaRe 2023: Access; WHO EML core essential medicine. Verified 2026-12-31.', false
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
  'WHOCC ATC J01FA01 (systemic); WHO AWaRe 2023: Watch; who_essential kept NULL because general systemic listing was removed in 2017 while ophthalmic 0.5% and therapeutic-alternative acute pharyngitis notes remain on WHO eEML. Verified 2026-12-31.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'fosfomycin', 'Fosfomycin', 'Phosphonic acid',
  NULL, 'J01XX01',
  NULL, NULL,
  'WHOCC ATC J01XX01 (oral/parenteral). WHO AWaRe 2023 & EML are route-dependent: oral=Watch (not listed on core EML), IV/injection=Reserve (complementary EML); kept NULL because AST tables do not specify route. Verified 2026-12-31.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'gentamicin', 'Gentamicin', 'Aminoglycoside',
  NULL, 'J01GB03',
  'access', true,
  'WHOCC ATC J01GB03 (systemic); WHO AWaRe 2023: Access; WHO EML core essential medicine. Verified 2026-12-31.', false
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
  'linezolid', 'Linezolid', 'Oxazolidinone',
  NULL, 'J01XX08',
  'reserve', true,
  'WHOCC ATC J01XX08 (systemic); WHO AWaRe 2023: Reserve; WHO EML essential medicine (MDR-TB & severe Gram-positive infections). Verified 2026-12-31.', false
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
  'nitrofurantoin', 'Nitrofurantoin', 'Nitrofuran',
  NULL, 'J01XE01',
  'access', true,
  'WHOCC ATC J01XE01 (systemic/oral); WHO AWaRe 2023: Access; WHO EML core essential medicine (acute lower UTI). Verified 2026-12-31.', false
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
  'WHOCC ATC J01XA02 (systemic/parenteral); WHO AWaRe 2023: Watch; not listed on WHO EML (tracked for monitoring). Verified 2026-12-31.', false
) ON CONFLICT (code) DO NOTHING;
INSERT INTO public.antibiotics (
  code, name, antibiotic_class, subclass, atc_code,
  aware_category, who_essential, description, is_published
) VALUES (
  'trimethoprim-sulfamethoxazole', 'Trimethoprim-sulfamethoxazole', 'Sulfonamide / Trimethoprim',
  'Folate pathway inhibitor', NULL,
  NULL, NULL,
  'Reused from pilot_2023_antibiotics_reference.csv (raw NARS-Net label ''cotrimoxazole''); ATC/AWaRe/EML left NULL pending authoritative verification.', false
) ON CONFLICT (code) DO NOTHING;

-- 6. Stage 90 verified NARS-Net % R observations (strictly unpublished, pending)
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'blood+pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  11855, 6994, 59,
  6994, 59,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 4',
  24, '14', 'pdf_table_verified', NULL,
  'amr37.pdf#p24:Table 4:csvL422', 'Visually verified against amr37.pdf PDF p. 24 (printed p. 14), Table 4 ("Resistance profile of Staphylococcus aureus"); specimen=blood+pus_aspirate+osbf (N=13290).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'blood+pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  10638, 7042, 66,
  7042, 66,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 4',
  24, '14', 'pdf_table_verified', NULL,
  'amr37.pdf#p24:Table 4:csvL449', 'Visually verified against amr37.pdf PDF p. 24 (printed p. 14), Table 4 ("Resistance profile of Staphylococcus aureus"); specimen=blood+pus_aspirate+osbf (N=13290).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'blood+pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  12068, 3017, 25,
  3017, 25,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 4',
  24, '14', 'pdf_table_verified', NULL,
  'amr37.pdf#p24:Table 4:csvL476', 'Visually verified against amr37.pdf PDF p. 24 (printed p. 14), Table 4 ("Resistance profile of Staphylococcus aureus"); specimen=blood+pus_aspirate+osbf (N=13290).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'blood+pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  9983, 3813, 38,
  3813, 38,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 4',
  24, '14', 'pdf_table_verified', NULL,
  'amr37.pdf#p24:Table 4:csvL503', 'Visually verified against amr37.pdf PDF p. 24 (printed p. 14), Table 4 ("Resistance profile of Staphylococcus aureus"); specimen=blood+pus_aspirate+osbf (N=13290).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'blood+pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  8480, 840, 10,
  840, 10,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 4',
  24, '14', 'pdf_table_verified', NULL,
  'amr37.pdf#p24:Table 4:csvL530', 'Visually verified against amr37.pdf PDF p. 24 (printed p. 14), Table 4 ("Resistance profile of Staphylococcus aureus"); specimen=blood+pus_aspirate+osbf (N=13290).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'doxycycline'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'blood+pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  12314, 111, 0.9,
  111, 0.9,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 4',
  24, '14', 'pdf_table_verified', NULL,
  'amr37.pdf#p24:Table 4:csvL611', 'Visually verified against amr37.pdf PDF p. 24 (printed p. 14), Table 4 ("Resistance profile of Staphylococcus aureus"); specimen=blood+pus_aspirate+osbf (N=13290).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  4499, 2965, 66,
  2965, 66,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 4',
  24, '14', 'pdf_table_verified', NULL,
  'amr37.pdf#p24:Table 4:csvL413', 'Visually verified against amr37.pdf PDF p. 24 (printed p. 14), Table 4 ("Resistance profile of Staphylococcus aureus"); specimen=blood (N=4976).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  4162, 2322, 56,
  2322, 56,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 4',
  24, '14', 'pdf_table_verified', NULL,
  'amr37.pdf#p24:Table 4:csvL440', 'Visually verified against amr37.pdf PDF p. 24 (printed p. 14), Table 4 ("Resistance profile of Staphylococcus aureus"); specimen=blood (N=4976).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  4644, 3153, 68,
  3153, 68,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 4',
  24, '14', 'pdf_table_verified', NULL,
  'amr37.pdf#p24:Table 4:csvL548', 'Visually verified against amr37.pdf PDF p. 24 (printed p. 14), Table 4 ("Resistance profile of Staphylococcus aureus"); specimen=blood (N=4976).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  4648, 42, 0.9,
  42, 0.9,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 4',
  24, '14', 'pdf_table_verified', NULL,
  'amr37.pdf#p24:Table 4:csvL602', 'Visually verified against amr37.pdf PDF p. 24 (printed p. 14), Table 4 ("Resistance profile of Staphylococcus aureus"); specimen=blood (N=4976).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  7356, 4031, 55,
  4031, 55,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 4',
  24, '14', 'pdf_table_verified', NULL,
  'amr37.pdf#p24:Table 4:csvL436', 'Visually verified against amr37.pdf PDF p. 24 (printed p. 14), Table 4 ("Resistance profile of Staphylococcus aureus"); specimen=pus_aspirate+osbf (N=8314).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  6476, 4715, 73,
  4715, 73,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 4',
  24, '14', 'pdf_table_verified', NULL,
  'amr37.pdf#p24:Table 4:csvL463', 'Visually verified against amr37.pdf PDF p. 24 (printed p. 14), Table 4 ("Resistance profile of Staphylococcus aureus"); specimen=pus_aspirate+osbf (N=8314).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  7634, 1542, 20,
  1542, 20,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 4',
  24, '14', 'pdf_table_verified', NULL,
  'amr37.pdf#p24:Table 4:csvL490', 'Visually verified against amr37.pdf PDF p. 24 (printed p. 14), Table 4 ("Resistance profile of Staphylococcus aureus"); specimen=pus_aspirate+osbf (N=8314).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  7666, 69, 0.9,
  69, 0.9,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 4',
  24, '14', 'pdf_table_verified', NULL,
  'amr37.pdf#p24:Table 4:csvL625', 'Visually verified against amr37.pdf PDF p. 24 (printed p. 14), Table 4 ("Resistance profile of Staphylococcus aureus"); specimen=pus_aspirate+osbf (N=8314).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'blood+urine+pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  14943, 12971, 87,
  12971, 87,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', NULL,
  'amr37.pdf#p29:Table 6:csvL53', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=blood+urine+pus_aspirate+osbf (N=24456).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ampicillin'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'blood+urine+pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  18183, 14219, 78,
  14219, 78,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', NULL,
  'amr37.pdf#p29:Table 6:csvL121', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=blood+urine+pus_aspirate+osbf (N=24456).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'blood+urine+pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  21162, 16718, 79,
  16718, 79,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', NULL,
  'amr37.pdf#p29:Table 6:csvL176', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=blood+urine+pus_aspirate+osbf (N=24456).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'blood+urine+pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  3205, 16, 0.5,
  16, 0.5,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', 'Sensitivity of E. coli against colistin is tested using broth microdilution test method (CLSI M02/M100).',
  'amr37.pdf#p29:Table 6:csvL206', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=blood+urine+pus_aspirate+osbf (N=24456).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'colistin'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'blood+urine+pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  18067, 11563, 64,
  11563, 64,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', NULL,
  'amr37.pdf#p29:Table 6:csvL235', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=blood+urine+pus_aspirate+osbf (N=24456).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'blood+urine+pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  19124, 6120, 32,
  6120, 32,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', NULL,
  'amr37.pdf#p29:Table 6:csvL337', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=blood+urine+pus_aspirate+osbf (N=24456).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  1087, 934, 86,
  934, 86,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', NULL,
  'amr37.pdf#p29:Table 6:csvL44', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=blood (N=1602).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ampicillin'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  1139, 715, 63,
  715, 63,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', NULL,
  'amr37.pdf#p29:Table 6:csvL78', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=blood (N=1602).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefepime'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  1385, 994, 72,
  994, 72,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', NULL,
  'amr37.pdf#p29:Table 6:csvL167', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=blood (N=1602).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  346, 1, 0.3,
  1, 0.3,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', 'Sensitivity of E. coli against colistin is tested using broth microdilution test method (CLSI M02/M100).',
  'amr37.pdf#p29:Table 6:csvL199', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=blood (N=1602).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'colistin'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  1025, 592, 58,
  592, 58,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', NULL,
  'amr37.pdf#p29:Table 6:csvL227', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=blood (N=1602).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  485, 223, 46,
  223, 46,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', NULL,
  'amr37.pdf#p29:Table 6:csvL269', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=blood (N=1602).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  1420, 469, 33,
  469, 33,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', NULL,
  'amr37.pdf#p29:Table 6:csvL328', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=blood (N=1602).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  2563, 2327, 91,
  2327, 91,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', NULL,
  'amr37.pdf#p29:Table 6:csvL65', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=pus_aspirate+osbf (N=4504).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ampicillin'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  3132, 2070, 66,
  2070, 66,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', NULL,
  'amr37.pdf#p29:Table 6:csvL99', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=pus_aspirate+osbf (N=4504).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefepime'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  3310, 2641, 80,
  2641, 80,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', NULL,
  'amr37.pdf#p29:Table 6:csvL133', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=pus_aspirate+osbf (N=4504).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefotaxime'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  540, 7, 1.3,
  7, 1.3,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', 'Sensitivity of E. coli against colistin is tested using broth microdilution test method (CLSI M02/M100).',
  'amr37.pdf#p29:Table 6:csvL217', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=pus_aspirate+osbf (N=4504).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'colistin'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  1289, 505, 39,
  505, 39,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', NULL,
  'amr37.pdf#p29:Table 6:csvL290', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=pus_aspirate+osbf (N=4504).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'urine', 'urine',
  'all', 'national', NULL, NULL,
  11293, 9701, 86,
  9701, 86,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', NULL,
  'amr37.pdf#p29:Table 6:csvL69', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=urine (N=18350).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ampicillin'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'urine', 'urine',
  'all', 'national', NULL, NULL,
  11758, 7748, 66,
  7748, 66,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', NULL,
  'amr37.pdf#p29:Table 6:csvL103', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=urine (N=18350).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefepime'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'urine', 'urine',
  'all', 'national', NULL, NULL,
  2319, 7, 0.3,
  7, 0.3,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', 'Sensitivity of E. coli against colistin is tested using broth microdilution test method (CLSI M02/M100).',
  'amr37.pdf#p29:Table 6:csvL219', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=urine (N=18350).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'colistin'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'urine', 'urine',
  'all', 'national', NULL, NULL,
  14429, 9249, 64,
  9249, 64,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2018)']::text[], 'amr37.pdf', 'Table 6',
  29, '19', 'pdf_table_verified', NULL,
  'amr37.pdf#p29:Table 6:csvL250', 'Visually verified against amr37.pdf PDF p. 29 (printed p. 19), Table 6 ("Resistance profile of E. coli"); specimen=urine (N=18350).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'narsnet-india-annual-report-2019'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'blood+pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  8203, 4664, 57,
  4664, 57,
  'pending', false, false,
  '{}'::text[], 'amr36.pdf', 'Table 5',
  25, '21', 'pdf_table_verified', NULL,
  'amr36.pdf#p25:Table 5:csvL423', 'Visually verified against amr36.pdf PDF p. 25 (printed p. 21), Table 5 ("Resistance profile of Staphylococcus aureus (N= 9,639)"); specimen=blood+pus_aspirate+osbf (N=9639).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'cefoxitin'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'blood+pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  8285, 2232, 27,
  2232, 27,
  'pending', false, false,
  '{}'::text[], 'amr36.pdf', 'Table 5',
  25, '21', 'pdf_table_verified', NULL,
  'amr36.pdf#p25:Table 5:csvL477', 'Visually verified against amr36.pdf PDF p. 25 (printed p. 21), Table 5 ("Resistance profile of Staphylococcus aureus (N= 9,639)"); specimen=blood+pus_aspirate+osbf (N=9639).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'blood+pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  6872, 2947, 43,
  2947, 43,
  'pending', false, false,
  '{}'::text[], 'amr36.pdf', 'Table 5',
  25, '21', 'pdf_table_verified', NULL,
  'amr36.pdf#p25:Table 5:csvL504', 'Visually verified against amr36.pdf PDF p. 25 (printed p. 21), Table 5 ("Resistance profile of Staphylococcus aureus (N= 9,639)"); specimen=blood+pus_aspirate+osbf (N=9639).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'blood+pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  5489, 725, 13,
  725, 13,
  'pending', false, false,
  '{}'::text[], 'amr36.pdf', 'Table 5',
  25, '21', 'pdf_table_verified', NULL,
  'amr36.pdf#p25:Table 5:csvL531', 'Visually verified against amr36.pdf PDF p. 25 (printed p. 21), Table 5 ("Resistance profile of Staphylococcus aureus (N= 9,639)"); specimen=blood+pus_aspirate+osbf (N=9639).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'doxycycline'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'blood+pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  8086, 4675, 58,
  4675, 58,
  'pending', false, false,
  '{}'::text[], 'amr36.pdf', 'Table 5',
  25, '21', 'pdf_table_verified', NULL,
  'amr36.pdf#p25:Table 5:csvL558', 'Visually verified against amr36.pdf PDF p. 25 (printed p. 21), Table 5 ("Resistance profile of Staphylococcus aureus (N= 9,639)"); specimen=blood+pus_aspirate+osbf (N=9639).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'blood+pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  8011, 1920, 24,
  1920, 24,
  'pending', false, false,
  '{}'::text[], 'amr36.pdf', 'Table 5',
  25, '21', 'pdf_table_verified', NULL,
  'amr36.pdf#p25:Table 5:csvL585', 'Visually verified against amr36.pdf PDF p. 25 (printed p. 21), Table 5 ("Resistance profile of Staphylococcus aureus (N= 9,639)"); specimen=blood+pus_aspirate+osbf (N=9639).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'gentamicin'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'blood+pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  8083, 79, 1,
  79, 1,
  'pending', false, false,
  '{}'::text[], 'amr36.pdf', 'Table 5',
  25, '21', 'pdf_table_verified', NULL,
  'amr36.pdf#p25:Table 5:csvL612', 'Visually verified against amr36.pdf PDF p. 25 (printed p. 21), Table 5 ("Resistance profile of Staphylococcus aureus (N= 9,639)"); specimen=blood+pus_aspirate+osbf (N=9639).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  2866, 1467, 51,
  1467, 51,
  'pending', false, false,
  '{}'::text[], 'amr36.pdf', 'Table 5',
  25, '21', 'pdf_table_verified', NULL,
  'amr36.pdf#p25:Table 5:csvL495', 'Visually verified against amr36.pdf PDF p. 25 (printed p. 21), Table 5 ("Resistance profile of Staphylococcus aureus (N= 9,639)"); specimen=blood (N=4281).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  3572, 929, 26,
  929, 26,
  'pending', false, false,
  '{}'::text[], 'amr36.pdf', 'Table 5',
  25, '21', 'pdf_table_verified', NULL,
  'amr36.pdf#p25:Table 5:csvL576', 'Visually verified against amr36.pdf PDF p. 25 (printed p. 21), Table 5 ("Resistance profile of Staphylococcus aureus (N= 9,639)"); specimen=blood (N=4281).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'gentamicin'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  4684, 1019, 22,
  1019, 22,
  'pending', false, false,
  '{}'::text[], 'amr36.pdf', 'Table 5',
  25, '21', 'pdf_table_verified', NULL,
  'amr36.pdf#p25:Table 5:csvL491', 'Visually verified against amr36.pdf PDF p. 25 (printed p. 21), Table 5 ("Resistance profile of Staphylococcus aureus (N= 9,639)"); specimen=pus_aspirate+osbf (N=5388).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  4032, 1493, 37,
  1493, 37,
  'pending', false, false,
  '{}'::text[], 'amr36.pdf', 'Table 5',
  25, '21', 'pdf_table_verified', NULL,
  'amr36.pdf#p25:Table 5:csvL518', 'Visually verified against amr36.pdf PDF p. 25 (printed p. 21), Table 5 ("Resistance profile of Staphylococcus aureus (N= 9,639)"); specimen=pus_aspirate+osbf (N=5388).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  2867, 402, 14,
  402, 14,
  'pending', false, false,
  '{}'::text[], 'amr36.pdf', 'Table 5',
  25, '21', 'pdf_table_verified', NULL,
  'amr36.pdf#p25:Table 5:csvL545', 'Visually verified against amr36.pdf PDF p. 25 (printed p. 21), Table 5 ("Resistance profile of Staphylococcus aureus (N= 9,639)"); specimen=pus_aspirate+osbf (N=5388).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'doxycycline'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  4487, 2244, 50,
  2244, 50,
  'pending', false, false,
  '{}'::text[], 'amr36.pdf', 'Table 5',
  25, '21', 'pdf_table_verified', NULL,
  'amr36.pdf#p25:Table 5:csvL572', 'Visually verified against amr36.pdf PDF p. 25 (printed p. 21), Table 5 ("Resistance profile of Staphylococcus aureus (N= 9,639)"); specimen=pus_aspirate+osbf (N=5388).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  4592, 43, 1,
  43, 1,
  'pending', false, false,
  '{}'::text[], 'amr36.pdf', 'Table 5',
  25, '21', 'pdf_table_verified', NULL,
  'amr36.pdf#p25:Table 5:csvL626', 'Visually verified against amr36.pdf PDF p. 25 (printed p. 21), Table 5 ("Resistance profile of Staphylococcus aureus (N= 9,639)"); specimen=pus_aspirate+osbf (N=5388).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'linezolid'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  800, 688, 86,
  688, 86,
  'pending', false, false,
  ARRAY['narsnet_specimen_columns_changed(from=2019)']::text[], 'amr36.pdf', 'Table 8',
  33, '29', 'pdf_table_verified', NULL,
  'amr36.pdf#p33:Table 8:csvL45', 'Visually verified against amr36.pdf PDF p. 33 (printed p. 29), Table 8 ("Specimen wise resistance profile of E. coli (N=17,271 )"); specimen=blood (N=1314).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ampicillin'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  856, 573, 67,
  573, 67,
  'pending', false, false,
  ARRAY['narsnet_specimen_columns_changed(from=2019)']::text[], 'amr36.pdf', 'Table 8',
  33, '29', 'pdf_table_verified', NULL,
  'amr36.pdf#p33:Table 8:csvL79', 'Visually verified against amr36.pdf PDF p. 33 (printed p. 29), Table 8 ("Specimen wise resistance profile of E. coli (N=17,271 )"); specimen=blood (N=1314).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefepime'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  345, 2, 0.6,
  2, 0.6,
  'pending', false, false,
  ARRAY['narsnet_specimen_columns_changed(from=2019)']::text[], 'amr36.pdf', 'Table 8',
  33, '29', 'pdf_table_verified', 'Colistin susceptibility testing performed by broth microdilution per CLSI M02 and M100 (report p. 28 printed / PDF p. 32).',
  'amr36.pdf#p33:Table 8:csvL200', 'Visually verified against amr36.pdf PDF p. 33 (printed p. 29), Table 8 ("Specimen wise resistance profile of E. coli (N=17,271 )"); specimen=blood (N=1314).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'colistin'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  272, 109, 40,
  109, 40,
  'pending', false, false,
  ARRAY['narsnet_specimen_columns_changed(from=2019)']::text[], 'amr36.pdf', 'Table 8',
  33, '29', 'pdf_table_verified', NULL,
  'amr36.pdf#p33:Table 8:csvL270', 'Visually verified against amr36.pdf PDF p. 33 (printed p. 29), Table 8 ("Specimen wise resistance profile of E. coli (N=17,271 )"); specimen=blood (N=1314).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  2332, 1468, 63,
  1468, 63,
  'pending', false, false,
  ARRAY['narsnet_specimen_columns_changed(from=2019)']::text[], 'amr36.pdf', 'Table 8',
  33, '29', 'pdf_table_verified', NULL,
  'amr36.pdf#p33:Table 8:csvL100', 'Visually verified against amr36.pdf PDF p. 33 (printed p. 29), Table 8 ("Specimen wise resistance profile of E. coli (N=17,271 )"); specimen=pus_aspirate+osbf (N=4233).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefepime'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  454, 7, 1.5,
  7, 1.5,
  'pending', false, false,
  ARRAY['narsnet_specimen_columns_changed(from=2019)']::text[], 'amr36.pdf', 'Table 8',
  33, '29', 'pdf_table_verified', 'Colistin susceptibility testing performed by broth microdilution per CLSI M02 and M100 (report p. 28 printed / PDF p. 32).',
  'amr36.pdf#p33:Table 8:csvL218', 'Visually verified against amr36.pdf PDF p. 33 (printed p. 29), Table 8 ("Specimen wise resistance profile of E. coli (N=17,271 )"); specimen=pus_aspirate+osbf (N=4233).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'colistin'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate+osbf',
  'all', 'national', NULL, NULL,
  2522, 1613, 64,
  1613, 64,
  'pending', false, false,
  ARRAY['narsnet_specimen_columns_changed(from=2019)']::text[], 'amr36.pdf', 'Table 8',
  33, '29', 'pdf_table_verified', NULL,
  'amr36.pdf#p33:Table 8:csvL248', 'Visually verified against amr36.pdf PDF p. 33 (printed p. 29), Table 8 ("Specimen wise resistance profile of E. coli (N=17,271 )"); specimen=pus_aspirate+osbf (N=4233).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'urine', 'urine',
  'all', 'national', NULL, NULL,
  8796, 6156, 70,
  6156, 70,
  'pending', false, false,
  ARRAY['narsnet_specimen_columns_changed(from=2019)']::text[], 'amr36.pdf', 'Table 8',
  33, '29', 'pdf_table_verified', NULL,
  'amr36.pdf#p33:Table 8:csvL193', 'Visually verified against amr36.pdf PDF p. 33 (printed p. 29), Table 8 ("Specimen wise resistance profile of E. coli (N=17,271 )"); specimen=urine (N=11820).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'urine', 'urine',
  'all', 'national', NULL, NULL,
  493, 31, 6.3,
  31, 6.3,
  'pending', false, false,
  ARRAY['narsnet_specimen_columns_changed(from=2019)']::text[], 'amr36.pdf', 'Table 8',
  33, '29', 'pdf_table_verified', 'Colistin susceptibility testing performed by broth microdilution per CLSI M02 and M100 (report p. 28 printed / PDF p. 32).',
  'amr36.pdf#p33:Table 8:csvL220', 'Visually verified against amr36.pdf PDF p. 33 (printed p. 29), Table 8 ("Specimen wise resistance profile of E. coli (N=17,271 )"); specimen=urine (N=11820).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'colistin'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'urine', 'urine',
  'all', 'national', NULL, NULL,
  9376, 1113, 12,
  1113, 12,
  'pending', false, false,
  ARRAY['narsnet_specimen_columns_changed(from=2019)']::text[], 'amr36.pdf', 'Table 8',
  33, '29', 'pdf_table_verified', NULL,
  'amr36.pdf#p33:Table 8:csvL385', 'Visually verified against amr36.pdf PDF p. 33 (printed p. 29), Table 8 ("Specimen wise resistance profile of E. coli (N=17,271 )"); specimen=urine (N=11820).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'nitrofurantoin'
WHERE d.slug = 'narsnet-india-annual-report-2020'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  5755, 1960, 34,
  1960, 34,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 4',
  24, '15', 'pdf_table_verified', NULL,
  'amr35.pdf#p24:Table 4:csvL469', 'Visually verified against amr35.pdf PDF p. 24 (printed p. 15), Table 4 ("Resistance profile observed in Staphylococcus aureus"); specimen=blood (N=6119).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  5419, 863, 16,
  863, 16,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 4',
  24, '15', 'pdf_table_verified', NULL,
  'amr35.pdf#p24:Table 4:csvL523', 'Visually verified against amr35.pdf PDF p. 24 (printed p. 15), Table 4 ("Resistance profile observed in Staphylococcus aureus"); specimen=blood (N=6119).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'doxycycline'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  5911, 3730, 63,
  3730, 63,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 4',
  24, '15', 'pdf_table_verified', NULL,
  'amr35.pdf#p24:Table 4:csvL550', 'Visually verified against amr35.pdf PDF p. 24 (printed p. 15), Table 4 ("Resistance profile observed in Staphylococcus aureus"); specimen=blood (N=6119).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'blood', 'blood',
  'all', 'national', NULL, NULL,
  1206, 14, 1,
  14, 1,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 4',
  24, '15', 'pdf_table_verified', NULL,
  'amr35.pdf#p24:Table 4:csvL627', 'Visually verified against amr35.pdf PDF p. 24 (printed p. 15), Table 4 ("Resistance profile observed in Staphylococcus aureus"); specimen=blood (N=6119).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'teicoplanin'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'osbf',
  'all', 'national', NULL, NULL,
  524, 209, 40,
  209, 40,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 4',
  24, '15', 'pdf_table_verified', NULL,
  'amr35.pdf#p24:Table 4:csvL451', 'Visually verified against amr35.pdf PDF p. 24 (printed p. 15), Table 4 ("Resistance profile observed in Staphylococcus aureus"); specimen=osbf (N=630).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'osbf',
  'all', 'national', NULL, NULL,
  588, 160, 27,
  160, 27,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 4',
  24, '15', 'pdf_table_verified', NULL,
  'amr35.pdf#p24:Table 4:csvL478', 'Visually verified against amr35.pdf PDF p. 24 (printed p. 15), Table 4 ("Resistance profile observed in Staphylococcus aureus"); specimen=osbf (N=630).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'clindamycin'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'osbf',
  'all', 'national', NULL, NULL,
  514, 191, 37,
  191, 37,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 4',
  24, '15', 'pdf_table_verified', NULL,
  'amr35.pdf#p24:Table 4:csvL505', 'Visually verified against amr35.pdf PDF p. 24 (printed p. 15), Table 4 ("Resistance profile observed in Staphylococcus aureus"); specimen=osbf (N=630).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'osbf',
  'all', 'national', NULL, NULL,
  96, 1, 1,
  1, 1,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 4',
  24, '15', 'pdf_table_verified', NULL,
  'amr35.pdf#p24:Table 4:csvL632', 'Visually verified against amr35.pdf PDF p. 24 (printed p. 15), Table 4 ("Resistance profile observed in Staphylococcus aureus"); specimen=osbf (N=630).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'teicoplanin'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate',
  'all', 'national', NULL, NULL,
  6607, 3884, 59,
  3884, 59,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 4',
  24, '15', 'pdf_table_verified', NULL,
  'amr35.pdf#p24:Table 4:csvL456', 'Visually verified against amr35.pdf PDF p. 24 (printed p. 15), Table 4 ("Resistance profile observed in Staphylococcus aureus"); specimen=pus_aspirate (N=7946).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'ciprofloxacin'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate',
  'all', 'national', NULL, NULL,
  6680, 1803, 27,
  1803, 27,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 4',
  24, '15', 'pdf_table_verified', NULL,
  'amr35.pdf#p24:Table 4:csvL510', 'Visually verified against amr35.pdf PDF p. 24 (printed p. 15), Table 4 ("Resistance profile observed in Staphylococcus aureus"); specimen=pus_aspirate (N=7946).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate',
  'all', 'national', NULL, NULL,
  6215, 796, 13,
  796, 13,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 4',
  24, '15', 'pdf_table_verified', NULL,
  'amr35.pdf#p24:Table 4:csvL537', 'Visually verified against amr35.pdf PDF p. 24 (printed p. 15), Table 4 ("Resistance profile observed in Staphylococcus aureus"); specimen=pus_aspirate (N=7946).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'doxycycline'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate',
  'all', 'national', NULL, NULL,
  7430, 3807, 51,
  3807, 51,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 4',
  24, '15', 'pdf_table_verified', NULL,
  'amr35.pdf#p24:Table 4:csvL564', 'Visually verified against amr35.pdf PDF p. 24 (printed p. 15), Table 4 ("Resistance profile observed in Staphylococcus aureus"); specimen=pus_aspirate (N=7946).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'erythromycin'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate',
  'all', 'national', NULL, NULL,
  1662, 30, 2,
  30, 2,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 4',
  24, '15', 'pdf_table_verified', NULL,
  'amr35.pdf#p24:Table 4:csvL637', 'Visually verified against amr35.pdf PDF p. 24 (printed p. 15), Table 4 ("Resistance profile observed in Staphylococcus aureus"); specimen=pus_aspirate (N=7946).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'staphylococcus-aureus'
JOIN public.antibiotics a ON a.code = 'teicoplanin'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'osbf',
  'all', 'national', NULL, NULL,
  501, 417, 83,
  417, 83,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 6',
  29, '20', 'pdf_table_verified', NULL,
  'amr35.pdf#p29:Table 6:csvL54', 'Visually verified against amr35.pdf PDF p. 29 (printed p. 20), Table 6 ("Resistance profile of Escherichia coli"); specimen=osbf (N=675).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ampicillin'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'osbf',
  'all', 'national', NULL, NULL,
  337, 0, 0,
  0, 0,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 6',
  29, '20', 'pdf_table_verified', 'Colistin susceptibility testing performed by broth microdilution per CLSI M02/M100; 2021 colistin-resistant isolates confirmed at AMR-NRL, NCDC (p. 19 printed / PDF p. 28).',
  'amr35.pdf#p29:Table 6:csvL207', 'Visually verified against amr35.pdf PDF p. 29 (printed p. 20), Table 6 ("Resistance profile of Escherichia coli"); specimen=osbf (N=675).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'colistin'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'osbf',
  'all', 'national', NULL, NULL,
  111, 49, 44,
  49, 44,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 6',
  29, '20', 'pdf_table_verified', NULL,
  'amr35.pdf#p29:Table 6:csvL257', 'Visually verified against amr35.pdf PDF p. 29 (printed p. 20), Table 6 ("Resistance profile of Escherichia coli"); specimen=osbf (N=675).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'doxycycline'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'osbf',
  'all', 'national', NULL, NULL,
  646, 161, 25,
  161, 25,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 6',
  29, '20', 'pdf_table_verified', NULL,
  'amr35.pdf#p29:Table 6:csvL338', 'Visually verified against amr35.pdf PDF p. 29 (printed p. 20), Table 6 ("Resistance profile of Escherichia coli"); specimen=osbf (N=675).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'imipenem'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'osbf',
  'all', 'national', NULL, NULL,
  302, 58, 19,
  58, 19,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 6',
  29, '20', 'pdf_table_verified', NULL,
  'amr35.pdf#p29:Table 6:csvL365', 'Visually verified against amr35.pdf PDF p. 29 (printed p. 20), Table 6 ("Resistance profile of Escherichia coli"); specimen=osbf (N=675).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'osbf',
  'all', 'national', NULL, NULL,
  547, 257, 47,
  257, 47,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 6',
  29, '20', 'pdf_table_verified', NULL,
  'amr35.pdf#p29:Table 6:csvL396', 'Visually verified against amr35.pdf PDF p. 29 (printed p. 20), Table 6 ("Resistance profile of Escherichia coli"); specimen=osbf (N=675).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate',
  'all', 'national', NULL, NULL,
  4986, 4281, 86,
  4281, 86,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 6',
  29, '20', 'pdf_table_verified', NULL,
  'amr35.pdf#p29:Table 6:csvL59', 'Visually verified against amr35.pdf PDF p. 29 (printed p. 20), Table 6 ("Resistance profile of Escherichia coli"); specimen=pus_aspirate (N=6434).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ampicillin'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate',
  'all', 'national', NULL, NULL,
  1847, 0, 0,
  0, 0,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 6',
  29, '20', 'pdf_table_verified', 'Colistin susceptibility testing performed by broth microdilution per CLSI M02/M100; 2021 colistin-resistant isolates confirmed at AMR-NRL, NCDC (p. 19 printed / PDF p. 28).',
  'amr35.pdf#p29:Table 6:csvL212', 'Visually verified against amr35.pdf PDF p. 29 (printed p. 20), Table 6 ("Resistance profile of Escherichia coli"); specimen=pus_aspirate (N=6434).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'colistin'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate',
  'all', 'national', NULL, NULL,
  4971, 2872, 58,
  2872, 58,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 6',
  29, '20', 'pdf_table_verified', NULL,
  'amr35.pdf#p29:Table 6:csvL241', 'Visually verified against amr35.pdf PDF p. 29 (printed p. 20), Table 6 ("Resistance profile of Escherichia coli"); specimen=pus_aspirate (N=6434).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'trimethoprim-sulfamethoxazole'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate',
  'all', 'national', NULL, NULL,
  762, 398, 52,
  398, 52,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 6',
  29, '20', 'pdf_table_verified', NULL,
  'amr35.pdf#p29:Table 6:csvL262', 'Visually verified against amr35.pdf PDF p. 29 (printed p. 20), Table 6 ("Resistance profile of Escherichia coli"); specimen=pus_aspirate (N=6434).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'doxycycline'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate',
  'all', 'national', NULL, NULL,
  1186, 283, 24,
  283, 24,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 6',
  29, '20', 'pdf_table_verified', NULL,
  'amr35.pdf#p29:Table 6:csvL284', 'Visually verified against amr35.pdf PDF p. 29 (printed p. 20), Table 6 ("Resistance profile of Escherichia coli"); specimen=pus_aspirate (N=6434).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ertapenem'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', NULL, 'pus_aspirate',
  'all', 'national', NULL, NULL,
  5293, 2268, 43,
  2268, 43,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 6',
  29, '20', 'pdf_table_verified', NULL,
  'amr35.pdf#p29:Table 6:csvL401', 'Visually verified against amr35.pdf PDF p. 29 (printed p. 20), Table 6 ("Resistance profile of Escherichia coli"); specimen=pus_aspirate (N=6434).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'piperacillin-tazobactam'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'urine', 'urine',
  'all', 'national', NULL, NULL,
  13371, 11357, 85,
  11357, 85,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 6',
  29, '20', 'pdf_table_verified', NULL,
  'amr35.pdf#p29:Table 6:csvL71', 'Visually verified against amr35.pdf PDF p. 29 (printed p. 20), Table 6 ("Resistance profile of Escherichia coli"); specimen=urine (N=17277).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'ampicillin'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'urine', 'urine',
  'all', 'national', NULL, NULL,
  12699, 6862, 54,
  6862, 54,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 6',
  29, '20', 'pdf_table_verified', NULL,
  'amr35.pdf#p29:Table 6:csvL105', 'Visually verified against amr35.pdf PDF p. 29 (printed p. 20), Table 6 ("Resistance profile of Escherichia coli"); specimen=urine (N=17277).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefepime'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'urine', 'urine',
  'all', 'national', NULL, NULL,
  3257, 2581, 79,
  2581, 79,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 6',
  29, '20', 'pdf_table_verified', NULL,
  'amr35.pdf#p29:Table 6:csvL162', 'Visually verified against amr35.pdf PDF p. 29 (printed p. 20), Table 6 ("Resistance profile of Escherichia coli"); specimen=urine (N=17277).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'cefuroxime'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'urine', 'urine',
  'all', 'national', NULL, NULL,
  855, 58, 7,
  58, 7,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 6',
  29, '20', 'pdf_table_verified', NULL,
  'amr35.pdf#p29:Table 6:csvL301', 'Visually verified against amr35.pdf PDF p. 29 (printed p. 20), Table 6 ("Resistance profile of Escherichia coli"); specimen=urine (N=17277).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'fosfomycin'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;
INSERT INTO public.resistance_observations (
  dataset_id, country_id, organism_id, antibiotic_id,
  surveillance_year, period_start_year, period_end_year, period_label,
  reported_measure_type, specimen_category, specimen_scope,
  care_setting, subnational_region, age_group, stratification_label,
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
  'resistant', 'urine', 'urine',
  'all', 'national', NULL, NULL,
  5938, 895, 15,
  895, 15,
  'pending', false, false,
  ARRAY['narsnet_panel_changed(from=2020)', 'narsnet_specimen_columns_changed(from=2020)']::text[], 'amr35.pdf', 'Table 6',
  29, '20', 'pdf_table_verified', NULL,
  'amr35.pdf#p29:Table 6:csvL375', 'Visually verified against amr35.pdf PDF p. 29 (printed p. 20), Table 6 ("Resistance profile of Escherichia coli"); specimen=urine (N=17277).'
FROM public.datasets d
JOIN public.countries c ON c.iso3_code = 'IND'
JOIN public.organisms o ON o.code = 'escherichia-coli'
JOIN public.antibiotics a ON a.code = 'meropenem'
WHERE d.slug = 'narsnet-india-annual-report-2021'
ON CONFLICT DO NOTHING;

-- 7. Exact accounting & safety assertion (rolls back entire txn if violated)
DO $$
DECLARE
  v_total integer;
  v_2019 integer;
  v_2020 integer;
  v_2021 integer;
  v_published integer;
  v_eligible integer;
  v_non_pending integer;
  v_non_resistant integer;
  v_mismatch_counts integer;
  v_quarantined_leaks integer;
BEGIN
  SELECT count(*),
         count(*) FILTER (WHERE d.slug = 'narsnet-india-annual-report-2019'),
         count(*) FILTER (WHERE d.slug = 'narsnet-india-annual-report-2020'),
         count(*) FILTER (WHERE d.slug = 'narsnet-india-annual-report-2021'),
         count(*) FILTER (WHERE ro.is_published = true),
         count(*) FILTER (WHERE ro.publication_eligible = true),
         count(*) FILTER (WHERE ro.data_quality_status <> 'pending'),
         count(*) FILTER (WHERE ro.reported_measure_type IS DISTINCT FROM 'resistant'),
         count(*) FILTER (WHERE ro.number_resistant IS DISTINCT FROM ro.reported_numerator OR ro.reported_resistance_pct IS DISTINCT FROM ro.reported_percentage),
         count(*) FILTER (WHERE d.slug = 'narsnet-india-annual-report-2019' AND a.code = 'nitrofurantoin')
  INTO v_total, v_2019, v_2020, v_2021, v_published, v_eligible, v_non_pending, v_non_resistant, v_mismatch_counts, v_quarantined_leaks
  FROM public.resistance_observations ro
  JOIN public.datasets d ON d.id = ro.dataset_id
  JOIN public.antibiotics a ON a.id = ro.antibiotic_id
  WHERE d.slug IN (
    'narsnet-india-annual-report-2019',
    'narsnet-india-annual-report-2020',
    'narsnet-india-annual-report-2021'
  );

  IF v_total <> 90 OR v_2019 <> 36 OR v_2020 <> 24 OR v_2021 <> 30 THEN
    RAISE EXCEPTION 'Expected 90 staged NARS-Net rows (36/24/30), found total=%, 2019=%, 2020=%, 2021=%', v_total, v_2019, v_2020, v_2021;
  END IF;
  IF v_published > 0 OR v_eligible > 0 OR v_non_pending > 0 THEN
    RAISE EXCEPTION 'Safety check failed: NARS-Net rows must remain unpublished, ineligible, and pending';
  END IF;
  IF v_non_resistant > 0 THEN
    RAISE EXCEPTION 'Polarity check failed: found % non-resistant row(s) in NARS-Net Step 2A', v_non_resistant;
  END IF;
  IF v_mismatch_counts > 0 THEN
    RAISE EXCEPTION 'Count consistency failed: % row(s) differ between resistant and reported columns', v_mismatch_counts;
  END IF;
  IF v_quarantined_leaks > 0 THEN
    RAISE EXCEPTION 'Quarantine breach: % 2019 Nitrofurantoin row(s) found', v_quarantined_leaks;
  END IF;
  RAISE NOTICE 'OK: % NARS-Net Step 2A rows staged safely (unpublished, ineligible, pending, resistant-only).', v_total;
END;
$$;

COMMIT;
