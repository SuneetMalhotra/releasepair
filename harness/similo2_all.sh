#!/usr/bin/env bash
# Run the Similo authors' own code (similo2/) on the broken locators of every pair that has breaks.
# Starts each pair again, signs in where needed, writes raw/<pair>_similo2.json. Does not touch other raw files.
. "$(dirname "$0")/env.sh"; cd "$ROOT"; export SIMILO2_WINDOW=1280,1043
for p in grafana_9.5.21_11.3.0 grafana_10.4.10_11.3.0 grafana_11.2.0_11.3.0 prometheus_2.53.0_3.0.0 phpmyadmin_5.1.3_5.2.1; do
 if [ $p = grafana_9.5.21_11.3.0 ]; then docker rm -f sA sB >/dev/null 2>&1; G="-e GF_AUTH_ANONYMOUS_ENABLED=true -e GF_AUTH_ANONYMOUS_ORG_ROLE=Admin -e GF_ANALYTICS_REPORTING_ENABLED=false -e GF_ANALYTICS_CHECK_FOR_UPDATES=false"; docker run -d --name sA -p 127.0.0.1:3001:3000 $G grafana/grafana-oss:9.5.21 >/dev/null; docker run -d --name sB -p 127.0.0.1:3002:3000 $G grafana/grafana-oss:11.3.0 >/dev/null; sleep 40; sc=scenarios_real.json; else ./pairs.sh up $p 40; sc=scenarios_$p.json; fi
 timeout 3600 similo2/run.sh $sc http://127.0.0.1:3001 http://127.0.0.1:3002 raw/${p}_similo2.json 2>&1 | grep "^SIM2" | awk '{print $3}' | sort | uniq -c | tr '\n' ' '; echo "SIM2DONE $p"
done; ./pairs.sh down; docker rm -f sdb >/dev/null 2>&1
ONLY_SIMILO2=1 ./gitea_auth.sh 1.20.6 1.22.3 2>&1 | tail -3
ONLY_SIMILO2=1 ./gitea_auth.sh 1.19.4 1.22.3 2>&1 | tail -3
for a in "$@"; do ONLY_SIMILO2=1 ./more_apps.sh $a 2>&1 | grep -E "up:|SIMILO2|PAIRDONE"; done
echo SIM2ALLDONE
