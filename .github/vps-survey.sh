#!/usr/bin/env bash
set +e
echo gw400: $(docker logs --since 2h sticks-engine-model-gateway-1 2>&1 | grep -c '" 400 ')
docker logs --since 2h sticks-engine-model-gateway-1 2>&1 | grep '" 400 ' | grep -v python | tail -5 | cut -c1-200
echo engine-temp: $(docker logs --since 2h rokct-sticks-engine 2>&1 | grep -ci "temperature")
docker logs --since 2h rokct-sticks-engine 2>&1 | grep -i "temperature" | tail -3 | cut -c1-300
