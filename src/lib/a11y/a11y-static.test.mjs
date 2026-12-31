import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import { describe, it } from "node:test";

const ROOT = process.cwd();

function read(relPath) {
  return fs.readFileSync(path.join(ROOT, relPath), "utf8");
}

function listFilesRecursive(dir, extList) {
  const out = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      out.push(...listFilesRecursive(full, extList));
    } else if (extList.some((ext) => entry.name.endsWith(ext))) {
      out.push(full);
    }
  }
  return out;
}

describe("Offline accessibility & release-readiness regression checks", () => {
  it("sets html lang attribute in root layout", () => {
    const layout = read("src/app/layout.tsx");
    assert.match(layout, /<html[^>]+lang="en"/);
  });

  it("provides skip-to-content link and main#main-content landmark in AppShell", () => {
    const shell = read("src/components/layout/AppShell.tsx");
    const skipMatches = shell.match(/href="#main-content"/g) ?? [];
    const mainMatches = shell.match(/<main[^>]+id="main-content"/g) ?? [];
    assert.ok(skipMatches.length >= 2, "Expected skip link in both standalone and shell layouts");
    assert.ok(mainMatches.length >= 2, "Expected main#main-content in both standalone and shell layouts");
  });

  it("defines visible focus indicators and prefers-reduced-motion in globals.css", () => {
    const css = read("src/app/globals.css");
    assert.match(css, /:focus-visible\s*\{[^}]*outline:\s*2px solid/);
    assert.match(css, /@media\s*\(prefers-reduced-motion:\s*reduce\)/);
  });

  it("includes h2 section headings alongside h3 cards in DatasetsWorkspace and ResearchWorkspace", () => {
    for (const file of [
      "src/components/datasets/DatasetsWorkspace.tsx",
      "src/components/research/ResearchWorkspace.tsx",
    ]) {
      const content = read(file);
      assert.match(content, /<h2[\s>]/, `${file} must render an <h2> section heading`);
      assert.match(content, /<h3[\s>]/, `${file} must render <h3> card headings under <h2>`);
    }
  });

  it("marks active navigation links with aria-current in desktop and mobile nav", () => {
    assert.match(read("src/components/layout/AppSidebar.tsx"), /aria-current=/);
    assert.match(read("src/components/layout/MobileNavigation.tsx"), /aria-current=/);
  });

  it("gives the SVG trend chart an accessible img role and label", () => {
    const chart = read("src/components/dashboard/ResistanceTrendChart.tsx");
    assert.match(chart, /role="img"/);
    assert.match(chart, /aria-label=\{caption\}/);
  });

  it("avoids positive tabIndex and autoFocus anti-patterns across src/", () => {
    const files = listFilesRecursive(path.join(ROOT, "src"), [".ts", ".tsx"]);
    for (const file of files) {
      const content = fs.readFileSync(file, "utf8");
      const rel = path.relative(ROOT, file);
      assert.doesNotMatch(content, /\bautoFocus\b/, `Unexpected autoFocus in ${rel}`);
      assert.doesNotMatch(
        content,
        /tabIndex=\{(?!0\}|-1\})[1-9]/,
        `Unexpected positive tabIndex in ${rel}`
      );
    }
  });
});
