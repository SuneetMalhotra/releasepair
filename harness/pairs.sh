#!/usr/bin/env bash
# usage: pairs.sh up <pair> | down ; starts release A on :3001 and release B on :3002
G="-e GF_AUTH_ANONYMOUS_ENABLED=true -e GF_AUTH_ANONYMOUS_ORG_ROLE=Admin -e GF_ANALYTICS_REPORTING_ENABLED=false -e GF_ANALYTICS_CHECK_FOR_UPDATES=false"
set -- "$1" "$2" "$3"; P2="$2"; P3="$3"
GT="-e GITEA__security__INSTALL_LOCK=true -e GITEA__database__DB_TYPE=sqlite3 -e GITEA__server__ROOT_URL=http://127.0.0.1:PORT/"
docker rm -f sA sB >/dev/null 2>&1
[ "$1" = down ] && exit 0
case $P2 in
 grafana_10.4.10_11.3.0) docker run -d --name sA -p 127.0.0.1:3001:3000 $G grafana/grafana-oss:10.4.10; docker run -d --name sB -p 127.0.0.1:3002:3000 $G grafana/grafana-oss:11.3.0;;
 grafana_11.2.0_11.3.0) docker run -d --name sA -p 127.0.0.1:3001:3000 $G grafana/grafana-oss:11.2.0; docker run -d --name sB -p 127.0.0.1:3002:3000 $G grafana/grafana-oss:11.3.0;;
 prometheus_2.53.0_3.0.0) docker run -d --name sA -p 127.0.0.1:3001:9090 prom/prometheus:v2.53.0; docker run -d --name sB -p 127.0.0.1:3002:9090 prom/prometheus:v3.0.0;;
 gitea_1.20.6_1.22.3) docker run -d --name sA -p 127.0.0.1:3001:3000 ${GT/PORT/3001} gitea/gitea:1.20.6; docker run -d --name sB -p 127.0.0.1:3002:3000 ${GT/PORT/3002} gitea/gitea:1.22.3;;
 jaeger_1.50_1.62.0) docker run -d --name sA -p 127.0.0.1:3001:16686 jaegertracing/all-in-one:1.50; docker run -d --name sB -p 127.0.0.1:3002:16686 jaegertracing/all-in-one:1.62.0;;
 nodered_3.1.0_4.0.5) docker run -d --name sA -p 127.0.0.1:3001:1880 nodered/node-red:3.1.0; docker run -d --name sB -p 127.0.0.1:3002:1880 nodered/node-red:4.0.5;;
 phpmyadmin_5.1.3_5.2.1) docker rm -f sdb >/dev/null 2>&1; docker network create rp >/dev/null 2>&1; docker run -d --name sdb --network rp -e MARIADB_ROOT_PASSWORD=testroot mariadb:10.11; sleep 20; for x in "sA 3001 5.1.3" "sB 3002 5.2.1"; do set -- $x; docker run -d --name $1 --network rp -p 127.0.0.1:$2:80 -e PMA_HOST=sdb -e PMA_USER=root -e PMA_PASSWORD=testroot phpmyadmin:$3; done;;
 swaggerui_4.15.5_5.17.14) docker run -d --name sA -p 127.0.0.1:3001:8080 swaggerapi/swagger-ui:v4.15.5; docker run -d --name sB -p 127.0.0.1:3002:8080 swaggerapi/swagger-ui:v5.17.14;;
 mailpit_1.12.0_1.21.0) docker run -d --name sA -p 127.0.0.1:3001:8025 axllent/mailpit:v1.12.0; docker run -d --name sB -p 127.0.0.1:3002:8025 axllent/mailpit:v1.21.0;;
esac >/dev/null
sleep ${P3:-30}
