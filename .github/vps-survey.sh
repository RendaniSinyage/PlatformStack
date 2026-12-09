#!/bin/bash
docker logs --since 40m rokct-sticks-engine 2>&1 | grep -E " (WARN|ERROR) " | grep -v "/health" | tail -25 | sed -E 's/request.id=[^ ]+ trace.id=[^ ]+ span.id=[^ ]+//' | cut -c1-700
echo "== non-http errors"; docker logs --since 40m rokct-sticks-engine 2>&1 | grep -viE "http.request.completed" | grep -iE "error|fail|denied|refus|credit|model" | tail -20 | cut -c1-500
