/**
 * Verbatim transcription of 4 selected aggregate tables from:
 *   data/raw/1725536060_annual_report_2023.pdf
 *   SHA-256: 09c5afde7a7d1401d275993f60e97ae4b5f12630ba29497331429fa09430dbdc
 *
 * NONE of these values come from data/raw/amr_india_master_2017_2024.csv.
 * Every cell records its exact original S / I polarity, numerator, denominator,
 * reported percentage (null when suppressed as "-" in PDF), footnote, and page.
 */

export const PILOT_PDF_META = {
  source_report_name: "1725536060_annual_report_2023.pdf",
  source_pdf_sha256:
    "09c5afde7a7d1401d275993f60e97ae4b5f12630ba29497331429fa09430dbdc",
  dataset_slug: "icmr-amrsn-annual-report-2023",
  country_iso3: "IND",
  country_name: "India",
  extraction_method: "pdf_table_verified",
};

// Table 4.1 — PDF page 114, printed page 113
// "Location-wise susceptible percentage of A. baumannii isolated from all samples except faeces across OPD, Ward and ICU"
const T41_CARE_SETTINGS = ["all", "opd", "ward", "icu"];
const T41_ROWS = [
  ["Piperacillin-tazobactam", "piperacillin-tazobactam", "susceptible", "", [[936, 7260, 12.9], [193, 621, 31.1], [474, 3654, 13], [269, 2985, 9]]],
  ["Cefepime", "cefepime", "susceptible", "", [[808, 7240, 11.2], [175, 618, 28.3], [435, 3644, 11.9], [198, 2978, 6.6]]],
  ["Ceftazidime", "ceftazidime", "susceptible", "", [[635, 7260, 8.7], [143, 621, 23], [344, 3654, 9.4], [148, 2985, 5]]],
  ["Imipenem", "imipenem", "susceptible", "", [[745, 7260, 10.3], [167, 621, 26.9], [418, 3654, 11.4], [160, 2985, 5.4]]],
  ["Meropenem", "meropenem", "susceptible", "", [[877, 7260, 12.1], [176, 621, 28.3], [491, 3654, 13.4], [210, 2985, 7]]],
  ["Colistin*", "colistin", "intermediate", "*Colistin represents percentage Intermediate susceptibility of Acinetobacter spp.", [[4914, 4970, 98.9], [384, 385, 99.7], [2385, 2416, 98.7], [2145, 2169, 98.9]]],
  ["Amikacin", "amikacin", "susceptible", "", [[1194, 7260, 16.4], [208, 621, 33.5], [629, 3654, 17.2], [357, 2985, 12]]],
  ["Minocycline", "minocycline", "susceptible", "", [[4018, 5579, 72], [404, 563, 71.8], [1770, 2581, 68.6], [1844, 2435, 75.7]]],
  ["Levofloxacin", "levofloxacin", "susceptible", "", [[749, 6221, 12], [138, 548, 25.2], [407, 3119, 13], [204, 2554, 8]]],
];

