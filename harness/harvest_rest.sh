. "$(dirname "$0")/env.sh"; cd "$ROOT"
for p in prometheus_2.53.0_3.0.0 gitea_1.20.6_1.22.3 jaeger_1.50_1.62.0 nodered_3.1.0_4.0.5; do echo "== $p"; ./pairs.sh up $p 30; app=${p%%_*}; timeout 240 node harvest.js http://127.0.0.1:3001 http://127.0.0.1:3002 pages_$app.json harvest_$p.json 2>&1 | awk '{print $1,$(NF-5),$(NF-4),$(NF-3),$(NF-2)}'; done; ./pairs.sh down; echo ALLDONE
