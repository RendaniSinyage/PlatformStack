#!/bin/bash
docker exec sticks-engine-postgres-1 sh -c 'pg_dump -U postgres -d sticks_shared --data-only 2>/dev/null | grep -n "9b46ca6d9354" | cut -c1-300 | head -10'
docker exec sticks-engine-postgres-1 sh -c 'pg_dump -U postgres -d sticks_shared --data-only 2>/dev/null | grep -B2 -m3 "9b46ca6d9354" | grep "^COPY" | head'
docker logs --since 30m rokct-sticks-engine 2>&1 | grep -E "ENOTFOUND" | head -1 | grep -oE "(url|host|baseUrl|stack)[^ ]*=[^ ]{0,300}" | head
