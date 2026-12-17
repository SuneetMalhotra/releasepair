#!/bin/bash
# usage: run.sh <scenarios.json> <A> <B> <out.json> [login.json]     (login may also be given as env LOGIN)
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/env.sh"
[ $# -ge 4 ] || { echo "usage: $0 <scenarios.json> <A> <B> <out.json> [login.json]" >&2; exit 2; }
abs() { case "$1" in /*) echo "$1";; *) echo "$PWD/$1";; esac; }
SCEN="$(abs "$1")"; A="$2"; B="$3"; OUT="$(abs "$4")"
LOGIN_ARG=()
if [ $# -ge 5 ]; then LOGIN_ARG=("$(abs "$5")"); elif [ -n "${LOGIN:-}" ]; then export LOGIN="$(abs "$LOGIN")"; fi
[ -f "$SIMILO2_BUILD/classes/eval/RunSimilo2.class" ] || { echo "not built; run $HERE/build.sh" >&2; exit 1; }
CP="$SIMILO2_BUILD/classes:$(cat "$SIMILO2_BUILD/deps.cp"):$SIMILO2_SRC/bin/json-simple-1.1.1.jar"
cd "$SIMILO2_BUILD/work"
exec "$JAVA_HOME/bin/java" -Djava.awt.headless=true -Dcapture.js="$HERE/../harness/src/main/resources/capture.js" \
  -cp "$CP" eval.RunSimilo2 "$SCEN" "$A" "$B" "$OUT" ${LOGIN_ARG[@]+"${LOGIN_ARG[@]}"}
