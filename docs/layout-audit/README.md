# Layout Render Audit — Process & Agent Guide

This folder contains the persistent visual audit of every generated TRMNL layout rendering for **Daily Museum Artwork**.

| File | Purpose |
|---|---|
| `layout-render-assessments.json` | **Source of truth.** Per-rendering status, issue references, and reusable findings/fixes. |
| `layout-audit-report.html` | Generated rich static report. Do not edit by hand; regenerate from JSON. |
| `README.md` | This workflow guide for humans and AI agents. |

Generator script: [`scripts/generate-layout-audit-report.py`](../../scripts/generate-layout-audit-report.py)

The report currently covers **5 test scenarios × 4 devices × 2 orientations × 4 views = 160 renderings**, sourced from `tests/images/` (see `tests/LAYOUT_TESTS.md` for the visual gallery).

---

## 1. Status rubric

Every rendering in `renderings[]` has one of three statuses:

| JSON status | Icon | Meaning |
|---|---|---|
| `pass` | ✅ | Looks correct. No overflow, cut/overlapping text, missing fallback, or noticeable layout issue. |
| `warning` | ⚠️ | Functional layout, but a visible issue exists (truncation/ellipsis, under-scaling, awkward whitespace, small artwork, etc.). A concrete fix is recorded in `findings[]`. |
| `broken` | ❌ | Unusable/broken rendering (blank panel, clipped content, missing data/placeholder, escaped/overlapping text). Needs a remediation plan in `findings[]`. |

**Status is derived from `issue_ids` + finding severity**:

- no `issue_ids` → `pass`
- any referenced finding with `severity: "warning"` → `warning`
- any referenced finding with `severity: "broken"` → `broken`

The generator fails if `status` does not match this rule.

### What counts as an issue?

- ❌ **Broken**: overflow outside the view slot, clipped glyphs without ellipsis, overlapping text, blank content area, missing required data, missing fallback.
- ⚠️ **Warning**: visible ellipsis on important data where more space exists, under-scaled typography on large displays (especially Frame), awkward large whitespace, image/artwork too small or floating in excess space, incomplete content tier.
- ✅ **Pass**: expected containment/clamping is intact; visual hierarchy is balanced; artwork/fallback and metadata fit the view.

### Framework constraints for fixes

Fixes recorded in `findings[].fix` must be achievable with **TRMNL Framework 3.4 + Liquid**:

- No custom CSS, `<style>` blocks, or inline `style="..."` attributes.
- Use framework classes (`grid--cols-*`, `col--span-*`, `flex`, `gap--*`, `p--*`, `border--h-10`–`75`, `image--contain`, `image--cover`, `image--adaptive`, `title--*`, `label--*`, `description--*`, `text--*`, responsive prefixes `sm:`/`md:`/`lg:`/`portrait:`/`1bit:`/`2bit:`/`4bit:`).
- Use `data-clamp`, `data-clamp-lg`, `data-clamp-portrait` for responsive line limits; `data-fit-value` for numeric fit.
- **Important device rule**: `sm:` targets Kindle; `md:` targets OG and **Frame** (`screen--frame` + `screen--md`); `lg:` targets TRMNL X (`screen--lg`). There is **no `frame:` or `xl:` prefix** — Frame-specific scaling must branch on `trmnl.device.model == 'frame'` / `trmnl.device.width` in Liquid.
- Preserve intentional fallbacks and optional features (for example `show_title_bar=false` hides the title bar by design).

---

## 2. AI agent workflow (run after layout/template/test changes)

### Step 1 — Regenerate screenshots and gallery

```bash
./bin/trmnlp lint
./bin/trmnlp test --report report tests/plugin_spec.rb
npm run layout:report
```

This regenerates `tests/images/` and `tests/LAYOUT_TESTS.md`. If new test scenarios were added, new PNGs will appear in `tests/images/`.

### Step 2 — Review every variation and rendering

