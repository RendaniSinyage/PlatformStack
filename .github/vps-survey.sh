#!/bin/bash
docker logs --since 45m rokct-sticks-engine 2>&1 | grep -iE "internal/tenants|internal/pulsar" | grep -oE "http.method=[A-Z]+ http.route=[^ ]+ http.status=[0-9]+" | sort | uniq -c
