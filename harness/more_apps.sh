#!/usr/bin/env bash
# usage: more_apps.sh <app> ; runs setup, crawl, harvest, Healenium, Similo-style for one new pair
ROOT="$(cd "$(dirname "$0")" && pwd)"; cd "$ROOT"
export PATH="/opt/homebrew/opt/openjdk@21/bin:$PATH"; [ -d /opt/homebrew/opt/openjdk@21 ] && export JAVA_HOME=/opt/homebrew/opt/openjdk@21
CD="${CHROMEDRIVER:-$HOME/.cache/releasepair/chromedriver-mac-arm64/chromedriver}"
command -v timeout >/dev/null || timeout(){ perl -e 'alarm shift; exec @ARGV' "$@"; }
[ -f .pw ] || { (umask 077; echo "T$(openssl rand -hex 10)x9" > .pw); }
PW=$(cat .pw); APP=$1; mkdir -p raw
docker start postgres-db selector-imitator healenium >/dev/null 2>&1
docker rm -f sA sB wdb >/dev/null 2>&1; docker network create rp >/dev/null 2>&1
mk(){ python3 -c "import json,sys;json.dump({'path':sys.argv[1],'userSel':sys.argv[2],'passSel':sys.argv[3],'user':sys.argv[4],'pass':sys.argv[5]},open('login_cur.json','w'))" "$@"; }
GU='input:not([type=password]):not([type=hidden]):not([type=checkbox]):not([type=submit])'; GP='input[type=password]'
LOGIN=""; START="/"; WAIT=30
case $APP in
 jenkins) VA=2.387.3-lts; VB=2.462.3-lts; for x in "sA 3001 $VA" "sB 3002 $VB"; do set -- $x; docker run -d --name $1 -p 127.0.0.1:$2:8080 -e JAVA_OPTS=-Djenkins.install.runSetupWizard=false jenkins/jenkins:$3 >/dev/null; done; WAIT=75;;
 kanboard) VA=v1.2.30; VB=v1.2.40; for x in "sA 3001 $VA" "sB 3002 $VB"; do set -- $x; docker run -d --name $1 -p 127.0.0.1:$2:80 kanboard/kanboard:$3 >/dev/null; done; mk "/login" "#form-username" "#form-password" admin admin; LOGIN=1;;
 linkding) VA=1.22.0; VB=1.36.0; for x in "sA 3001 $VA" "sB 3002 $VB"; do set -- $x; docker run -d --name $1 -p 127.0.0.1:$2:9090 -e LD_SUPERUSER_NAME=tester -e LD_SUPERUSER_PASSWORD="$PW" sissbruecker/linkding:$3 >/dev/null; done; mk "/login/" "#id_username" "#id_password" tester "$PW"; LOGIN=1; START="/bookmarks"; WAIT=150; export CRAWL_DEPTH=2 CRAWL_MAX=40;;
 rabbitmq) VA=3.11-management; VB=3.13-management; for x in "sA 3001 $VA" "sB 3002 $VB"; do set -- $x; docker run -d --name $1 -p 127.0.0.1:$2:15672 rabbitmq:$3 >/dev/null; done; mk "/" "input[name=username]" "input[name=password]" guest guest; LOGIN=1; WAIT=50;;
 pgadmin) VA=7.8; VB=8.12; for x in "sA 3001 $VA" "sB 3002 $VB"; do set -- $x; docker run -d --name $1 -p 127.0.0.1:$2:80 -e PGADMIN_DEFAULT_EMAIL=tester@example.com -e PGADMIN_DEFAULT_PASSWORD="$PW" -e PGADMIN_CONFIG_SERVER_MODE=False -e PGADMIN_CONFIG_MASTER_PASSWORD_REQUIRED=False dpage/pgadmin4:$3 >/dev/null; done; START="/browser/"; WAIT=60;;
 traefik) VA=v2.11; VB=v3.2; for x in "sA 3001 $VA" "sB 3002 $VB"; do set -- $x; docker run -d --name $1 -p 127.0.0.1:$2:8080 traefik:$3 --api.insecure=true >/dev/null; done; START="/dashboard/"; WAIT=15;;
 gotify) VA=2.2.0; VB=2.5.0; for x in "sA 3001 $VA" "sB 3002 $VB"; do set -- $x; docker run -d --name $1 -p 127.0.0.1:$2:80 gotify/server:$3 >/dev/null; done; mk "/" "$GU" "$GP" admin admin; LOGIN=1; WAIT=15;;
 wallabag) VA=2.5.4; VB=2.6.9; for x in "sA 127.0.0.1:3001 $VA" "sB localhost:3002 $VB"; do set -- $x; docker run -d --name $1 -p 127.0.0.1:${2##*:}:80 -e SYMFONY__ENV__DOMAIN_NAME=http://$2 wallabag/wallabag:$3 >/dev/null; done; mk "/login" "#username" "#password" wallabag wallabag; LOGIN=1; WAIT=240;;
 nextcloud) VA=27-apache; VB=29-apache; for x in "sA 3001 $VA" "sB 3002 $VB"; do set -- $x; docker run -d --name $1 -p 127.0.0.1:$2:80 -e SQLITE_DATABASE=nc -e NEXTCLOUD_ADMIN_USER=tester -e NEXTCLOUD_ADMIN_PASSWORD="$PW" -e NEXTCLOUD_TRUSTED_DOMAINS="localhost 127.0.0.1" nextcloud:$3 >/dev/null; done; mk "/login" "#user" "#password" tester "$PW"; LOGIN=1; START="/apps/files/"; WAIT=150;;
 wordpress) VA=6.2; VB=6.6; docker run -d --name wdb --network rp -e MARIADB_ROOT_PASSWORD="$PW" mariadb:10.11 >/dev/null; sleep 25; docker exec wdb mariadb -uroot -p"$PW" -e "create database wpa; create database wpb;" 2>&1 | tail -1
   for x in "sA 3001 $VA wpa" "sB 3002 $VB wpb"; do set -- $x; docker run -d --name $1 --network rp -p 127.0.0.1:$2:80 -e WORDPRESS_DB_HOST=wdb -e WORDPRESS_DB_USER=root -e WORDPRESS_DB_PASSWORD="$PW" -e WORDPRESS_DB_NAME=$4 wordpress:$3 >/dev/null; done; sleep 30
   for h in 127.0.0.1:3001 localhost:3002; do curl -s --noproxy '*' -o /dev/null -w "wp install %{http_code}\n" "http://$h/wp-admin/install.php?step=2" --data-urlencode weblog_title=Demo --data-urlencode user_name=tester --data-urlencode admin_password="$PW" --data-urlencode admin_password2="$PW" --data-urlencode pw_weak=1 --data-urlencode admin_email=tester@example.com --data-urlencode Submit=Install; done
   mk "/wp-login.php" "#user_login" "#user_pass" tester "$PW"; LOGIN=1; START="/wp-admin/"; WAIT=5;;
 redmine) VA=5.0.5; VB=6.0.1; for x in "sA 3001 $VA" "sB 3002 $VB"; do set -- $x; docker run -d --name $1 -p 127.0.0.1:$2:3000 redmine:$3 >/dev/null; done; sleep 90
   for c in sA sB; do docker exec -e REDMINE_LANG=en -e RAILS_ENV=production $c bundle exec rake redmine:load_default_data >/dev/null 2>&1
    docker exec -e RPW="$PW" $c bin/rails runner -e production "u=User.find_by_login('admin'); u.password=u.password_confirmation=ENV['RPW']; u.must_change_passwd=false; u.save!; p=Project.create!(name:'Demo',identifier:'demo'); p.trackers=Tracker.all; p.save!; Issue.create!(project:p,tracker:Tracker.first,subject:'First issue',author:u,priority:IssuePriority.first,status:IssueStatus.first)" 2>&1 | tail -2; done
   mk "/login" "#username" "#password" admin "$PW"; LOGIN=1; START="/projects/demo"; WAIT=5; export CRAWL_DEPTH=2 CRAWL_MAX=40;;
 keycloak) VA=22.0.5; VB=26.0.5; for x in "sA 3001 $VA" "sB 3002 $VB"; do set -- $x; docker run -d --name $1 -p 127.0.0.1:$2:8080 -e KEYCLOAK_ADMIN=admin -e KEYCLOAK_ADMIN_PASSWORD="$PW" quay.io/keycloak/keycloak:$3 start-dev >/dev/null; done
   mk "/admin/master/console/" "#username" "#password" admin "$PW"; LOGIN=1; START="/admin/master/console/"; WAIT=90; export CRAWL_DEPTH=2 CRAWL_MAX=40;;
 bookstack) VA=version-v23.10.4; VB=version-v24.10; docker run -d --name wdb --network rp -e MARIADB_ROOT_PASSWORD="$PW" mariadb:10.11 >/dev/null; sleep 25; docker exec wdb mariadb -uroot -p"$PW" -e "create database bsa; create database bsb;" 2>&1 | tail -1
   KEY="base64:$(openssl rand -base64 32)"; for x in "sA 127.0.0.1:3001 $VA bsa" "sB localhost:3002 $VB bsb"; do set -- $x; docker run -d --name $1 --network rp -p 127.0.0.1:${2##*:}:80 -e APP_URL=http://$2 -e APP_KEY="$KEY" -e DB_HOST=wdb -e DB_USERNAME=root -e DB_PASSWORD="$PW" -e DB_DATABASE=$4 lscr.io/linuxserver/bookstack:$3 >/dev/null; done
   mk "/login" "#email" "#password" admin@admin.com password; LOGIN=1; START="/"; WAIT=120; export CRAWL_DEPTH=2 CRAWL_MAX=40;;
 minio) VA=RELEASE.2023-03-20T20-16-18Z; VB=RELEASE.2024-10-13T13-34-11Z; for x in "sA 3001 $VA" "sB 3002 $VB"; do set -- $x; docker run -d --name $1 -p 127.0.0.1:$2:9001 quay.io/minio/minio:$3 server /data --console-address :9001 >/dev/null; done
   mk "/login" "#accessKey" "#secretKey" minioadmin minioadmin; LOGIN=1; START="/buckets"; WAIT=20; export CRAWL_DEPTH=2 CRAWL_MAX=40;;
 ghost) VA=5.59.0; VB=5.105.0; for x in "sA 127.0.0.1:3001 $VA" "sB localhost:3002 $VB"; do set -- $x; docker run -d --name $1 -p 127.0.0.1:${2##*:}:2368 -e NODE_ENV=development -e url=http://$2 -e security__staffDeviceVerification=false ghost:$3 >/dev/null; done; sleep 75
   for h in 127.0.0.1:3001 localhost:3002; do curl -s --noproxy '*' -o /dev/null -w "ghost setup %{http_code}\n" -H 'Content-Type: application/json' -H "Origin: http://$h" "http://$h/ghost/api/admin/authentication/setup/" -d "{\"setup\":[{\"name\":\"Tester\",\"email\":\"tester@example.com\",\"password\":\"$PW\",\"blogTitle\":\"Demo\"}]}"; done
   mk "/ghost/#/signin" "input[name=identification]" "input[name=password]" tester@example.com "$PW"; LOGIN=1; START="/ghost/#/dashboard"; WAIT=5; export CRAWL_DEPTH=2 CRAWL_MAX=40;;
 metabase) VA=v0.47.0; VB=v0.51.1; for x in "sA 3001 $VA" "sB 3002 $VB"; do set -- $x; docker run -d --name $1 -p 127.0.0.1:$2:3000 -e MB_ANON_TRACKING_ENABLED=false -e MB_CHECK_FOR_UPDATES=false metabase/metabase:$3 >/dev/null; done
   for h in 127.0.0.1:3001 localhost:3002; do for i in $(seq 1 90); do [ "$(curl -s --noproxy '*' -m 5 -o /dev/null -w '%{http_code}' http://$h/api/health)" = 200 ] && break; sleep 10; done
    TOK=$(curl -s --noproxy '*' http://$h/api/session/properties | python3 -c "import json,sys;print(json.load(sys.stdin).get('setup-token') or '')")
    curl -s --noproxy '*' -o /dev/null -w "metabase setup %{http_code}\n" -H 'Content-Type: application/json' http://$h/api/setup -d "{\"token\":\"$TOK\",\"user\":{\"first_name\":\"Test\",\"last_name\":\"User\",\"email\":\"tester@example.com\",\"password\":\"$PW\",\"site_name\":\"Demo\"},\"prefs\":{\"site_name\":\"Demo\",\"allow_tracking\":false}}"; done
   mk "/auth/login" "input[name=username]" "input[name=password]" tester@example.com "$PW"; LOGIN=1; START="/"; WAIT=5; export CRAWL_DEPTH=2 CRAWL_MAX=40;;
 mattermost) VA=9.5.0; VB=10.2.0; for x in "sA 3001 $VA" "sB 3002 $VB"; do set -- $x; docker run -d --name $1 -p 127.0.0.1:$2:8065 -e MM_SERVICESETTINGS_ENABLEDESKTOPLANDINGPAGE=false mattermost/mattermost-preview:$3 >/dev/null; done
   for h in 127.0.0.1:3001 localhost:3002; do for i in $(seq 1 60); do [ "$(curl -s --noproxy '*' -m 5 -o /dev/null -w '%{http_code}' http://$h/api/v4/system/ping)" = 200 ] && break; sleep 10; done
    curl -s --noproxy '*' -o /dev/null -w "mm user %{http_code}\n" -H 'Content-Type: application/json' http://$h/api/v4/users -d "{\"email\":\"tester@example.com\",\"username\":\"tester\",\"password\":\"$PW\"}"
    TK=$(curl -s --noproxy '*' -D - -o /dev/null -H 'Content-Type: application/json' http://$h/api/v4/users/login -d "{\"login_id\":\"tester\",\"password\":\"$PW\"}" | awk 'tolower($1)=="token:"{print $2}' | tr -d '\r')
    curl -s --noproxy '*' -o /dev/null -w "mm team %{http_code}\n" -H "Authorization: Bearer $TK" -H 'Content-Type: application/json' http://$h/api/v4/teams -d '{"name":"demo","display_name":"Demo","type":"O"}'; done
   mk "/login" "#input_loginId" "#input_password-input" tester "$PW"; LOGIN=1; START="/demo/channels/town-square"; WAIT=5; export CRAWL_DEPTH=2 CRAWL_MAX=40;;
esac
p=${APP}_${VA}_${VB}; sleep $WAIT
for port in 3001 3002; do curl -s --noproxy '*' -m 15 -o /dev/null -w "up:$port %{http_code}\n" http://127.0.0.1:$port$START; done
[ -n "$LOGIN" ] && export LOGIN=login_cur.json || unset LOGIN
if [ -n "$ONLY_SIMILO2" ]; then SIMILO2_WINDOW=1280,1043 timeout ${HEAL_TIMEOUT:-3600} similo2/run.sh scenarios_$p.json http://127.0.0.1:3001 http://localhost:3002 raw/${p}_similo2.json 2>&1 | grep -c "^SIM2 .* ok" | sed "s/^/SIMILO2 ok rows: /"; docker rm -f sA sB wdb >/dev/null 2>&1; echo PAIRDONE $p; exit 0; fi
timeout 600 node crawl.js http://127.0.0.1:3001 "$START" pages_$p.json
timeout 2400 node harvest.js http://127.0.0.1:3001 http://localhost:3002 pages_$p.json harvest_$p.json 2>&1 | grep -E "SKIPPED|login|locators" | cut -c1-150
mkheal(){ local p=$1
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
 LG=""; [ -n "$LOGIN" ] && LG="$ROOT/login_cur.json"
 (cd harness && timeout ${HEAL_TIMEOUT:-1700} mvn -q -B compile exec:java -Dwebdriver.chrome.driver=$CD -Dexec.args="$ROOT/scenarios_$p.json http://127.0.0.1:3001 http://localhost:3002 $ROOT/raw/${p}_healenium.json $LG" 2>&1 | grep -E "LOGIN|ERROR" | cut -c1-160; echo "HEALED rows: $(grep -c '"id"' $ROOT/raw/${p}_healenium.json 2>/dev/null)")
 timeout ${HEAL_TIMEOUT:-900} node similo.js scenarios_$p.json http://127.0.0.1:3001 http://localhost:3002 raw/${p}_similo.json 2>&1 | awk '{print $3}' | sort | uniq -c | tr '\n' ' '; echo
 SIMILO2_WINDOW=1280,1043 timeout ${HEAL_TIMEOUT:-3600} similo2/run.sh scenarios_$p.json http://127.0.0.1:3001 http://localhost:3002 raw/${p}_similo2.json 2>&1 | grep -c "^SIM2 .* ok" | sed "s/^/SIMILO2 ok rows: /"
fi
}
mkheal $p
if [ -n "$SUITE_SEL" ]; then ps=${APP}suite_${VA}_${VB}
 timeout 2400 node suite/harvest_suite.js http://127.0.0.1:3001 http://localhost:3002 pages_$p.json "$SUITE_SEL" harvest_$ps.json 2>&1 | grep -c 'suite locators' | sed 's/^/suite pages: /'
 mkheal $ps
fi
docker rm -f sA sB wdb >/dev/null 2>&1; echo PAIRDONE $p
