. "$(dirname "$0")/env.sh"; cd "$ROOT"

for p in grafana_9.5.21_11.3.0 grafana_10.4.10_11.3.0 grafana_11.2.0_11.3.0 prometheus_2.53.0_3.0.0 phpmyadmin_5.1.3_5.2.1; do
 if [ $p = grafana_9.5.21_11.3.0 ]; then docker rm -f sA sB >/dev/null 2>&1; G="-e GF_AUTH_ANONYMOUS_ENABLED=true -e GF_AUTH_ANONYMOUS_ORG_ROLE=Admin -e GF_ANALYTICS_REPORTING_ENABLED=false -e GF_ANALYTICS_CHECK_FOR_UPDATES=false"; docker run -d --name sA -p 127.0.0.1:3001:3000 $G grafana/grafana-oss:9.5.21 >/dev/null; docker run -d --name sB -p 127.0.0.1:3002:3000 $G grafana/grafana-oss:11.3.0 >/dev/null; sleep 30; sc=scenarios_real.json; else ./pairs.sh up $p 30; sc=scenarios_$p.json; fi
 timeout 900 node similo.js $sc http://127.0.0.1:3001 http://127.0.0.1:3002 raw/${p}_similo.json 2>&1 | cut -c1-200
 echo SIMDONE $p
done
./pairs.sh down; docker rm -f sdb >/dev/null 2>&1
for v in 1.20.6 1.19.4; do p=giteaauth_${v}_1.22.3
 docker rm -f sA sB >/dev/null 2>&1; PW=$(python3 -c "import json;print(json.load(open('login_gitea.json'))['pass'])")
 for x in "sA 127.0.0.1:3001 $v" "sB localhost:3002 1.22.3"; do set -- $x; port=${2##*:}; docker run -d --name $1 -p 127.0.0.1:$port:3000 -e GITEA__security__INSTALL_LOCK=true -e GITEA__database__DB_TYPE=sqlite3 -e GITEA__server__ROOT_URL=http://$2/ gitea/gitea:$3 >/dev/null; done; sleep 30
 for c in "sA 3001" "sB 3002"; do set -- $c; docker exec -u git $1 gitea admin user create --username tester --password "$PW" --email tester@example.test --admin --must-change-password=false >/dev/null 2>&1
  curl -s --noproxy '*' -u "tester:$PW" -H 'Content-Type: application/json' -X POST http://127.0.0.1:$2/api/v1/user/repos -d '{"name":"demo","auto_init":true,"description":"seed repo"}' -o /dev/null
  curl -s --noproxy '*' -u "tester:$PW" -H 'Content-Type: application/json' -X POST http://127.0.0.1:$2/api/v1/repos/tester/demo/issues -d '{"title":"Seed issue","body":"seed"}' -o /dev/null; done
 LOGIN=login_gitea.json timeout 900 node similo.js scenarios_$p.json http://127.0.0.1:3001 http://localhost:3002 raw/${p}_similo.json 2>&1 | cut -c1-200
 echo SIMDONE $p
done; docker rm -f sA sB >/dev/null 2>&1; echo SIMALLDONE
