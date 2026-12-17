# Container images and digests

Index digests resolved with `docker buildx imagetools inspect` (first on 2026-12-16). Tags such as `27-apache`, `6.2`,
`3.11-management`, `version-v24.10` and `mariadb:10.11` move over time; the digest is what was current when resolved.
The original runs of the first 17 pairs (15 Dec 2026, on another machine) did not record digests.

| image | digest |
|---|---|
| `grafana/grafana-oss:9.5.21` | `sha256:681dc3261b0a8050809733e04d76f10300b91a1400cea17abe102b2cdef36b6d` |
| `grafana/grafana-oss:10.4.10` | `sha256:e9b5417327531e1ea588bd617bb1bc3c724fa4de7fac0d96893a887fe5a478ad` |
| `grafana/grafana-oss:11.2.0` | `sha256:408afb9726de5122b00a2576763a8a57a3c86d5b0eff5305bc994ceb3eb96c3f` |
| `grafana/grafana-oss:11.3.0` | `sha256:a0f881232a6fb71a0554a47d0fe2203b6888fe77f4cefb7ea62bed7eb54e13c3` |
| `prom/prometheus:v2.53.0` | `sha256:075b1ba2c4ebb04bc3a6ab86c06ec8d8099f8fda1c96ef6d104d9bb1def1d8bc` |
| `prom/prometheus:v3.0.0` | `sha256:3b9b2a15d376334da8c286d995777d3b9315aa666d2311170ada6059a517b74f` |
| `gitea/gitea:1.19.4` | `sha256:bca3994c102089aeb8d6bacd30d2b4f7056853fe9fb8d709bc81a103079b4f60` |
| `gitea/gitea:1.20.6` | `sha256:fd4b4cbfb1b1e0080e41580da42a5d4e6fff58467d012f14e4ffaa81944e2d8b` |
| `gitea/gitea:1.22.3` | `sha256:76f516a1a8c27e8f8e9773639bf337c0176547a2d42a80843e3f2536787341c6` |
| `jaegertracing/all-in-one:1.50` | `sha256:d589499a01e1e2f9d302db8e210af09688076fd8a93278fa024824a755c1a0f1` |
| `jaegertracing/all-in-one:1.62.0` | `sha256:836e9b69c88afbedf7683ea7162e179de63b1f981662e83f5ebb68badadc710f` |
| `nodered/node-red:3.1.0` | `sha256:0e3b590064a6bb32996aaa4ca63f0c17e63c877cc5219de501820e6457a616f1` |
| `nodered/node-red:4.0.5` | `sha256:4053e9a39c64ddcf384d0eef616f6d33207a812cdb659dcc852ff7240e9f79fb` |
| `phpmyadmin:5.1.3` | `sha256:cfeae858a1689af32024fa5f797bfeb6eadb79a94fed71aa90265788224b7303` |
| `phpmyadmin:5.2.1` | `sha256:6e75aa8f767c5c9b7f3859e7f3006ad669739159d4e312e7570b66082da7f949` |
| `mariadb:10.11` | `sha256:c337adf7a93246ddfda55015e45c8c7a0c7cb04674e4fcde7f8c471dd4f1cf71` |
| `swaggerapi/swagger-ui:v4.15.5` | `sha256:11b20aebb92c1fab627e1dd967b81cc10b9960ed918deaf37bf3b3252b4731ee` |
| `swaggerapi/swagger-ui:v5.17.14` | `sha256:cb968cc70260c6027b44f227d054a0f12381736e9ab628ef6b6070a19fdf2172` |
| `axllent/mailpit:v1.12.0` | `sha256:e12a63aadfc4c8fdc4c6e2d221e03d9a6ccc0a73dd8688b6b1f07e47b500d99a` |
| `axllent/mailpit:v1.21.0` | `sha256:4d0fba94d7410f80317c0736185b6f3a966f227d078975768a2984289e072f02` |
| `jenkins/jenkins:2.387.3-lts` | `sha256:2f47c4f27526dcf8c76b269ff1b98d78df47d7c5370ea133fe371f156abf0f59` |
| `jenkins/jenkins:2.462.3-lts` | `sha256:429647d4688daa3ca2520fb771a391bae8efa1e4def824b32345f13dde223227` |
| `kanboard/kanboard:v1.2.30` | `sha256:383d71b5c400ca485335a8443397d2be68821ae456bd5a95d61cb054904462a0` |
| `kanboard/kanboard:v1.2.40` | `sha256:b64239d46ef72650438b8895960bcbd751fe1cf9a702134ca96a19829cb82cdf` |
| `sissbruecker/linkding:1.22.0` | `sha256:053ca707dd6e8fa2d8b6957ba25b53b547958696cb3c3b35b75315421ffc4059` |
| `sissbruecker/linkding:1.36.0` | `sha256:6e2cfd1c32dae78ff6d0fd3000562556f123502d4b79f4e3e53b4b0592022edd` |
| `rabbitmq:3.11-management` | `sha256:c3f70098e01df3b350c268a1bb7ffcff1158b94643c2063f54c879babf4bbe01` |
| `rabbitmq:3.13-management` | `sha256:e582c0bc7766f3342496d8485efb5a1df782b5ce3886ad017e2eaae442311f69` |
| `gotify/server:2.2.0` | `sha256:28c2446e6e7964ba20d124e928f8860993bee75769dd1176830573f529d82277` |
| `gotify/server:2.5.0` | `sha256:87761c6884bab9169699111bc542c0d29ae785247e2129ac9b3a07e54b686281` |
| `wallabag/wallabag:2.5.4` | `sha256:0d6602bbca0b0393f04f491788031e43b075e57b3eaec1873b17a136b662edaa` |
| `wallabag/wallabag:2.6.9` | `sha256:d482b139bab164afef0e8bbfbeb7c55cd3e10e848b95d7d167e4ffcbc847f4b9` |
| `nextcloud:27-apache` | `sha256:cbbe16adf3df9246c49d1faade9788b6c792d64b09a76c3372ee2b49294ac6a7` |
| `nextcloud:29-apache` | `sha256:a7fbfcd4759bdd19b8fb8b1044b47ee3a9471d2e2c8bc68d56a2e671f86cebd2` |
| `wordpress:6.2` | `sha256:373109fbf6b52ad23de508ed87ff4a669b8a21158cba2791c7db00841db231fb` |
| `wordpress:6.6` | `sha256:c30c1376b4d2c9d1e2328c2ee6149d133104d65873a98cbc6adc743a2964c4ba` |
| `redmine:5.0.5` | `sha256:1c9e2f6e963f1d21049ef5388f1359077c529d69a3422a8fc9fe5b371bc6a4e6` |
| `redmine:6.0.1` | `sha256:d59578dc62538c113beb983cf79eb0857715f84c5ede4e60f14ae90a0d66f05b` |
| `quay.io/keycloak/keycloak:22.0.5` | `sha256:bfa8852e52c279f0857fe8da239c0ad6bbd2cc07793a28a6770f7e24c1e25444` |
| `quay.io/keycloak/keycloak:26.0.5` | `sha256:089b5898cb0ba151224c83aef3806538582880029eb5ea71c2afd00b627d4907` |
| `lscr.io/linuxserver/bookstack:version-v23.10.4` | `sha256:f8f3190102192a1df2dd6cc8cbd8322c3353a852977713db399c04a71e08b7b1` |
| `lscr.io/linuxserver/bookstack:version-v24.10` | `sha256:35c90e58fdb4504541e4ebd1026f010af48db40e903301c75959ed9c51262301` |
| `ghost:5.59.0` | `sha256:9ccf9d1d838a5d0e47ea4645070586ea052efbbebf579840f654e0179797c95d` |
| `ghost:5.105.0` | `sha256:252085c0740de900c66fcd5c627f76e4ae2d6b7eb54a08324d9589f91008f772` |
| `metabase/metabase:v0.47.0` | `sha256:c8639a60e458adf72a2b06688ab7c805af1ab284f9bc129a231714d31611a331` |
| `metabase/metabase:v0.51.1` | `sha256:116cd9da3b6ff686bbb24de32ff7e40ff76e7b7bcf7f9e7de3dc0885c2ba3900` |
| `healenium/hlm-backend:4.0.0` | `sha256:d33c1cc8e56e4d1b2972ae52891897c6965852637e3aa26c988e900fa1fd41ce` |
| `healenium/hlm-selector-imitator:1.6` | `sha256:e7a776ca45bda55e21ff9b5dbf5e10b8c8ff708419cb35faa8e492ca1fbe173d` |
| `postgres:15.5-alpine` | `sha256:934be6ae0a5bce0f607a5edc437e6bd606c074e595c28d4897845d6502823104` |
