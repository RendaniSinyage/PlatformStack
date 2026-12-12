#!/usr/bin/env bash
set +e
sudo docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -c "SELECT * FROM sticks_drain"
sudo docker ps --format '{{.Names}} {{.Image}} {{.Status}}' | grep -E "engine|app-"
curl -s -m 10 -X POST -H "content-type: application/json" -d "{}" https://platform.usesticks.com/sticks-engine/rpc/me -w " %{http_code}\n" | cut -c1-200
