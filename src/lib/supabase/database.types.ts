/**
 * AMR Sentinel — Supabase PostgreSQL Database Type Definitions
 *
 * Matches migrations:
 *   - 20261230000001_initial_amr_schema.sql (live)
 *   - 20261230000002_indexes_and_constraints.sql (live)
 *   - 20261230000003_rls_and_security.sql (live)
 *   - 20261230000004_complete_database_setup.sql (live)
 *   - 20261230000005_surveillance_schema_enhancements.sql (live)
 *   - 20261230000006_auth_and_roles.sql (DRAFTED at commit 2e8fca6 — NOT live yet;
 *     pending Gate G2 human review & manual execution)
 *
 * When a live Supabase project is configured, you can regenerate or verify
 * these types with:
 *   supabase gen types typescript --project-id <ref> > src/lib/supabase/database.types.ts
 */

import type { AppRole, AuditEntityType } from "@/lib/auth/roles";

export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[];

export type RegionScheme = "who" | "un_m49" | "world_bank" | "custom";

export type TaxonomicRank =
  | "species"
  | "genus"
  | "group"
  | "complex"
  | "serovar"
  | "other";

export type GramStatus =
  | "gram_positive"
  | "gram_negative"
  | "acid_fast"
  | "atypical"
  | "fungal"
  | "other";

export type WhoPriorityTier = "critical" | "high" | "medium";

export type AwareCategory =
  | "access"
  | "watch"
  | "reserve"
  | "not_classified";

export type DataSourceType =
  | "international_agency"
  | "national_surveillance"
  | "academic_consortium"
  | "peer_reviewed_study"
  | "institutional_repository"
  | "other";

export type DatasetStatus =
  | "draft"
  | "validating"
  | "validated"
  | "published"
  | "archived"
  | "deprecated";

export type ValidationStatus =
  | "pending"
  | "passed"
  | "passed_with_warnings"
  | "failed";

export type DataQualityStatus =
  | "pending"
  | "verified"
  | "flagged"
  | "excluded";

export type ReportedMeasureType =
  | "resistant"
  | "susceptible"
  | "intermediate"
  | "non_susceptible";

export type ExtractionMethod =
  | "manual_verified"
  | "pdf_table_verified"
  | "api_ingested"
  | "automated_unverified"
  | "legacy_import";

