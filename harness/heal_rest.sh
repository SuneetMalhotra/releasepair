. "$(dirname "$0")/env.sh"; cd "$ROOT"
for p in grafana_10.4.10_11.3.0 grafana_11.2.0_11.3.0 prometheus_2.53.0_3.0.0; do ./pairs.sh up $p 30
 (cd harness && mvn -q -B compile exec:java -Dwebdriver.chrome.driver=$CD -Dexec.args="$ROOT/scenarios_$p.json http://127.0.0.1:3001 http://127.0.0.1:3002 $ROOT/raw/${p}_healenium.json" 2>&1 | grep -E "RESULT|ERROR")
done; ./pairs.sh down; echo ALLDONE
