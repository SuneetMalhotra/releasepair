# releasepair

Data, harness and analysis for the study "Healed, but on What?" (self-healing web locators across released versions). The records are evidence, so preserving them matters more than tidiness. `harness/SCHEMA.md` describes the records.

## Standing rules
- Never edit raw records, labels, rater output, labelling sheets (`*.xlsx`) or committed `*_output*.txt` files. If one looks wrong, report it and let the author decide.
- Never add, change or guess a label. AI labels must stay marked as AI labels, and there is one human rater. Do not describe it otherwise.
- `paper/` changes only when the author asks. Every number in it must match `harness/finalize_output.txt`.
- The healguard verdicts depend on the healguard version. `scripts/verify.sh` pins it; do not bump the pin without showing that the output is identical.
- Pinned tool and image versions (Healenium, Similo2 commit, Playwright in `harness/package.json`, image digests) are part of the method. Do not update them as routine maintenance.
- Never move or delete a tag or release, or publish the Zenodo deposit.
- Never commit `.pw`, `login_*.json` or anything under `submission/`.
- Changes go through a pull request that the author merges.

## Before calling anything done
Use the `verify` skill (`bash scripts/verify.sh`) and paste its output in the pull request.
