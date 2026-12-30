# AMR Sentinel — Database Schema Documentation

**Schema Version:** Phase 3 (`20261230000001` – `20261230000003`)  
**Engine:** PostgreSQL (Supabase)  
**Scope:** Aggregate antimicrobial resistance (AMR) surveillance data only. No individual patient records or personally identifiable information (PII).

---

## 1. Entity Relationship Diagram

```mermaid
erDiagram
    regions ||--o{ regions : "parent_region_id"
    regions ||--o{ countries : "region_id"
    data_sources ||--o{ datasets : "data_source_id"
    datasets ||--o{ resistance_observations : "dataset_id"
    countries ||--o{ resistance_observations : "country_id"
    organisms ||--o{ resistance_observations : "organism_id"
    antibiotics ||--o{ resistance_observations : "antibiotic_id"

    regions {
        uuid id PK
        text code
        text name
        text scheme
        uuid parent_region_id FK
        boolean is_published
    }

    countries {
        uuid id PK
        text iso3_code UK
        text iso2_code UK
        text numeric_code UK
        text name UK
        uuid region_id FK
        boolean is_published
    }

    organisms {
        uuid id PK
        text code UK
        text scientific_name UK
        text taxonomic_rank
        text gram_status
        integer ncbi_taxon_id UK
        text who_priority_tier
        boolean is_published
    }

    antibiotics {
        uuid id PK
        text code UK
        text name UK
        text antibiotic_class
        text atc_code
        text aware_category
        boolean who_essential
        boolean is_published
    }

    data_sources {
        uuid id PK
        text code UK
        text name UK
        text acronym
        text source_type
        text official_url
        boolean is_published
    }

    datasets {
        uuid id PK
        uuid data_source_id FK
        text slug UK
        text title
        text version
        text status
        text validation_status
        timestamptz published_at
        boolean is_published
    }

    resistance_observations {
        uuid id PK
        uuid dataset_id FK
        uuid country_id FK
        uuid organism_id FK
        uuid antibiotic_id FK
        smallint surveillance_year
        text specimen_category
        integer number_tested
        integer number_resistant
        numeric reported_resistance_pct
        numeric resistance_percentage
        text data_quality_status
        boolean is_published
    }
```

---

## 2. Core Design Principles

1. **Aggregate surveillance only:** Tables model country/year/organism/antibiotic aggregates (optionally stratified by `specimen_category`, `care_setting`, and `age_group`). No patient identifiers exist anywhere.
2. **NULL preservation:** Missing measurements are always stored as `NULL` and **never** replaced with `0`. Zero (`0`) represents an explicitly reported zero measurement.
3. **Derived resistance percentage:**
   `resistance_percentage` is a stored PostgreSQL generated column:
   ```sql
   CASE
     WHEN number_tested IS NOT NULL
       AND number_tested > 0
       AND number_resistant IS NOT NULL
     THEN ROUND((number_resistant::numeric / number_tested::numeric) * 100, 3)
     ELSE reported_resistance_pct
   END
   ```
   - When valid raw counts exist (`number_tested > 0` and `number_resistant IS NOT NULL`), the percentage is derived automatically to 3 decimal places.
   - When counts are unavailable (`NULL`) or `number_tested = 0`, it preserves `reported_resistance_pct` if reported directly by the source, otherwise `NULL`.
4. **Scientific deletion protection:** All foreign keys use `ON DELETE RESTRICT` so cited surveillance data cannot be cascade-deleted accidentally.
5. **Immutable publication consistency:** `datasets` enforces `is_published = false OR (status = 'published' AND published_at IS NOT NULL)`.
6. **Auditability & timestamps:** Every table includes UTC `created_at` and `updated_at` maintained by `public.set_updated_at()` (`SET search_path = ''`).

---

## 3. Table Specifications

### `public.regions`
Geographic and public health surveillance regions (e.g., WHO regions, UN M49 regions).
- **Primary key:** `id uuid`
- **Unique constraints:** `(scheme, code)`, `(scheme, name)`
- **Foreign keys:** `parent_region_id -> regions(id)` (self-referencing, `<> id` check)
- **Checks:** `scheme IN ('who', 'un_m49', 'world_bank', 'custom')`; non-blank `code` and `name`.

### `public.countries`
ISO 3166 standardized country and territory reference records.
- **Primary key:** `id uuid`
- **Unique constraints:** `iso3_code`, `iso2_code` (nullable), `numeric_code` (nullable), `name`
- **Foreign keys:** `region_id -> regions(id)` (nullable)
- **Checks:** `iso3_code ~ '^[A-Z]{3}$'`, `iso2_code ~ '^[A-Z]{2}$'`, `numeric_code ~ '^[0-9]{3}$'`, non-blank `name`.

### `public.organisms`
Standardized pathogen and microorganism reference records.
- **Primary key:** `id uuid`
- **Unique constraints:** `code`, `scientific_name`, `ncbi_taxon_id` (nullable)
- **Checks:**
  - `taxonomic_rank IN ('species', 'genus', 'group', 'complex', 'serovar', 'other')`
  - `gram_status IS NULL OR gram_status IN ('gram_positive', 'gram_negative', 'acid_fast', 'atypical', 'fungal', 'other')`
  - `ncbi_taxon_id IS NULL OR ncbi_taxon_id > 0`
  - `who_priority_tier IS NULL OR who_priority_tier IN ('critical', 'high', 'medium')`

