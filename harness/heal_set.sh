#!/usr/bin/env bash
# usage: heal_set.sh <pair name> <B base url> ; the pair must be running and harvest_<pair>.json must exist.
# Builds scenarios_<pair>.json from the broken locators and runs Healenium, the Similo-style script and the Similo authors' code.
. "$(dirname "$0")/env.sh"; cd "$ROOT"; p=$1; B=$2; mkdir -p raw
python3 - $p <<'PY'
import json,sys,re
GEN=re.compile(r'_aria_auto_id_\d+|^mantine-|^react-select-|^:r|^select-files-\d+|^inspector-.*-\d+$|^id-[a-z0-9]+-\d+$|^html5_|^checkbox-radio-switch-|^pf-[a-z\-]+-\d+$|-id-\d+(-|$)|^[A-Za-z0-9+/=]{60,}$|ember\d+')
p=sys.argv[1]; d=json.load(open(f'harvest_{p}.json')); seen=set(); br=[]
for x in d:
    k=x['locator']['by']+'|'+x['locator']['value']
    if k in seen: continue
    seen.add(k)
    if x['locator']['by']=='id' and GEN.search(x['locator']['value']): continue
    if x['count_after']==0: br.append(x)
a0=p.split('_')[0]; pre=a0[:3]+('s' if a0.endswith('suite') else '')+re.sub(r'\W','',p.split('_')[1])[:5]
json.dump([{'id':'%s_%03d'%(pre,i),'page':x['page'],'locator':x['locator'],'before_text':x['text'],'tag':x['tag']} for i,x in enumerate(br,1)],open(f'scenarios_{p}.json','w'),indent=1)
print('SUMMARY',p,'unique',len(seen),'broken',len(br))
PY
n=$(python3 -c "import json;print(len(json.load(open('scenarios_$p.json'))))")
if [ "$n" -gt 0 ] && [ "$n" -le ${MAXBREAKS:-150} ]; then
 LG=""; [ -n "$LOGIN" ] && LG="$ROOT/$LOGIN"
 (cd harness && timeout ${HEAL_TIMEOUT:-1700} mvn -q -B compile exec:java -Dwebdriver.chrome.driver=$CD -Dexec.args="$ROOT/scenarios_$p.json http://127.0.0.1:3001 $B $ROOT/raw/${p}_healenium.json $LG" 2>&1 | grep -E "LOGIN|ERROR" | cut -c1-160; echo "HEALED rows: $(grep -c '"id"' $ROOT/raw/${p}_healenium.json 2>/dev/null)")
 timeout ${HEAL_TIMEOUT:-900} node similo.js scenarios_$p.json http://127.0.0.1:3001 $B raw/${p}_similo.json 2>&1 | awk '{print $3}' | sort | uniq -c | tr '\n' ' '; echo
 SIMILO2_WINDOW=1280,1043 timeout ${HEAL_TIMEOUT:-3600} similo2/run.sh scenarios_$p.json http://127.0.0.1:3001 $B raw/${p}_similo2.json 2>&1 | grep -c "^SIM2 .* ok" | sed "s/^/SIMILO2 ok rows: /"
fi
