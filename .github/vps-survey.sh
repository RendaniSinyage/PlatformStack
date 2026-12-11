#!/usr/bin/env bash
set +e
A=$(docker ps --format '{{.Names}}' | grep -E "^platform-app-[0-9]+$" | head -1); echo $A
docker exec $A env | grep -E "^(STICKS_PULSAR|HUB_COMPANY|STICKS_ENGINE_URL|STICKS_TENANT)" | sed 's/=.*SECRET.*/=***/'
docker inspect $A --format '{{.Config.Image}} {{.Image}} {{.Created}}'
docker logs $A 2>&1 | grep -iE "regist|company|hub_company|error|traceback" | tail -15
