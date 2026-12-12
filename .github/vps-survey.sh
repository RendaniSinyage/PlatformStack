#!/usr/bin/env bash
set +e
sudo docker exec rokct-sticks-engine sh -c 'curl -sS -m 10 -X POST -H "Authorization: Bearer $(cat /data/secrets/engine_secret)" http://127.0.0.1:${PORT:-3100}/internal/resume -o /dev/null -w "resume %{http_code}"'
echo
sudo docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -c "SELECT * FROM sticks_drain"
curl -s -m 10 -X POST -H "content-type: application/json" -d "{}" https://platform.usesticks.com/sticks-engine/rpc/me -w " %{http_code}\n" | cut -c1-200