// Table 3.7 — PDF page 82, printed page 81
// "Yearly susceptibility trend of Klebsiella pneumoniae isolated from all samples (except faeces and urine)"
const T37_YEARS = [2017, 2018, 2019, 2020, 2021, 2022, 2023];
// Each cell: [numerator, denominator, reportedPctOrNull, cellFlagOrEmpty]
const T37_ROWS = [
  ["Piperacillin-tazobactam", "piperacillin-tazobactam", [[2207, 5179, 42.6, ""], [3256, 8223, 39.6, ""], [4872, 12502, 39, ""], [3165, 8669, 36.5, ""], [4393, 13185, 33.3, ""], [3300, 14953, 22.0, ""], [1939, 7312, 26.52, ""]]],
  ["Cefazolin", "cefazolin", [[0, 3, null, "UNEXPLAINED_ASTERISK"], [0, 0, null, "UNEXPLAINED_ASTERISK"], [0, 1, null, "UNEXPLAINED_ASTERISK"], [0, 3, null, "UNEXPLAINED_ASTERISK"], [1, 3, null, "UNEXPLAINED_ASTERISK"], [5, 16, 31.3, ""], [2, 12, null, ""]]],
  ["Cefotaxime", "cefotaxime", [[1109, 5092, 21.8, ""], [1577, 7158, 22, ""], [2400, 11292, 21.3, ""], [1472, 7658, 19.2, ""], [2217, 10879, 20.4, ""], [2754, 12919, 21.3, ""], [1119, 6479, 17.27, ""]]],
  ["Ceftazidime", "ceftazidime", [[1320, 4790, 27.6, ""], [1488, 5503, 27, ""], [1985, 7908, 25.1, ""], [1147, 5334, 21.5, ""], [1452, 7507, 19.3, ""], [1852, 9500, 19.4, ""], [915, 5063, 18.07, ""]]],
  ["Ertapenem", "ertapenem", [[2022, 4456, 45.4, ""], [3189, 6667, 47.8, ""], [4362, 9650, 45.2, ""], [2560, 6255, 40.9, ""], [3526, 8298, 42.5, ""], [3978, 9845, 40.4, ""], [1803, 5275, 34.18, ""]]],
  ["Imipenem", "imipenem", [[3136, 5360, 58.5, ""], [4257, 8223, 51.8, ""], [5039, 11031, 45.7, ""], [3771, 8392, 44.9, ""], [5474, 12660, 43.2, ""], [6115, 14474, 42.2, ""], [2568, 7211, 35.6, ""]]],
  ["Meropenem", "meropenem", [[2478, 5147, 48.1, ""], [3832, 7591, 50.5, ""], [6081, 12164, 50, ""], [3660, 7771, 47.1, ""], [5707, 12678, 45, ""], [6404, 14619, 43.8, ""], [2764, 7335, 37.6, ""]]],
  ["Amikacin", "amikacin", [[2583, 5286, 48.9, ""], [4204, 8276, 50.8, ""], [6507, 13018, 50, ""], [4171, 8828, 47.2, ""], [6174, 13451, 45.9, ""], [6838, 14888, 45.9, ""], [2539, 7357, 34.51, ""]]],
  ["Ciprofloxacin", "ciprofloxacin", [[1667, 5213, 32, ""], [2766, 7688, 36, ""], [4144, 11560, 35.8, ""], [2420, 7218, 33.5, ""], [3621, 11712, 30.9, ""], [3016, 14827, 20.3, ""], [1258, 7341, 17.1, ""]]],
  ["Levofloxacin", "levofloxacin", [[254, 898, 28.3, ""], [967, 3333, 29, ""], [2596, 7432, 34.9, ""], [1391, 4913, 28.3, ""], [1830, 6101, 30, ""], [1712, 6782, 25.2, ""], [647, 3709, 17.44, ""]]],
];

// Table 5.1 — PDF page 132, printed page 131
// "Susceptibility pattern of Salmonella species from blood"
const T51_ORGANISMS = [
  ["salmonella-typhi", "Salmonella enterica serovar Typhi"],
  ["salmonella-paratyphi-a", "Salmonella enterica serovar Paratyphi A"],
];
const T51_ROWS = [
  ["Ampicillin", "ampicillin", "", [[619, 635, 97.5], [93, 93, 100]]],
  ["Azithromycin", "azithromycin", "*Azithromycin sensitivity cutoff values are not given in CLSI for Salmonella Paratyphi A", [[640, 657, 97.4], [0, 0, null]]],
  ["Cefixime", "cefixime", "", [[549, 570, 96.3], [70, 73, 95.9]]],
  ["Cefotaxime", "cefotaxime", "", [[323, 338, 95.6], [7, 7, null]]],
  ["Ceftriaxone", "ceftriaxone", "", [[640, 661, 96.8], [96, 96, 100]]],
  ["Chloramphenicol", "chloramphenicol", "", [[597, 608, 98.2], [86, 87, 98.9]]],
  ["Ciprofloxacin", "ciprofloxacin", "", [[14, 674, 2.1], [7, 101, 6.9]]],
  ["Levofloxacin", "levofloxacin", "", [[10, 55, 18.2], [4, 19, null]]],
  ["Ofloxacin", "ofloxacin", "", [[7, 49, 14.3], [2, 19, null]]],
  ["Pefloxacin", "pefloxacin", "", [[24, 379, 6.3], [5, 28, null]]],
  ["Trimethoprim-sulfamethoxazole", "trimethoprim-sulfamethoxazole", "", [[634, 655, 96.8], [95, 95, 100]]],
];

