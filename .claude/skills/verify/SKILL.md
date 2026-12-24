---
name: verify
description: Prove a change to releasepair works before calling it done. Use after any edit, dependency update or before opening or approving a pull request.
---
# Verify releasepair

Goal: evidence that every number computed for the paper still regenerates exactly from the raw records.

1. Run `bash scripts/verify.sh`. It works on a temporary copy, without containers, in under a minute. It needs Python 3, Node 20+, npm access and `origin/main` fetched.
2. If the change touches something the script does not run, exercise that too, or say it was not exercised. Crawling, harvesting and healing (`crawl.js`, `harvest.js`, `*_all.sh`, `harness/harness/`, `similo2/`) need Docker, JDK 21 and Chrome; the script only checks that they parse. The Java code is not compiled.
3. Report the PASS/FAIL lines as printed. Work is done only when the last line is `VERIFIED`.

Not covered: `ai_raters/agreement.py` and `agreement_v4_added.py`. They read the final labels, while their committed outputs were made against the first-pass labels, so they do not reproduce today. Running `agreement_v4_added.py` also rewrites `ai_labels_v4_added.csv`.

Hard rules
- A failure is a finding. Do not regenerate a committed output to make a diff disappear.
- `FROZEN_OK=1` is only for a data change the author approved. Say so in the pull request.
