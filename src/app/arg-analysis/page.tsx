import type { Metadata } from "next";
import { AlertTriangle, Dna, Microscope } from "lucide-react";
import { EvidenceTypeBadge } from "@/components/research/EvidenceTypeBadge";
import { NotEvaluatedPanel } from "@/components/research/NotEvaluatedPanel";
import { MetricCard } from "@/components/ui/MetricCard";
import { PageHeader } from "@/components/ui/PageHeader";
import { SectionCard } from "@/components/ui/SectionCard";
import { PRJEB107017_ASSEMBLIES } from "@/lib/research/scientific-readiness";
import { requireSession } from "@/lib/supabase/auth-server";

export const dynamic = "force-dynamic";

export const metadata: Metadata = {
  title: "ARG Analysis",
  description:
    "Verified assembly metadata inventory (PRJEB107017) and honest status for antimicrobial resistance gene profiling.",
};

export default async function ArgAnalysisPage() {
  await requireSession("/arg-analysis");

  const distinctTaxa = new Set(
    PRJEB107017_ASSEMBLIES.map((item) => item.taxonomy)
  ).size;
  const distinctBioSamples = new Set(
    PRJEB107017_ASSEMBLIES.map((item) => item.bioSample)
  ).size;

  return (
    <div className="space-y-6">
      <PageHeader
        eyebrow="Research Workspace · 03"
        badge="Assembly Metadata · ARG Pending"
        title="ARG Analysis"
        description="Inventory of verified genome assembly accessions available locally (PRJEB107017). Gene-level ARG detection, resistance class abundance, and plasmid co-occurrence have not yet been executed."
        actions={<EvidenceTypeBadge type="assembly_metadata" />}
      />

      <div
        className="flex items-start gap-2.5 rounded-xl border border-amber-300 bg-amber-50/80 px-4 py-3 text-xs leading-relaxed text-amber-950"
        role="note"
      >
        <AlertTriangle
          className="mt-0.5 h-4 w-4 shrink-0 text-amber-700"
          aria-hidden="true"
        />
        <p>
          <strong>Data boundary notice:</strong> The 26 records below come
          verbatim from <code>data/raw/PRJEB107017_AssemblyDetails.txt</code>.
          No FASTA contigs, sequence reads, CARD / ResFinder / AMRFinderPlus ARG
          annotations, or environmental matrix metadata (e.g., wastewater, river,
          soil, coordinates) are ingested into Supabase yet. These assemblies
          are <strong>not linked</strong> to the 805 published clinical AMR
          observations.
        </p>
      </div>

      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <MetricCard
          label="Assembly Accessions"
          value={PRJEB107017_ASSEMBLIES.length.toLocaleString("en-US")}
          note="Contig-level WGS records (PRJEB107017)"
          icon={<Dna className="h-4 w-4" />}
        />
        <MetricCard
          label="Distinct BioSamples"
          value={distinctBioSamples.toLocaleString("en-US")}
          note="Unique ENA BioSample identifiers"
          icon={<Microscope className="h-4 w-4" />}
        />
        <MetricCard
          label="Distinct Taxa Listed"
          value={distinctTaxa.toLocaleString("en-US")}
          note="Serratia rhizosphaerae appears twice"
          icon={<Microscope className="h-4 w-4" />}
        />
        <MetricCard
          label="Verified ARG Genes"
          value="—"
          note="Not yet evaluated (no annotation run)"
          icon={<Dna className="h-4 w-4" />}
        />
      </div>

      <NotEvaluatedPanel
        title="ARG Gene Profiling & Resistance Class Matrix — Not Yet Evaluated"
        summary="No antimicrobial resistance gene presence/absence matrix, gene copy-number abundance, or genotype–phenotype concordance run has been executed in this repository."
        prerequisites={[
          "Retrieve FASTA contig assemblies or raw sequencing reads for the 26 PRJEB107017 BioSamples.",
          "Archive pinned bioinformatics tool & database versions (e.g., AMRFinderPlus, CARD, or ResFinder) with minimum identity/coverage thresholds.",
          "Link each BioSample to verified environmental matrix metadata (sample type, collection date, site coordinates, DNA extraction QC).",
          "Store parsed output tables separately from phenotypic AST clinical surveillance rows to prevent domain conflation.",
        ]}
        plannedOutputs={[
          "Verified ARG presence/absence heatmap grouped by drug class and taxonomic assignment",
          "Mobile genetic element / plasmid co-occurrence summaries with coverage thresholds",
          "Versioned, reproducible bioinformatics manifest (tool version, DB checksum, FASTA hashes)",
        ]}
      />

      <SectionCard
        title="Raw Assembly Metadata Inventory (PRJEB107017)"
        description="Read-only metadata extracted verbatim from data/raw/PRJEB107017_AssemblyDetails.txt. Not yet ingested into Supabase."
        action={<EvidenceTypeBadge type="assembly_metadata" />}
      >
        <div className="overflow-x-auto">
          <table className="w-full min-w-[680px] text-left text-xs">
            <thead>
              <tr className="border-b border-border text-[11px] font-semibold uppercase tracking-[0.06em] text-foreground/60">
                <th className="pb-2.5 pr-4">Assembly</th>
                <th className="pb-2.5 pr-4">Level</th>
                <th className="pb-2.5 pr-4">WGS Accession</th>
                <th className="pb-2.5 pr-4">BioSample</th>
                <th className="pb-2.5 pr-4">Listed Taxonomy</th>
                <th className="pb-2.5">ARG Matrix</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-border/70">
              {PRJEB107017_ASSEMBLIES.map((row) => (
                <tr key={row.assembly}>
                  <td className="py-2.5 pr-4 font-mono text-forest">
                    {row.assembly}
                  </td>
                  <td className="py-2.5 pr-4 text-foreground/80">
                    {row.level}
                  </td>
                  <td className="py-2.5 pr-4 font-mono text-foreground/80">
                    {row.wgs}
                  </td>
                  <td className="py-2.5 pr-4 font-mono text-foreground/80">
                    {row.bioSample}
                  </td>
                  <td className="py-2.5 pr-4 italic text-forest">
                    {row.taxonomy}
                  </td>
                  <td className="py-2.5 text-foreground/60">
                    Not yet evaluated
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </SectionCard>
    </div>
  );
}