// Table 5.2 — PDF page 133, printed page 132
// "Susceptibility pattern of S. Typhi from blood across different regions of India"
const T52_REGIONS = ["national", "north", "south", "west", "central", "east"];
const T52_ROWS = [
  ["Ceftriaxone", "ceftriaxone", [[640, 661, 96.8], [234, 236, 99.2], [371, 378, 98.1], [27, 28, 96.4], [6, 17, null], [2, 2, null]]],
  ["Azithromycin", "azithromycin", [[640, 657, 97.4], [233, 236, 98.7], [364, 375, 97.1], [27, 28, 96.4], [14, 16, null], [2, 2, null]]],
  ["Cefixime", "cefixime", [[549, 570, 96.3], [222, 233, 95.3], [318, 324, 98.1], [1, 2, null], [8, 9, null], [0, 2, null]]],
  ["Ampicillin", "ampicillin", [[619, 635, 97.5], [225, 235, 95.7], [373, 375, 99.5], [7, 7, null], [13, 16, null], [1, 2, null]]],
  ["Chloramphenicol", "chloramphenicol", [[597, 608, 98.2], [215, 224, 95.9], [365, 366, 99.7], [9, 9, null], [6, 7, null], [2, 2, null]]],
  ["Trimethoprim-sulfamethoxazole", "trimethoprim-sulfamethoxazole", [[634, 655, 96.8], [223, 234, 95.3], [374, 375, 99.7], [22, 28, 78.6], [13, 16, null], [2, 2, null]]],
  ["Pefloxacin", "pefloxacin", [[24, 379, 6.3], [10, 50, 20], [12, 323, 3.7], [2, 4, null], [0, 0, null], [0, 2, null]]],
  ["Levofloxacin", "levofloxacin", [[10, 55, 18.2], [10, 47, 21.3], [0, 1, null], [0, 0, null], [0, 7, null], [0, 0, null]]],
  ["Ciprofloxacin", "ciprofloxacin", [[14, 674, 2.1], [8, 245, 3.3], [6, 383, 1.6], [0, 28, 0], [0, 16, null], [0, 2, null]]],
];

