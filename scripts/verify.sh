#!/usr/bin/env bash
# Offline verification. Runs on a temporary copy, so the working tree is never changed.
# Checks: study data untouched, scripts parse, the paper numbers and AI-rater agreement regenerate identically.
# FROZEN_OK=1 skips the study-data check (only when the author has approved the data change).
# HEALGUARD=/path/to/built/healguard tests against that build instead of the pinned npm release.
set -uo pipefail
ROOT="$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"; cd "$ROOT"
HEALGUARD_VERSION=0.2.1   # the release that reproduces the committed verdicts
FROZEN=('*.xlsx' harness/raw harness/ai_raters harness/first_pass harness/e2esel harness/repro harness/repro_invalid_shared_db
  'harness/*.json' 'harness/*_output*.txt' ':!harness/package.json' ':!harness/package-lock.json' ':!harness/ai_raters/*.py')
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
fail=0
step() { # step "name" command...
  local name="$1"; shift
  if "$@" >"$TMP/log" 2>&1; then echo "PASS  $name"; else echo "FAIL  $name"; tail -25 "$TMP/log" | sed 's/^/      /'; fail=1; fi
}

frozen() {
  local base changed
  base="$(git merge-base HEAD origin/main)" || { echo "origin/main not found: run git fetch origin main"; return 1; }
  changed="$( { git diff --name-only "$base" -- "${FROZEN[@]}"; git ls-files -o --exclude-standard -- "${FROZEN[@]}"; } | sort -u)"
  [ -z "$changed" ] || { echo "study data differs from origin/main:"; echo "$changed"; return 1; }
}
if [ "${FROZEN_OK:-}" = 1 ]; then echo "SKIP  study data unchanged (FROZEN_OK=1)"; else step "study data unchanged" frozen; fi

mkdir "$TMP/repo"
git ls-files -co --exclude-standard -z | while IFS= read -r -d '' f; do [ -e "$f" ] && printf '%s\0' "$f"; done \
  | tar --null -T - -cf - | tar -xf - -C "$TMP/repo"
cd "$TMP/repo/harness"

syntax() {
  local f rc=0
  while IFS= read -r f; do
    case "$f" in
      *.py) python3 -c 'import ast,sys; ast.parse(open(sys.argv[1]).read(), sys.argv[1])' "$f" || rc=1 ;;
      *.js) node --check "$f" || rc=1 ;;
      *.sh) bash -n "$f" || rc=1 ;;
    esac
  done < <(find . -type f \( -name '*.py' -o -name '*.js' -o -name '*.sh' \))
  return $rc
}
step "scripts parse" syntax

if [ -z "${HEALGUARD:-}" ]; then
  mkdir "$TMP/hg"
  step "install healguard $HEALGUARD_VERSION" npm install --prefix "$TMP/hg" --ignore-scripts --no-audit --no-fund "healguard@$HEALGUARD_VERSION"
  HEALGUARD="$TMP/hg/node_modules/healguard"
fi
export HEALGUARD

mkdir "$TMP/want"; cp raw/merged.json raw/merged_suite.json raw/final_rows.json finalize_output.txt intervals_output.txt "$TMP/want/"
step "merge records" python3 merge.py
step "merge suite records" python3 merge.py --suite
finalize() { python3 finalize.py > finalize_output.txt; }
step "compute paper numbers" finalize
step "finalize_output.txt is identical" diff "$TMP/want/finalize_output.txt" finalize_output.txt
for f in merged merged_suite final_rows; do step "raw/$f.json is identical" cmp "$TMP/want/$f.json" "raw/$f.json"; done
intervals() { python3 intervals.py > intervals_output.txt && diff "$TMP/want/intervals_output.txt" intervals_output.txt; }
step "intervals_output.txt is identical" intervals
agreement() { # script name in ai_raters, label file it rewrites
  cp "ai_raters/$2" "$TMP/want/$2"
  python3 "ai_raters/$1.py" > "$TMP/$1.txt" && diff "ai_raters/$1_output.txt" "$TMP/$1.txt" && cmp "$TMP/want/$2" "ai_raters/$2"
}
step "AI-rater agreement, first sheet (kappa 0.80), is identical" agreement agreement ai_labels.csv
step "AI-rater agreement, added rows (kappa 0.93), is identical" agreement agreement_v4_added ai_labels_v4_added.csv

[ $fail = 0 ] && echo "VERIFIED" || echo "NOT VERIFIED"
exit $fail
