#!/bin/bash
A=$(docker ps --format "{{.Names}}" | grep -E "^platform-app-[0-9]+$" | head -1); echo app=$A
docker exec $A sh -c 'echo T=$STICKS_TENANT S=$STICKS_TENANT_SITE U=$STICKS_ENGINE_URL F=$STICKS_ENGINE_SECRET_FILE L=$STICKS_PULSAR_LISTEN; [ -s "$STICKS_ENGINE_SECRET_FILE" ] && echo secret-ok'
docker logs $A 2>&1 | grep -iE "regist|engine" | tail -8
docker logs --since 20m rokct-sticks-engine 2>&1 | grep -iE "tenant|pulsar/sign-in|unauthor" | tail -10
