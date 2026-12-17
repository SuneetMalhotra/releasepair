# Record schema

All files are JSON, UTF-8. Pair names have the form `<application>_<release A>_<release B>`.

## `pages_<pair>.json`
List of page paths (strings) visited on both releases.

## `harvest_<pair>.json`
One object per harvested locator and page.

| field | type | meaning |
|---|---|---|
| `locator.by` | `id` or `css` | locator kind |
| `locator.value` | string | the id, or a CSS attribute selector on `data-testid`, `aria-label` or `name` |
| `tag` | string | tag of the element on release A |
| `text` | string | visible text or value on release A, first 60 characters |
| `html` | string | outer HTML on release A, first 300 characters |
| `page` | string | page path |
| `count_after` | integer | number of elements the locator matches on release B; 0 means broken, -1 means the selector was invalid |

## `scenarios_<pair>.json`
The broken locators of a pair, one per unique locator: `id`, `page`, `locator`, `before_text`, `tag`.

## `raw/<pair>_healenium.json`
One object per scenario, from unmodified Healenium.

| field | meaning |
|---|---|
| `id`, `page`, `locator` | as in the scenario |
| `before_html`, `before_fp` | element on release A: outer HTML and fingerprint |
| `url_after` | URL on release B |
| `locator_still_matches_without_healing` | control check on release B |
| `healed` | whether Healenium returned an element |
| `after_html`, `after_fp` | returned element on release B |
| `hlm_healing_result` | Healenium's own record, including its score and healed locator |
| `status` | `ok` or an error description |

## `raw/<pair>_similo.json`
One object per scenario, from the Similo-style re-implementation (`similo.js`):
`id`, `page`, `locator`, `status`, `before_fp`, `before_html`, `healed`, `after_fp`, `after_html`,
`similo_score` (best candidate), `similo_second` (second best), `candidates` (number scored).

## Fingerprint (`*_fp`)
Produced by `harness/src/main/resources/capture.js`: `tag`, `role`, `name` (accessible name), `text`, `type`,
`nameAttr`, `hrefPath`, `label`, `heading`, and `box` (`x`, `y`, `w`, `h` in CSS pixels). Box values depend on
the browser build and platform.

## `raw/merged.json` and `raw/final_rows.json`
One object per break that both healers were run on.

| field | meaning |
|---|---|
| `pair`, `id`, `page`, `locator` | identification |
| `orig`, `before_html`, `before_fp` | the original element (role and name, HTML, fingerprint) |
| `hlm_healed`, `hlm_score`, `hlm_pick`, `hlm_html`, `hlm_fp` | Healenium outcome |
| `sim_healed`, `sim_score`, `sim_second`, `sim_pick`, `sim_html`, `sim_fp` | Similo-style outcome |
| `same_pick` | both healers returned the same element |
| `hlm_label`, `sim_label` | `correct` (same function), `wrong` (different function), `unclear`, or `declined` |
| `hg_hlm`, `hg_sim` | healguard verdict: `same`, `uncertain` or `different` (`final_rows.json` only) |

Labels: the first-pass AI labels are in `finalize.py` and `labels_first_pass_ai_*.json`. `labels_author_*.json` holds the author's labels for the 79 rows on which the first pass and the three AI raters did not all agree; `finalize.py` applies them over the first pass. The other 602 rows keep the label all four AI passes gave. One human rater; no second human rater.

## `ai_raters/`
`rows.jsonl` is the blind sheet with neutral row keys; `row_key_map.json` maps them to sheet ids
(`<record id>-H` for Healenium's element, `-S` for the Similo-style element when it differs).
`ai_labels.csv` holds the labels of the AI raters. These are AI ratings.