For each entry in `tests/images/` (or each scenario in `tests/LAYOUT_TESTS.md`):

1. Inspect the screenshot across all 4 views (`full`, `half_horizontal`, `half_vertical`, `quadrant`), both orientations (`landscape`, `portrait`) and devices (`og_png`, `og_bwry`, `v2`, `frame`).
2. Use a vision-capable model or contact sheets to visually check:
   - text truncation / ellipsis vs. available space
   - overflow or clipped glyphs
   - overlapping text
   - artwork aspect ratio fit, size and empty space
   - empty / API-unavailable fallback clarity
   - Frame-specific under-scaling / excess whitespace
   - portrait layouts: image band, placard card, title bar truncation
   - dark mode/1-bit legibility (tests already assert dark mode for publishable recipe)
3. Decide `pass` / `warning` / `broken` for **each rendering**.

> Tip: compare against the previous assessment in `layout-render-assessments.json` to see which findings were resolved or introduced. For a fix PR, preserve the previous `tests/images/` renders and visually compare **every** new rendering against the old one before marking any finding resolved — confirm the target issue improved and no previously passing rendering regressed.

### Step 3 — Update `layout-render-assessments.json`

1. Update top-level metadata:
   - `updated_at`: `YYYY-MM-DD`
   - `audited_commit`: `git rev-parse --short HEAD`
2. Keep `variations`, `devices`, `views` in sync with the test suite. If a new scenario exists in `tests/plugin_spec.rb`, add it to `variations` and add all its rendering entries.
3. Add or update reusable issues in `findings`:
   ```json
   "my_finding_id": {
     "severity": "warning",
     "title": "Short visible issue",
     "description": "What is visibly wrong and where.",
     "fix": "Concrete Framework 3.4/Liquid change and how to verify."
   }
   ```
4. For each affected `renderings[]` entry, update:
   - `status`: `"pass"` | `"warning"` | `"broken"`
   - `issue_ids`: list of finding IDs from `findings` (empty for pass)
   - `assessment`: one-line human-readable observation specific to this rendering/variation
   - Keep `id`, `variation`, `device`, `orientation`, `view`, `image` correct; `image` is repo-relative (`tests/images/<scenario>-<device>-<orientation>-<view>.png`).
5. Remove obsolete findings if no rendering references them (optional but keeps catalog clean).

### Step 4 — Generate and inspect the static report

```bash
python3 scripts/generate-layout-audit-report.py
```

The generator validates:

- required top-level keys and finding fields
- all rendering metadata fields
- no duplicate rendering IDs
- known `variation`, `device`, `view`, `issue_ids`
- `status` matches issue severities
- every referenced image exists
- **every `tests/images/*.png` is covered by a rendering** (new screenshots require JSON entries)

Then it writes:

```text
docs/layout-audit/layout-audit-report.html
```

Open the HTML locally and verify the summary counts, filters, thumbnails, and issue fixes. The report uses relative `../../tests/images/` paths, so keep the HTML in `docs/layout-audit/` (or update `--output` path accordingly).

### Step 5 — Commit / PR

Commit together:

```text
docs/layout-audit/layout-render-assessments.json   # source assessment
docs/layout-audit/layout-audit-report.html         # regenerated report
docs/layout-audit/README.md                        # process (if changed)
scripts/generate-layout-audit-report.py            # generator (if changed)
tests/images/ + tests/LAYOUT_TESTS.md              # if screenshots changed
```

In the PR description include:
- counts from generator output (`✅ / ⚠️ / ❌`)
- new/closed findings
- validation commands run (`lint`, `test`, `layout:report`, generator)

---

## 3. JSON schema quick reference