export interface Database {
  public: {
    Tables: {
      regions: {
        Row: {
          id: string;
          code: string;
          name: string;
          scheme: RegionScheme;
          parent_region_id: string | null;
          description: string | null;
          is_published: boolean;
          created_at: string;
          updated_at: string;
        };
        Insert: {
          id?: string;
          code: string;
          name: string;
          scheme?: RegionScheme;
          parent_region_id?: string | null;
          description?: string | null;
          is_published?: boolean;
          created_at?: string;
          updated_at?: string;
        };
        Update: {
          id?: string;
          code?: string;
          name?: string;
          scheme?: RegionScheme;
          parent_region_id?: string | null;
          description?: string | null;
          is_published?: boolean;
          created_at?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "regions_parent_region_id_fkey";
            columns: ["parent_region_id"];
            isOneToOne: false;
            referencedRelation: "regions";
            referencedColumns: ["id"];
          },
        ];
      };
      countries: {
        Row: {
          id: string;
          iso3_code: string;
          iso2_code: string | null;
          numeric_code: string | null;
          name: string;
          official_name: string | null;
          region_id: string | null;
          is_published: boolean;
          created_at: string;
          updated_at: string;
        };
        Insert: {
          id?: string;
          iso3_code: string;
          iso2_code?: string | null;
          numeric_code?: string | null;
          name: string;
          official_name?: string | null;
          region_id?: string | null;
          is_published?: boolean;
          created_at?: string;
          updated_at?: string;
        };
        Update: {
          id?: string;
          iso3_code?: string;
          iso2_code?: string | null;
          numeric_code?: string | null;
          name?: string;
          official_name?: string | null;
          region_id?: string | null;
          is_published?: boolean;
          created_at?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "countries_region_id_fkey";
            columns: ["region_id"];
            isOneToOne: false;
            referencedRelation: "regions";
            referencedColumns: ["id"];
          },
        ];
      };
      organisms: {
        Row: {
          id: string;
          code: string;
          scientific_name: string;
          common_name: string | null;
          taxonomic_rank: TaxonomicRank;
          gram_status: GramStatus | null;
          ncbi_taxon_id: number | null;
          who_priority_tier: WhoPriorityTier | null;
          is_phenotype_subset: boolean;
          parent_organism_id: string | null;
          description: string | null;
          is_published: boolean;
          created_at: string;
          updated_at: string;
        };
        Insert: {
          id?: string;
          code: string;
          scientific_name: string;
          common_name?: string | null;
          taxonomic_rank?: TaxonomicRank;
          gram_status?: GramStatus | null;
          ncbi_taxon_id?: number | null;
          who_priority_tier?: WhoPriorityTier | null;
          is_phenotype_subset?: boolean;
          parent_organism_id?: string | null;
          description?: string | null;
          is_published?: boolean;
          created_at?: string;
          updated_at?: string;
        };
        Update: {
          id?: string;
          code?: string;
          scientific_name?: string;
          common_name?: string | null;
          taxonomic_rank?: TaxonomicRank;
          gram_status?: GramStatus | null;
          ncbi_taxon_id?: number | null;
          who_priority_tier?: WhoPriorityTier | null;
          is_phenotype_subset?: boolean;
          parent_organism_id?: string | null;
          description?: string | null;
          is_published?: boolean;
          created_at?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "organisms_parent_organism_id_fkey";
            columns: ["parent_organism_id"];
            isOneToOne: false;
            referencedRelation: "organisms";
            referencedColumns: ["id"];
          },
        ];
      };
      antibiotics: {
        Row: {
          id: string;
          code: string;
          name: string;
          antibiotic_class: string | null;
          subclass: string | null;
          atc_code: string | null;
          aware_category: AwareCategory | null;
          who_essential: boolean | null;
          description: string | null;
          is_published: boolean;
          created_at: string;
          updated_at: string;
        };
        Insert: {
          id?: string;
          code: string;
          name: string;
          antibiotic_class?: string | null;
          subclass?: string | null;
          atc_code?: string | null;
          aware_category?: AwareCategory | null;
          who_essential?: boolean | null;
          description?: string | null;
          is_published?: boolean;
          created_at?: string;
          updated_at?: string;
        };
        Update: {
          id?: string;
          code?: string;
          name?: string;
          antibiotic_class?: string | null;
          subclass?: string | null;
          atc_code?: string | null;
          aware_category?: AwareCategory | null;
          who_essential?: boolean | null;
          description?: string | null;
          is_published?: boolean;
          created_at?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      data_sources: {
        Row: {
          id: string;
          code: string;
          name: string;
          acronym: string | null;
          source_type: DataSourceType;
          official_url: string | null;
          license_name: string | null;
          license_url: string | null;
          citation_template: string | null;
          description: string | null;
          is_published: boolean;
          created_at: string;
          updated_at: string;
        };
        Insert: {
          id?: string;
          code: string;
          name: string;
          acronym?: string | null;
          source_type: DataSourceType;
          official_url?: string | null;
          license_name?: string | null;
          license_url?: string | null;
          citation_template?: string | null;
          description?: string | null;
          is_published?: boolean;
          created_at?: string;
          updated_at?: string;
        };
        Update: {
          id?: string;
          code?: string;
          name?: string;
          acronym?: string | null;
          source_type?: DataSourceType;
          official_url?: string | null;
          license_name?: string | null;
          license_url?: string | null;
          citation_template?: string | null;
          description?: string | null;
          is_published?: boolean;
          created_at?: string;
          updated_at?: string;
        };
        Relationships: [];
      };
      datasets: {
        Row: {
          id: string;
          data_source_id: string;
          slug: string;
          title: string;
          version: string;
          description: string | null;
          source_url: string | null;
          license_name: string | null;
          citation_text: string | null;
          coverage_start_year: number | null;
          coverage_end_year: number | null;
          status: DatasetStatus;
          validation_status: ValidationStatus;
          validation_notes: string | null;
          checksum_sha256: string | null;
          record_count: number | null;
          ingested_at: string | null;
          published_at: string | null;
          is_published: boolean;
          metadata: Json;
          created_at: string;
          updated_at: string;
        };
        Insert: {
          id?: string;
          data_source_id: string;
          slug: string;
          title: string;
          version: string;
          description?: string | null;
          source_url?: string | null;
          license_name?: string | null;
          citation_text?: string | null;
          coverage_start_year?: number | null;
          coverage_end_year?: number | null;
          status?: DatasetStatus;
          validation_status?: ValidationStatus;
          validation_notes?: string | null;
          checksum_sha256?: string | null;
          record_count?: number | null;
          ingested_at?: string | null;
          published_at?: string | null;
          is_published?: boolean;
          metadata?: Json;
          created_at?: string;
          updated_at?: string;
        };
        Update: {
          id?: string;
          data_source_id?: string;
          slug?: string;
          title?: string;
          version?: string;
          description?: string | null;
          source_url?: string | null;
          license_name?: string | null;
          citation_text?: string | null;
          coverage_start_year?: number | null;
          coverage_end_year?: number | null;
          status?: DatasetStatus;
          validation_status?: ValidationStatus;
          validation_notes?: string | null;
          checksum_sha256?: string | null;
          record_count?: number | null;
          ingested_at?: string | null;
          published_at?: string | null;
          is_published?: boolean;
          metadata?: Json;
          created_at?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "datasets_data_source_id_fkey";
            columns: ["data_source_id"];
            isOneToOne: false;
            referencedRelation: "data_sources";
            referencedColumns: ["id"];
          },
        ];
      };
      resistance_observations: {
        Row: {
          id: string;
          dataset_id: string;
          country_id: string;
          organism_id: string;
          antibiotic_id: string;
          surveillance_year: number | null;
          period_start_year: number | null;
          period_end_year: number | null;
          period_label: string | null;
          reported_measure_type: ReportedMeasureType | null;
          specimen_category: string | null;
          specimen_scope: string | null;
          care_setting: string | null;
          subnational_region: string | null;
          age_group: string | null;
          stratification_label: string | null;
          number_tested: number | null;
          reported_numerator: number | null;
          reported_percentage: number | null;
          /** PostgreSQL generated column; read-only */
          derived_reported_percentage: number | null;
          number_resistant: number | null;
          number_intermediate: number | null;
          number_susceptible: number | null;
          number_non_susceptible: number | null;
          reported_resistance_pct: number | null;
          /** PostgreSQL generated column; read-only */
          resistance_percentage: number | null;
          breakpoint_standard: string | null;
          breakpoint_version: string | null;
          data_quality_status: DataQualityStatus;
          publication_eligible: boolean;
          quality_flags: string[];
          source_report_name: string | null;
          source_table_ref: string | null;
          pdf_page: number | null;
          printed_page: string | null;
          extraction_method: ExtractionMethod | null;
          source_footnote: string | null;
          source_row_ref: string | null;
          provenance_notes: string | null;
          metadata: Json;
          is_published: boolean;
          created_at: string;
          updated_at: string;
        };
        Insert: {
          id?: string;
          dataset_id: string;
          country_id: string;
          organism_id: string;
          antibiotic_id: string;
          surveillance_year?: number | null;
          period_start_year?: number | null;
          period_end_year?: number | null;
          period_label?: string | null;
          reported_measure_type?: ReportedMeasureType | null;
          specimen_category?: string | null;
          specimen_scope?: string | null;
          care_setting?: string | null;
          subnational_region?: string | null;
          age_group?: string | null;
          stratification_label?: string | null;
          number_tested?: number | null;
          reported_numerator?: number | null;
          reported_percentage?: number | null;
          number_resistant?: number | null;
          number_intermediate?: number | null;
          number_susceptible?: number | null;
          number_non_susceptible?: number | null;
          reported_resistance_pct?: number | null;
          breakpoint_standard?: string | null;
          breakpoint_version?: string | null;
          data_quality_status?: DataQualityStatus;
          publication_eligible?: boolean;
          quality_flags?: string[];
          source_report_name?: string | null;
          source_table_ref?: string | null;
          pdf_page?: number | null;
          printed_page?: string | null;
          extraction_method?: ExtractionMethod | null;
          source_footnote?: string | null;
          source_row_ref?: string | null;
          provenance_notes?: string | null;
          metadata?: Json;
          is_published?: boolean;
          created_at?: string;
          updated_at?: string;
        };
        Update: {
          id?: string;
          dataset_id?: string;
          country_id?: string;
          organism_id?: string;
          antibiotic_id?: string;
          surveillance_year?: number | null;
          period_start_year?: number | null;
          period_end_year?: number | null;
          period_label?: string | null;
          reported_measure_type?: ReportedMeasureType | null;
          specimen_category?: string | null;
          specimen_scope?: string | null;
          care_setting?: string | null;
          subnational_region?: string | null;
          age_group?: string | null;
          stratification_label?: string | null;
          number_tested?: number | null;
          reported_numerator?: number | null;
          reported_percentage?: number | null;
          number_resistant?: number | null;
          number_intermediate?: number | null;
          number_susceptible?: number | null;
          number_non_susceptible?: number | null;
          reported_resistance_pct?: number | null;
          breakpoint_standard?: string | null;
          breakpoint_version?: string | null;
          data_quality_status?: DataQualityStatus;
          publication_eligible?: boolean;
          quality_flags?: string[];
          source_report_name?: string | null;
          source_table_ref?: string | null;
          pdf_page?: number | null;
          printed_page?: string | null;
          extraction_method?: ExtractionMethod | null;
          source_footnote?: string | null;
          source_row_ref?: string | null;
          provenance_notes?: string | null;
          metadata?: Json;
          is_published?: boolean;
          created_at?: string;
          updated_at?: string;
        };
        Relationships: [
          {
            foreignKeyName: "resistance_observations_dataset_id_fkey";
            columns: ["dataset_id"];
            isOneToOne: false;
            referencedRelation: "datasets";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "resistance_observations_country_id_fkey";
            columns: ["country_id"];
            isOneToOne: false;
            referencedRelation: "countries";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "resistance_observations_organism_id_fkey";
            columns: ["organism_id"];
            isOneToOne: false;
            referencedRelation: "organisms";
            referencedColumns: ["id"];
          },
          {
            foreignKeyName: "resistance_observations_antibiotic_id_fkey";
            columns: ["antibiotic_id"];
            isOneToOne: false;
            referencedRelation: "antibiotics";
            referencedColumns: ["id"];
          },
        ];
      };
      /**
       * Migration 0006 draft tables (NOT executed on live Supabase yet —
       * pending Gate G2 human review & manual execution).
       */
      user_profiles: {
        Row: {
          user_id: string;
          display_name: string;
          institution: string | null;
          created_at: string;
          updated_at: string;
        };
        Insert: {
          user_id: string;
          display_name: string;
          institution?: string | null;
          created_at?: string;
          updated_at?: string;
        };
        Update: {
          display_name?: string;
          institution?: string | null;
          updated_at?: string;
        };
        Relationships: [];
      };
      user_roles: {
        Row: {
          user_id: string;
          role: AppRole;
          granted_by: string | null;
          granted_at: string;
        };
        Insert: {
          user_id: string;
          role: AppRole;
          granted_by?: string | null;
          granted_at?: string;
        };
        Update: {
          user_id?: string;
          role?: AppRole;
          granted_by?: string | null;
          granted_at?: string;
        };
        Relationships: [];
      };
      audit_events: {
        Row: {
          id: string;
          actor_id: string | null;
          entity_type: AuditEntityType;
          entity_id: string;
          action: string;
          previous_state: Json | null;
          next_state: Json;
          rationale: string;
          created_at: string;
        };
        Insert: {
          id?: string;
          actor_id?: string | null;
          entity_type: AuditEntityType;
          entity_id: string;
          action: string;
          previous_state?: Json | null;
          next_state: Json;
          rationale: string;
          created_at?: string;
        };
        Update: never;
        Relationships: [];
      };
    };
    Views: {
      published_resistance_observations: {
        Row: {
          id: string;
          surveillance_year: number | null;
          specimen_category: string | null;
          care_setting: string | null;
          age_group: string | null;
          number_tested: number | null;
          number_resistant: number | null;
          number_intermediate: number | null;
          number_susceptible: number | null;
          reported_resistance_pct: number | null;
          resistance_percentage: number | null;
          breakpoint_standard: string | null;
          breakpoint_version: string | null;
          data_quality_status: DataQualityStatus;
          quality_flags: string[];
          source_row_ref: string | null;
          provenance_notes: string | null;
          country_id: string;
          country_iso3: string;
          country_name: string;
          region_id: string | null;
          region_code: string | null;
          region_name: string | null;
          organism_id: string;
          organism_code: string;
          organism_name: string;
          antibiotic_id: string;
          antibiotic_code: string;
          antibiotic_name: string;
          antibiotic_class: string | null;
          aware_category: AwareCategory | null;
          dataset_id: string;
          dataset_slug: string;
          dataset_title: string;
          dataset_version: string;
          data_source_id: string;
          data_source_code: string;
          data_source_name: string;
          data_source_acronym: string | null;
        };
        Relationships: [];
      };
      published_surveillance_observations: {
        Row: {
          id: string;
          surveillance_year: number | null;
          period_start_year: number | null;
          period_end_year: number | null;
          period_label: string | null;
          reported_measure_type: ReportedMeasureType | null;
          number_tested: number | null;
          reported_numerator: number | null;
          reported_percentage: number | null;
          derived_reported_percentage: number | null;
          number_resistant: number | null;
          number_intermediate: number | null;
          number_susceptible: number | null;
          number_non_susceptible: number | null;
          reported_resistance_pct: number | null;
          resistance_percentage: number | null;
          specimen_category: string | null;
          specimen_scope: string | null;
          care_setting: string | null;
          subnational_region: string | null;
          age_group: string | null;
          stratification_label: string | null;
          breakpoint_standard: string | null;
          breakpoint_version: string | null;
          data_quality_status: DataQualityStatus;
          publication_eligible: boolean;
          quality_flags: string[];
          source_report_name: string | null;
          source_table_ref: string | null;
          pdf_page: number | null;
          printed_page: string | null;
          extraction_method: ExtractionMethod | null;
          source_footnote: string | null;
          source_row_ref: string | null;
          provenance_notes: string | null;
          country_id: string;
          country_iso3: string;
          country_name: string;
          region_id: string | null;
          region_code: string | null;
          region_name: string | null;
          organism_id: string;
          organism_code: string;
          organism_name: string;
          is_phenotype_subset: boolean;
          parent_organism_id: string | null;
          antibiotic_id: string;
          antibiotic_code: string;
          antibiotic_name: string;
          antibiotic_class: string | null;
          aware_category: AwareCategory | null;
          dataset_id: string;
          dataset_slug: string;
          dataset_title: string;
          dataset_version: string;
          data_source_id: string;
          data_source_code: string;
          data_source_name: string;
          data_source_acronym: string | null;
        };
        Relationships: [];
      };
    };
    /**
     * Migration 0006 draft RPC/helper signatures (NOT live until Gate G2 closes).
     */
    Functions: {
      has_role: {
        Args: { p_role: AppRole };
        Returns: boolean;
      };
      has_any_role: {
        Args: { p_roles: AppRole[] };
        Returns: boolean;
      };
      curator_review_observation: {
        Args: {
          p_observation_id: string;
          p_data_quality_status: DataQualityStatus;
          p_publication_eligible: boolean;
          p_rationale: string;
        };
        Returns: Json;
      };
      admin_set_observation_publication: {
        Args: {
          p_observation_id: string;
          p_is_published: boolean;
          p_rationale: string;
        };
        Returns: Json;
      };
      admin_set_user_role: {
        Args: {
          p_user_id: string;
          p_role: AppRole;
          p_granted: boolean;
          p_rationale: string;
        };
        Returns: Json;
      };
    };
    Enums: Record<string, never>;
    CompositeTypes: Record<string, never>;
  };
}

export type RegionRow = Database["public"]["Tables"]["regions"]["Row"];
export type CountryRow = Database["public"]["Tables"]["countries"]["Row"];
export type OrganismRow = Database["public"]["Tables"]["organisms"]["Row"];
export type AntibioticRow = Database["public"]["Tables"]["antibiotics"]["Row"];
export type DataSourceRow = Database["public"]["Tables"]["data_sources"]["Row"];
export type DatasetRow = Database["public"]["Tables"]["datasets"]["Row"];
export type ResistanceObservationRow =
  Database["public"]["Tables"]["resistance_observations"]["Row"];
export type PublishedResistanceObservationRow =
  Database["public"]["Views"]["published_resistance_observations"]["Row"];
export type PublishedSurveillanceObservationRow =
  Database["public"]["Views"]["published_surveillance_observations"]["Row"];
export type UserProfileRow = Database["public"]["Tables"]["user_profiles"]["Row"];
export type UserRoleRow = Database["public"]["Tables"]["user_roles"]["Row"];
export type AuditEventRow = Database["public"]["Tables"]["audit_events"]["Row"];
