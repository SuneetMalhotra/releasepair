# Real-release-pair false-heal study: status after 7 pairs (15 Dec 2026)

Status: pilot data. Labels are a single first pass and are provisional until two human labellers (Suneet and his outside collaborator) label independently and agreement is computed.

## Step 1: how many tester-style locators break between real releases
Unique locators (id, data-testid, aria-label, name; each matching exactly one element) harvested on release A, tested on release B, same pages.

| Application | Release A -> B | Locators | Broken on B |
|---|---|---|---|
| Grafana | 9.5.21 -> 11.3.0 (two majors) | 105 | 55 (52%) |
| Grafana | 10.4.10 -> 11.3.0 (one major) | 104 | 20 (19%) |
| Grafana | 11.2.0 -> 11.3.0 (one minor) | 103 | 6 (6%) |
| Prometheus | 2.53.0 -> 3.0.0 (UI rewrite) | 13 | 13 (100%) |
| Gitea | 1.20.6 -> 1.22.3 | 12 | 0 |
| Jaeger | 1.50 -> 1.62.0 | 4 | 0 |
| Node-RED | 3.1.0 -> 4.0.5 | 12 | 0 |

Gitea, Jaeger and Node-RED are thin: only unauthenticated pages were reachable, so few locators. They need a logged-in harvest before they count.

## Step 2: what real Healenium does with the broken locators
healenium-web 3.7.0, hlm-backend 4.0.0, score-cap 0.6, database emptied per locator.

| Pair | Attempted | Healed | Declined | Same function | Different function | Not yet labelled |
|---|---|---|---|---|---|---|
| Grafana 9.5.21 -> 11.3.0 | 54 | 54 | 0 | 23 | 29 | 2 |
| Grafana 10.4.10 -> 11.3.0 | 20 | 20 | 0 | 14 | 6 | 0 |
| Grafana 11.2.0 -> 11.3.0 | 6 | 6 | 0 | 3 | 3 | 0 |
| Prometheus 2.53.0 -> 3.0.0 | 13 | 12 | 1 | 0 | 0 | 12 |
| Total | 93 | 92 | 1 | 40 | 38 | 14 |

- Healenium declined once in 93 attempts.
- The same three wrong heals recur in all three Grafana pairs: "Save dashboard" and "Dashboard settings" -> "Zoom out time range"; "Refresh dashboard" -> the refresh-interval picker. Scores 0.90 to 0.94.
- Prometheus: all 12 heals returned inputs with generated ids ending "-light" or "-auto" (the new UI's theme control is the likely target). Probably wrong, but not labelled until a person looks at the page.
- Of the 78 labelled heals, 38 (49%) returned an element with a different function. Not a field rate: 3 of 4 pairs are one application, and the three Grafana pairs share release B, so their results are correlated.

## What is still missing before this is a paper
1. Two-person labelling with an agreement score (kappa).
2. 4-6 more applications with a logged-in harvest (candidates: Gitea, Nextcloud, Mattermost, Redmine, Jenkins, Metabase), and non-overlapping release pairs.
3. healguard verdicts for the three new pairs (done for the first pair only: caught 29 of 29 wrong heals; wrongly rejected 2 of 23 correct ones; strict mode would reject 13 of 23).
4. A second healer (an LLM repairer) for comparison.
5. Locators taken from a real test suite, not only harvested ones, for at least one application (Grafana's own e2e selectors package is a candidate).
