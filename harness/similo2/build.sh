#!/bin/bash
# Compiles the Similo authors' unmodified sources from the clone together with RunSimilo2 into $SIMILO2_BUILD (outside harness/).
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/env.sh"

head="$(git -C "$SIMILO2_REPO" rev-parse HEAD)"
[ "$head" = "$SIMILO2_COMMIT" ] || { echo "clone is at $head, expected $SIMILO2_COMMIT" >&2; exit 1; }
dirty="$(git -C "$SIMILO2_REPO" status --porcelain -- WidgetLocator/widgetlocator WidgetLocator/javascript.js)"
[ -z "$dirty" ] || { echo "authors' sources are modified in the clone:" >&2; echo "$dirty" >&2; exit 1; }

mkdir -p "$SIMILO2_BUILD/classes" "$SIMILO2_BUILD/work/apps" "$SIMILO2_BUILD/work/bin/drivers"
# Work dir the JVM runs in: the authors' code reads javascript.js, apps/ and bin/drivers/chromedriver.exe relative to cwd.
ln -sf "$SIMILO2_SRC/javascript.js" "$SIMILO2_BUILD/work/javascript.js"
ln -sf "$CHROMEDRIVER" "$SIMILO2_BUILD/work/bin/drivers/chromedriver.exe"

mvn -q -f "$HERE/pom.xml" dependency:build-classpath -Dmdep.outputFile="$SIMILO2_BUILD/deps.cp"
CP="$(cat "$SIMILO2_BUILD/deps.cp"):$SIMILO2_SRC/bin/json-simple-1.1.1.jar"
rm -rf "$SIMILO2_BUILD/classes"/*
"$JAVA_HOME/bin/javac" --release 17 -nowarn -encoding UTF-8 -cp "$CP" -d "$SIMILO2_BUILD/classes" \
  "$SIMILO2_SRC/widgetlocator/Locator.java" "$SIMILO2_SRC/widgetlocator/WidgetLocator.java" "$HERE/src/eval/RunSimilo2.java"

{ echo "commit $head"; (cd "$SIMILO2_SRC" && shasum -a 256 widgetlocator/Locator.java widgetlocator/WidgetLocator.java javascript.js bin/json-simple-1.1.1.jar); } > "$SIMILO2_BUILD/PROVENANCE.txt"
cat "$SIMILO2_BUILD/PROVENANCE.txt"
echo "built into $SIMILO2_BUILD"
