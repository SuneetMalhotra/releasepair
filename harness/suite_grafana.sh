#!/usr/bin/env bash
# Test-suite locators for Grafana: selectors from @grafana/e2e-selectors at release A, same pages as the harvested study.
. "$(dirname "$0")/env.sh"; cd "$ROOT"; G="-e GF_AUTH_ANONYMOUS_ENABLED=true -e GF_AUTH_ANONYMOUS_ORG_ROLE=Admin -e GF_ANALYTICS_REPORTING_ENABLED=false -e GF_ANALYTICS_CHECK_FOR_UPDATES=false"
for v in 9.5.21 10.4.10 11.2.0; do docker rm -f sA sB >/dev/null 2>&1
 docker run -d --name sA -p 127.0.0.1:3001:3000 $G grafana/grafana-oss:$v >/dev/null; docker run -d --name sB -p 127.0.0.1:3002:3000 $G grafana/grafana-oss:11.3.0 >/dev/null; sleep 40
 python3 -c "import json;json.dump(sorted({x['page'] for x in json.load(open('harvest_grafana_${v}_11.3.0.json'))}-({'/admin/settings','/admin/orgs','/admin/stats','/profile'} if '$v'=='9.5.21' else set())),open('suite/pages_grafana_$v.json','w'))"
 ps=grafanasuite_${v}_11.3.0
 timeout 2400 node suite/harvest_suite.js http://127.0.0.1:3001 http://127.0.0.1:3002 suite/pages_grafana_$v.json suite/selectors_grafana_$v.json harvest_$ps.json 2>&1 | grep -c 'suite locators' | sed 's/^/suite pages: /'
 ./heal_set.sh $ps http://127.0.0.1:3002; echo SUITEDONE $ps
done; docker rm -f sA sB >/dev/null 2>&1; echo SUITEALLDONE