```json
{
  "schema_version": 1,
  "title": "Daily Museum Artwork — Layout Render Audit",
  "updated_at": "2026-12-16",
  "audited_commit": "7afe61a",
  "source_gallery": "tests/LAYOUT_TESTS.md / tests/images/",
  "status_legend": { "pass": {…}, "warning": {…}, "broken": {…} },
  "devices": { "og_png": { "label": "TRMNL OG", "dimensions": "800×480 · 1-bit" } },
  "views": { "full": { "label": "Full", "dimensions": "800×480 / 5:3" } },
  "variations": { "empty": { "label": "Empty / API unavailable state", "description": "…" } },
  "findings": {
    "finding_id": { "severity": "warning", "title": "…", "description": "…", "fix": "…" }
  },
  "renderings": [
    {
      "id": "empty-og_png-landscape-full",
      "variation": "empty",
      "device": "og_png",
      "orientation": "landscape",
      "view": "full",
      "image": "tests/images/empty-og_png-landscape-full.png",
      "status": "pass",
      "issue_ids": [],
      "assessment": "Centered fallback state renders cleanly…"
    }
  ]
}
```

---

## 4. Current baseline (2026-12-16, commit `e76d30a`)

- **160 renderings:** ✅ 160 pass · ⚠️ 0 warning · ❌ 0 broken
- All previously reported findings were resolved and re-validated against the baseline renderings:
  - `frame_under_scaled` — Frame-specific Liquid scaling (`trmnl.device.model == "frame"` / width) now uses larger `text--*`/`label--*` scales, spacing and padding on Frame. The framework-managed `.title_bar` remains its default size; it is not overridden with custom CSS.
  - `long_text_clamped_compact_views` — tuned responsive clamps (`data-clamp`, `data-clamp-lg`, `data-clamp-portrait`), a reduced long-title scale in quadrant, and metadata priority so full titles/artists/mediums fit.
  - `portrait_narrow_title_bar_truncated` — narrow OG portrait `half_vertical` and `quadrant` use short museum labels (`The Met`, `CMA`, `V&A`) in the title bar.
  - `gallery_split_sparse_placard_gap` — empty details blocks/dividers are no longer rendered and sparse placard content centers vertically.
  - `portrait_half_vertical_image_gap` — gallery_split artwork and placard center as a cohesive group; minimalist portrait half-vertical fills the tall slot with a cover crop.
  - `portrait_full_artwork_gap` — gallery_split portrait full centers artwork and placard as a compact group with no large gap above the card.
  - `dense_portrait_title_clamp` — museum_placard title clamp in portrait compact views now allows the full title.

### Known observations

- Frame `.title_bar` text/height is controlled by Framework 3.4 and remains at its default size; the plugin scales its own content with framework classes only.
- `og_bwry` screenshots are pixel-identical to `og_png` in the current 160-image matrix (the templates use grayscale-only classes and the scenario matrix does not visibly exercise chromatic output). Color-specific checks still come from the publishable recipe suite and `npm run build:color`.
- The `empty` scenario clears only `imageUrl` and `title`, so the title bar retains the merged sample museum name and date from `assets/demo/sample-data.json`.

## 5. Prompt template for an AI reviewer

```text
You are reviewing the Daily Museum Artwork layout renders.

1. Run:
   ./bin/trmnlp lint
   ./bin/trmnlp test --report report tests/plugin_spec.rb
   npm run layout:report

2. Read docs/layout-audit/layout-render-assessments.json and docs/layout-audit/README.md.
3. Inspect every screenshot in tests/images/ across scenarios, devices, orientations and views.
   Use vision on screenshots/contact sheets. Check for truncation/ellipsis, overflow, clipping,
   overlap, missing fallback, whitespace balance, Frame under-scaling, and portrait layout issues.
4. Update the JSON:
   - bump updated_at and audited_commit
   - add/update findings with severity, description, and a Framework 3.4 + Liquid valid fix
   - set each rendering status/issue_ids/assessment
   - add entries for any new variation/device/view screenshots
5. Run python3 scripts/generate-layout-audit-report.py and fix validation errors.
6. Verify docs/layout-audit/layout-audit-report.html and report the final counts and key findings.
```
