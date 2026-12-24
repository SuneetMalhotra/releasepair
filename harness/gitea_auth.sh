. "$(dirname "$0")/env.sh"; cd "$ROOT"; VA=$1; VB=$2; p=giteaauth_${VA}_${VB}
docker rm -f sA sB >/dev/null 2>&1
PW=$(head -c 12 /dev/urandom | base64 | tr -dc 'A-Za-z0-9')aA1
python3 -c "import json,sys;json.dump({'path':'/user/login','userSel':'#user_name','passSel':'#password','user':'tester','pass':sys.argv[1]},open('login_gitea.json','w'))" "$PW"
i=0; for x in "sA 127.0.0.1:3001 $VA" "sB localhost:3002 $VB"; do set -- $x; port=${2##*:}
 docker run -d --name $1 -p 127.0.0.1:$port:3000 -e GITEA__security__INSTALL_LOCK=true -e GITEA__database__DB_TYPE=sqlite3 -e GITEA__server__ROOT_URL=http://$2/ -e GITEA__service__DISABLE_REGISTRATION=false gitea/gitea:$3 >/dev/null; done
sleep 30
for c in "sA 3001" "sB 3002"; do set -- $c
 docker exec -u git $1 gitea admin user create --username tester --password "$PW" --email tester@example.test --admin --must-change-password=false 2>&1 | tail -1
 curl -s --noproxy '*' -u "tester:$PW" -H 'Content-Type: application/json' -X POST http://127.0.0.1:$2/api/v1/user/repos -d '{"name":"demo","auto_init":true,"description":"seed repo"}' -o /dev/null -w "repo %{http_code}\n"
 curl -s --noproxy '*' -u "tester:$PW" -H 'Content-Type: application/json' -X POST http://127.0.0.1:$2/api/v1/repos/tester/demo/issues -d '{"title":"Seed issue","body":"seed"}' -o /dev/null -w "issue %{http_code}\n"
done
if [ -n "$ONLY_SIMILO2" ]; then export LOGIN=login_gitea.json; SIMILO2_WINDOW=1280,1043 timeout ${HEAL_TIMEOUT:-3600} similo2/run.sh scenarios_$p.json http://127.0.0.1:3001 http://localhost:3002 raw/${p}_similo2.json 2>&1 | grep -c "^SIM2 .* ok" | sed "s/^/SIMILO2 ok rows: /"; docker rm -f sA sB >/dev/null 2>&1; echo PAIRDONE $p; exit 0; fi
echo '["/","/user/settings","/user/settings/account","/user/settings/appearance","/user/settings/security","/user/settings/applications","/user/settings/keys","/repo/create","/org/create","/tester/demo","/tester/demo/issues","/tester/demo/issues/new","/tester/demo/issues/1","/tester/demo/pulls","/tester/demo/settings","/tester/demo/wiki","/tester/demo/releases","/tester/demo/branches","/explore/repos","/notifications","/admin","/admin/users","/admin/config","/issues","/tester"]' > pages_giteaauth.json
LOGIN=login_gitea.json timeout 500 node harvest.js http://127.0.0.1:3001 http://localhost:3002 pages_giteaauth.json harvest_$p.json 2>&1 | awk '{print $1,$(NF-5),$(NF-4),$(NF-3),$(NF-2)}'
python3 - $p <<'PY'
import json,sys
p=sys.argv[1]; d=json.load(open(f'harvest_{p}.json')); seen=set(); br=[]
for x in d:
    k=x['locator']['by']+'|'+x['locator']['value']
    if k in seen: continue
    seen.add(k)
    if x['count_after']==0: br.append(x)
pre='gta'+p.split('_')[1].replace('.','')
json.dump([{'id':'%s_%03d'%(pre,i),'page':x['page'],'locator':x['locator'],'before_text':x['text'],'tag':x['tag']} for i,x in enumerate(br,1)],open(f'scenarios_{p}.json','w'),indent=1)
print('SUMMARY',p,'unique',len(seen),'broken',len(br))
PY
(cd harness && mvn -q -B compile exec:java -Dwebdriver.chrome.driver=$CD -Dexec.args="$ROOT/scenarios_$p.json http://127.0.0.1:3001 http://localhost:3002 $ROOT/raw/${p}_healenium.json $ROOT/login_gitea.json" 2>&1 | grep -E "RESULT|ERROR|LOGIN" | cut -c1-220)
echo PAIRDONE $p
