#!/usr/bin/env bash
set +e
sudo docker ps --format '{{.Names}} {{.Status}} {{.CreatedAt}}' | grep sticks-engine
sudo docker inspect rokct-sticks-engine --format '{{.Image}} {{index .Config.Labels "org.opencontainers.image.revision"}} {{range .Config.Env}}{{if or (eq (slice . 0 4) "STIC") false}}{{end}}{{end}}'
sudo docker exec rokct-sticks-engine sh -c 'env | grep -iE "SERVER_REF|REVISION|COMMIT" | cut -c1-80'
sudo docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -c "SELECT stick_id, pulsar_user, updated_at FROM sticks_pulsar_tokens"
sudo docker logs --since 2h rokct-sticks-engine 2>&1 | grep -iE "stick.account|stick-account|pulsar account" | tail -10 | cut -c1-300
sudo docker exec rokct-sticks-engine sh -c 'curl -s -m 10 -H "Authorization: Bearer $(cat /data/secrets/engine_secret)" "http://127.0.0.1:${PORT:-3100}/internal/company?tenant=hub" -w " %{http_code}"' | cut -c1-300
