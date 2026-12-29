# ReleasePair: what self-healing web locators return across real releases

Harness, raw records and analysis for the study "Healed, but on What? An Empirical Study of Self-Healing Web
Locators Across Released Versions of Twenty-One Applications" (Suneet Malhotra, Independent Researcher).

Labels, 16 Dec 2026: each of the 681 labelled rows was labelled four times by AI models (a first pass and three
blind AI raters). On 602 rows all four agree, and that label is used. The author labelled the other 79 rows from a
blind sheet (`harness/labels_author_2026-12-16.json`). There is one human rater and no second human rater.

## What is here

| path | content |
|---|---|
| `harness/` | scripts that start two releases of an application, harvest locators, find breaks and run the healers |
| `harness/raw/` | one record per break and healer; `merged.json` and `final_rows.json` join them |
| `harness/harvest_*.json`, `scenarios_*.json`, `pages_*.json` | harvested locators, broken locators and visited pages per pair |
| `harness/finalize.py`, `derived.py` | compute every number in the paper; output in `harness/finalize_output.txt` |
| `harness/similo2/` | runner for the Similo authors' own code (fetched separately, not redistributed) |
| `harness/suite/` | locators taken from Grafana's and Keycloak's own end-to-end tests |
| `harness/ai_raters/` | blind rows, prompts, and labels from three AI raters (the label of record where all agree with the first pass) |
| `harness/repro/` | re-run of the phpMyAdmin pair on a second machine |
| `harness/SCHEMA.md`, `harness/IMAGES.md` | record schema; image tags and digests |
| `paper/` | LaTeX source of the article |

## Regenerate every number (no containers needed)

Needs git, Python 3, Node 20+ and npm access. From an empty folder:

```
git clone https://github.com/SuneetMalhotra/releasepair
cd releasepair/harness
npm install --no-save --ignore-scripts --prefix ./hg healguard@0.2.1
export HEALGUARD="$PWD/hg/node_modules/healguard"
python3 merge.py && python3 merge.py --suite && python3 finalize.py > my_output.txt
diff finalize_output.txt my_output.txt && echo "All numbers match the published output"
```

healguard 0.2.1 is the release that gives the published verdicts. The scripts use the build that `HEALGUARD` points to
(default `~/Desktop/healguard`). This recomputes the numbers from the stored records and labels; it does not run the healers again.

`bash scripts/verify.sh` does the same on a temporary copy, and also checks the joined records, the intervals and the AI-rater agreement.

## Re-run a pair

Needs Docker, JDK 21, Maven, Node 20+ with Playwright (`npm ci` in `harness/`), Chrome with a matching
chromedriver (`CHROMEDRIVER=/path`), and the Healenium backend started from the upstream
`docker-compose-web.yaml` with containers named `postgres-db`, `healenium` and `selector-imitator`.
Paths are set in `harness/env.sh`.

The upstream compose file publishes its ports on every network interface. Before starting it, prefix each published port with
`127.0.0.1:` (for example `127.0.0.1:7878:7878`). The scripts here already do this for the applications they start.

```
cd harness
./run_pair_local.sh phpmyadmin_5.1.3_5.2.1     # small pair, writes to repro/
./more_apps.sh keycloak                        # any case in more_apps.sh; writes to raw/
similo2/build.sh                               # once; see similo2/NOTES.md
```

`more_apps.sh` creates a throwaway local password file `.pw` if missing. It and `login_*.json` are ignored by git.

## Healers

- Healenium, unmodified: healenium-web 3.7.0, hlm-backend 4.0.0, selector-imitator 1.6, score cap 0.6.
- Similo, the authors' code at commit `743dded` of `michelnass/Similo2`, called through `harness/similo2/`.
- Similo-style, a re-implementation in `harness/similo.js`, kept as a sensitivity check.

## Archive

Archived on Zenodo, DOI [10.5281/zenodo.25314221](https://doi.org/10.5281/zenodo.25314221).

## Licences

Code: MIT (`LICENSE`). Data: CC BY 4.0 (`LICENSE-DATA.md`).
