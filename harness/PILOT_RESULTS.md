# Pilot: real Healenium on a real release pair (Grafana 9.5.21 -> 11.3.0)

Run date: 15 Dec 2026. Status: PILOT. One application, one release pair, labels by a single first-pass labeller. Not publishable as a rate until re-labelled by two people and extended to more applications.

## What was run
- Subjects: official images `grafana/grafana-oss:9.5.21` (release A) and `grafana/grafana-oss:11.3.0` (release B), anonymous Admin access, empty default data.
- Locator harvest (`harvest.js`): on 16 pages of release A, every visible interactive element was given the locators a tester would normally write (id, data-testid, aria-label, name). Only locators that matched exactly one element were kept. 105 unique locators.
- On release B, same pages: 55 of the 105 locators (52%) matched nothing.
- Healing (`harness/.../RunReal.java`): real Healenium (healenium-web 3.7.0, hlm-backend 4.0.0, selector-imitator 1.6, score-cap 0.6, recovery-tries 1), database emptied before each locator. Record on A, then findElement on B.
- One of the 55 could not be re-found on A (generated id), leaving 54.

## Result
- Healenium healed 54 of 54. Lowest score 0.741, highest 0.985. It never declined.
- First-pass label of what it returned:
  - same function as the original element: 23
  - different function: 29 (54%)
  - not yet labelled: 2
- Examples of different-function heals: "Save dashboard" -> "Zoom out time range" (score 0.931); "Dashboard settings" -> "Zoom out time range" (0.940); "Add to dashboard" -> "Add query" (0.810); "Disable/enable query" -> "Duplicate query" (0.894); "Delete contact point" -> "More actions" menu (0.825).
- 16 of the 29 share one cause: release B removed the in-page tab bar ("Tab Users", "Tab Silences" ...), and Healenium returned an unrelated link ("Invite", "New alert rule", "Learn more"). Report with and without this cluster: without it, 13 of 38 (34%).

## healguard 0.2.0 on the same heals (unmodified)
- Of the 29 different-function heals: flagged `different` 29, missed 0.
- Of the 23 same-function heals: `same` 10, `uncertain` 11, `different` 2.
  - The 2 false rejections (g035, g052) are links whose target path changed between releases ("/datasources/new" -> "/connections/datasources/new").
  - Strict mode would reject 13 of 23 correct heals. That is a real cost and must be reported.

## Limits
- One app, two major versions apart; a minor-version pair will break fewer locators.
- Harvested locators are not a real test suite; real suites weight elements differently.
- Labels are one pass by one labeller, from element role, name, text and link target. Two human labellers and an agreement score are required.
- Some original elements still exist on release B behind another control (for example Save inside edit mode); the label only judges what Healenium returned.
- The author of healguard ran this. Independent replication is needed.

## Files
- `harvest.js`, `pages.json`, `harvest_grafana_9.5.21_11.3.0.json` (all 105 locators and whether each matches on B)
- `scenarios_real.json` (the 55 broken locators)
- `harness/src/main/java/eval/RunReal.java`
- `raw/grafana_9.5.21_to_11.3.0_healenium.json` (before/after HTML, fingerprints, Healenium score)
- `raw/grafana_9.5.21_to_11.3.0_labels_and_healguard.json`
