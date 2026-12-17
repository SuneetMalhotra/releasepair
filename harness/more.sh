. "$(dirname "$0")/env.sh"; cd "$ROOT"
pgrep dockerd >/dev/null || { nohup dockerd > /tmp/dockerd2.log 2>&1 & sleep 10; }
for i in mariadb:10.11 phpmyadmin:5.1.3 phpmyadmin:5.2.1 swaggerapi/swagger-ui:v4.15.5 swaggerapi/swagger-ui:v5.17.14 axllent/mailpit:v1.12.0 axllent/mailpit:v1.21.0; do docker pull -q $i 2>&1 | tail -1; done
for p in phpmyadmin_5.1.3_5.2.1 swaggerui_4.15.5_5.17.14 mailpit_1.12.0_1.21.0; do echo "== $p"; ./pairs.sh up $p 25; app=${p%%_*}; timeout 400 node harvest.js http://127.0.0.1:3001 http://127.0.0.1:3002 pages_$app.json harvest_$p.json 2>&1 | awk '{print $1,$(NF-5),$(NF-4),$(NF-3),$(NF-2)}'
 python3 - $p <<'PY'
import json,sys
p=sys.argv[1]; d=json.load(open(f'harvest_{p}.json')); seen=set(); br=[]
for x in d:
    k=x['locator']['by']+'|'+x['locator']['value']
    if k in seen: continue
    seen.add(k)
    if x['count_after']==0: br.append(x)
pre=p.split('_')[0][:3]+p.split('_')[1].replace('.','')
json.dump([{'id':'%s_%03d'%(pre,i),'page':x['page'],'locator':x['locator'],'before_text':x['text'],'tag':x['tag']} for i,x in enumerate(br,1)],open(f'scenarios_{p}.json','w'),indent=1)
print('SUMMARY',p,'unique',len(seen),'broken',len(br))
PY
 n=$(python3 -c "import json;print(len(json.load(open('scenarios_$p.json'))))")
 if [ "$n" -gt 0 ]; then (cd harness && mvn -q -B compile exec:java -Dwebdriver.chrome.driver=$CD -Dexec.args="$ROOT/scenarios_$p.json http://127.0.0.1:3001 http://127.0.0.1:3002 $ROOT/raw/${p}_healenium.json" 2>&1 | grep -E "RESULT|ERROR" | cut -c1-200); fi
done; ./pairs.sh down; docker rm -f sdb; echo ALLDONE