export function buildPilotRawRecords() {
  const records = [];
  let seq = 1;

  // Table 4.1 (36 rows)
  for (const [abxName, abxCode, measureType, footnote, cells] of T41_ROWS) {
    cells.forEach(([num, den, pct], idx) => {
      const careSetting = T41_CARE_SETTINGS[idx];
      records.push({
        pilot_record_id: `P2023-${String(seq++).padStart(3, "0")}`,
        source_table_ref: "Table 4.1",
        pdf_page: 114,
        printed_page: "113",
        organism_code: "acinetobacter-baumannii",
        organism_name: "Acinetobacter baumannii",
        antibiotic_code: abxCode,
        antibiotic_name: abxName.replace(/\*$/, ""),
        surveillance_year: 2023,
        period_start_year: 2023,
        period_end_year: 2023,
        period_label: "2023",
        reported_measure_type: measureType,
        specimen_category: "",
        specimen_scope: "all_except_faeces",
        care_setting: careSetting,
        subnational_region: "national",
        age_group: "",
        stratification_label: "",
        number_tested: den,
        reported_numerator: num,
        reported_percentage: pct,
        source_footnote: footnote,
        cell_flag: abxName.endsWith("*") ? "TAXONOMY_FOOTNOTE_GENUS_VS_SPECIES" : "",
        provenance_notes:
          "Verbatim from Table 4.1 (p. 113 printed / p. 114 PDF): all samples except faeces.",
      });
    });
  }

  // Table 3.7 (70 rows)
  for (const [abxName, abxCode, cells] of T37_ROWS) {
    cells.forEach(([num, den, pct, cellFlag], idx) => {
      const yr = T37_YEARS[idx];
      records.push({
        pilot_record_id: `P2023-${String(seq++).padStart(3, "0")}`,
        source_table_ref: "Table 3.7",
        pdf_page: 82,
        printed_page: "81",
        organism_code: "klebsiella-pneumoniae",
        organism_name: "Klebsiella pneumoniae",
        antibiotic_code: abxCode,
        antibiotic_name: abxName,
        surveillance_year: yr,
        period_start_year: yr,
        period_end_year: yr,
        period_label: String(yr),
        reported_measure_type: "susceptible",
        specimen_category: "",
        specimen_scope: "all_except_faeces_urine",
        care_setting: "all",
        subnational_region: "national",
        age_group: "",
        stratification_label: "",
        number_tested: den,
        reported_numerator: num,
        reported_percentage: pct,
        source_footnote:
          cellFlag === "UNEXPLAINED_ASTERISK"
            ? "Cell marked with '*' in Table 3.7; footnote text absent on PDF p. 82."
            : "",
        cell_flag: cellFlag,
        provenance_notes:
          `Verbatim from Table 3.7 (p. 81 printed / p. 82 PDF): retrospective column Year-${yr}; all samples except faeces and urine.`,
      });
    });
  }

  // Table 5.1 (22 rows)
  for (const [abxName, abxCode, footnote, cells] of T51_ROWS) {
    cells.forEach(([num, den, pct], idx) => {
      const [orgCode, orgName] = T51_ORGANISMS[idx];
      records.push({
        pilot_record_id: `P2023-${String(seq++).padStart(3, "0")}`,
        source_table_ref: "Table 5.1",
        pdf_page: 132,
        printed_page: "131",
        organism_code: orgCode,
        organism_name: orgName,
        antibiotic_code: abxCode,
        antibiotic_name: abxName,
        surveillance_year: 2023,
        period_start_year: 2023,
        period_end_year: 2023,
        period_label: "2023",
        reported_measure_type: "susceptible",
        specimen_category: "blood",
        specimen_scope: "blood",
        care_setting: "all",
        subnational_region: "national",
        age_group: "",
        stratification_label: "",
        number_tested: den,
        reported_numerator: num,
        reported_percentage: pct,
        source_footnote: idx === 1 && footnote ? footnote : "",
        cell_flag: "",
        provenance_notes:
          "Verbatim from Table 5.1 (p. 131 printed / p. 132 PDF): blood isolates.",
      });
    });
  }

  // Table 5.2 (54 rows)
  for (const [abxName, abxCode, cells] of T52_ROWS) {
    cells.forEach(([num, den, pct], idx) => {
      const region = T52_REGIONS[idx];
      records.push({
        pilot_record_id: `P2023-${String(seq++).padStart(3, "0")}`,
        source_table_ref: "Table 5.2",
        pdf_page: 133,
        printed_page: "132",
        organism_code: "salmonella-typhi",
        organism_name: "Salmonella enterica serovar Typhi",
        antibiotic_code: abxCode,
        antibiotic_name: abxName,
        surveillance_year: 2023,
        period_start_year: 2023,
        period_end_year: 2023,
        period_label: "2023",
        reported_measure_type: "susceptible",
        specimen_category: "blood",
        specimen_scope: "blood",
        care_setting: "all",
        subnational_region: region,
        age_group: "",
        stratification_label: "",
        number_tested: den,
        reported_numerator: num,
        reported_percentage: pct,
        source_footnote: "",
        cell_flag: "",
        provenance_notes:
          `Verbatim from Table 5.2 (p. 132 printed / p. 133 PDF): blood isolates, region=${region}.`,
      });
    });
  }

  return records;
}
