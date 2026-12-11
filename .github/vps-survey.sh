#!/usr/bin/env bash
set +e
A=$(docker ps --format '{{.Names}}' | grep -E "^platform-app-[0-9]+$" | head -1)
docker logs $A 2>&1 | grep -vE "GET /api/method/(ping|status)" | head -60 | cut -c1-300
docker exec $A sh -c 'ls -la /srv/pulsar/logs; tail -20 /srv/pulsar/logs/* 2>/dev/null | grep -iE "regist|company|error|Trace" | tail -20 | cut -c1-300'
