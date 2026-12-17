#!/usr/bin/env bash
# Local re-run of one pair (default phpMyAdmin). Writes to repro/, never to raw/.
ROOT="$(cd "$(dirname "$0")" && pwd)"; cd "$ROOT"
export PATH="/opt/homebrew/opt/openjdk@21/bin:$PATH"; export JAVA_HOME="/opt/homebrew/opt/openjdk@21"
CD="${CHROMEDRIVER:-$HOME/.cache/releasepair/chromedriver-mac-arm64/chromedriver}"
p="${1:-phpmyadmin_5.1.3_5.2.1}"; app=${p%%_*}; mkdir -p repro
docker start postgres-db selector-imitator healenium >/dev/null
for i in $(seq 1 40); do [ "$(curl -s -m 3 -o /dev/null -w '%{http_code}' http://localhost:7878/healenium/report/)" != 000 ] && break; sleep 5; done
echo "backend $(curl -s -m 3 -o /dev/null -w '%{http_code}' http://localhost:7878/healenium/report/)"
./pairs.sh up "$p" 25
echo "A $(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:3001/) B $(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:3002/)"
node harvest.js http://127.0.0.1:3001 http://127.0.0.1:3002 "pages_$app.json" "repro/harvest_$p.json" 2>&1 | tail -3
python3 - "$p" <<'PY'
import json,sys
p=sys.argv[1]; d=json.load(open(f'repro/harvest_{p}.json')); seen=set(); br=[]
for x in d:
    k=x['locator']['by']+'|'+x['locator']['value']
    if k in seen: continue
    seen.add(k)
    if x['count_after']==0: br.append(x)
pre=p.split('_')[0][:3]+p.split('_')[1].replace('.','')
json.dump([{'id':'%s_%03d'%(pre,i),'page':x['page'],'locator':x['locator'],'before_text':x['text'],'tag':x['tag']} for i,x in enumerate(br,1)],open(f'repro/scenarios_{p}.json','w'),indent=1)
print('SUMMARY',p,'unique',len(seen),'broken',len(br))
PY
(cd harness && mvn -q -B compile exec:java -Dwebdriver.chrome.driver="$CD" -Dexec.args="$ROOT/repro/scenarios_$p.json http://127.0.0.1:3001 http://127.0.0.1:3002 $ROOT/repro/${p}_healenium.json" 2>&1 | grep -E "RESULT|ERROR|BUILD|Exception" | cut -c1-220 | head -30)
node similo.js "repro/scenarios_$p.json" http://127.0.0.1:3001 http://127.0.0.1:3002 "repro/${p}_similo.json" 2>&1 | cut -c1-200 | tail -6
./pairs.sh down; docker rm -f sdb >/dev/null 2>&1; echo ALLDONE