### `public.antibiotics`
Standardized antimicrobial agent reference records.
- **Primary key:** `id uuid`
- **Unique constraints:** `code`, `name`
- **Checks:**
  - `atc_code IS NULL OR atc_code ~ '^[A-Z][0-9]{2}([A-Z]([A-Z]([0-9]{2})?)?)?$'`
  - `aware_category IS NULL OR aware_category IN ('access', 'watch', 'reserve', 'not_classified')`

### `public.data_sources`
Authoritative issuing organizations, surveillance networks, and repositories.
- **Primary key:** `id uuid`
- **Unique constraints:** `code`, `name`
- **Checks:**
  - `source_type IN ('international_agency', 'national_surveillance', 'academic_consortium', 'peer_reviewed_study', 'institutional_repository', 'other')`
  - `official_url` and `license_url` must start with `http://` or `https://` when present.

### `public.datasets`
Versioned dataset releases with validation and provenance metadata.
- **Primary key:** `id uuid`
- **Foreign keys:** `data_source_id -> data_sources(id)`
- **Unique constraints:** `slug`, `(data_source_id, title, version)`
- **Checks:**
  - `slug ~ '^[a-z0-9]+(?:-[a-z0-9]+)*$'`
  - `coverage_start_year`, `coverage_end_year` within `1900..2100`, and `end >= start`
  - `status IN ('draft', 'validating', 'validated', 'published', 'archived', 'deprecated')`
  - `validation_status IN ('pending', 'passed', 'passed_with_warnings', 'failed')`
  - `checksum_sha256` matches 64-character hex when present
  - `record_count >= 0` when present
  - `metadata` must be a JSON object (`jsonb_typeof(metadata) = 'object'`)
  - `is_published = false OR (status = 'published' AND published_at IS NOT NULL)`

### `public.resistance_observations`
Aggregate country/year/organism/antibiotic resistance observations.
- **Primary key:** `id uuid`
- **Foreign keys:** `dataset_id -> datasets(id)`, `country_id -> countries(id)`, `organism_id -> organisms(id)`, `antibiotic_id -> antibiotics(id)`
- **Natural uniqueness index (`uidx_resistance_observations_natural_key`):**
  `(dataset_id, country_id, organism_id, antibiotic_id, surveillance_year, COALESCE(lower(btrim(specimen_category)), ''), COALESCE(lower(btrim(care_setting)), ''), COALESCE(lower(btrim(age_group)), ''))`
- **Validation checks:**
  - `surveillance_year BETWEEN 1900 AND 2100`
  - `number_tested`, `number_resistant`, `number_intermediate`, `number_susceptible` are `NULL` or `>= 0`
  - `number_resistant <= number_tested` when both non-null
  - `COALESCE(number_resistant, 0) + COALESCE(number_intermediate, 0) + COALESCE(number_susceptible, 0) <= number_tested` when `number_tested` is non-null
  - `reported_resistance_pct` is `NULL` or within `0..100`
  - `data_quality_status IN ('pending', 'verified', 'flagged', 'excluded')`
  - Non-blank `specimen_category`, `care_setting`, `age_group` when present
  - `metadata` must be a JSON object

---

## 4. Public Read View

`public.published_resistance_observations` is created with `WITH (security_invoker = true)` so PostgreSQL always evaluates the caller's Row Level Security policies rather than bypassing them. It joins verified, published observations with their published dataset, data source, country, optional region, organism, and antibiotic metadata.

---

## 5. Indexes Summary

- Foreign key lookup indexes on `regions.parent_region_id`, `countries.region_id`, `datasets.data_source_id`, `resistance_observations.dataset_id`, `resistance_observations.antibiotic_id`.
- Partial status/category indexes on `datasets` (`is_published = true`), `organisms.who_priority_tier`, `antibiotics.aware_category`, `antibiotics.antibiotic_class`, `resistance_observations.specimen_category`.
- Surveillance filter indexes: `(country_id, surveillance_year DESC)`, `(organism_id, antibiotic_id, surveillance_year DESC)`, `(surveillance_year DESC)`.
- Partial index optimized for public published+verified reads: `(surveillance_year DESC, country_id, organism_id, antibiotic_id) WHERE is_published = true AND data_quality_status = 'verified'`.
- GIN index on `resistance_observations.quality_flags`.

---

## 6. Row Level Security (RLS) Matrix

RLS is enabled on all 7 tables. Write privileges (`INSERT`, `UPDATE`, `DELETE`, `TRUNCATE`) are explicitly revoked from `anon` and `authenticated`; only `SELECT` is granted.

| Table / View | `anon` / `authenticated` SELECT | Writes (`anon` / `authenticated`) | `service_role` (server-only) |
| --- | --- | --- | --- |
| `regions` | `is_published = true` | Denied | Full access (bypasses RLS) |
| `countries` | `is_published = true` | Denied | Full access (bypasses RLS) |
| `organisms` | `is_published = true` | Denied | Full access (bypasses RLS) |
| `antibiotics` | `is_published = true` | Denied | Full access (bypasses RLS) |
| `data_sources` | `is_published = true` | Denied | Full access (bypasses RLS) |
| `datasets` | `is_published = true AND status = 'published'` | Denied | Full access (bypasses RLS) |
| `resistance_observations` | `is_published = true AND data_quality_status = 'verified'` AND parent dataset is published | Denied | Full access (bypasses RLS) |
| `published_resistance_observations` | Security-invoker view enforcing all rules above | Denied | Read-only view |

Role-based curator/admin authentication and write policies are deferred to **Phase 4 (Authentication & Role Management)**.
