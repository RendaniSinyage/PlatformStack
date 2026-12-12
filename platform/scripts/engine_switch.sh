#!/usr/bin/env bash
# Switch the shared Sticks engine to a newly pulled image without dropping work (deploy step, run from platform/).
#  1. Drain the running engine (POST /internal/drain, whole engine): routines and queued runs are held, not skipped.
#  2. Wait until it is idle (GET /internal/idle -> idle:true), at most ENGINE_DRAIN_MAX seconds (default 600);
#     after that switch anyway. The new engine's boot pass picks up held work.
#  3. Start the new image and wait for its health check.
#     The drain flag is kept in the engine database, so the new engine boots still draining: once it is healthy,
#     POST /internal/resume lets work in again (without it every app write answers 503 "moving").
#  4. If the new engine never gets healthy: put the old image back, start it again and POST /internal/resume, so
#     the server ends where it began.
# An older engine without the drain routes answers 404; the switch then goes ahead as before.
set -euo pipefail

compose=(docker compose -f docker-compose.sticks-engine.yml --env-file sticks-engine.env)
name=rokct-sticks-engine
max="${ENGINE_DRAIN_MAX:-600}"

engine_call() { # method path -> prints the body; never fails the script
  docker exec "$name" sh -c 'curl -fsS -m 10 -X "$1" -H "Authorization: Bearer $(cat /data/secrets/engine_secret)" \
    "http://127.0.0.1:${PORT:-3100}$2"' _ "$1" "$2" 2>/dev/null || true
}

wait_healthy() { # seconds -> 0 when healthy
  local end=$((SECONDS + $1)) h
  while [ $SECONDS -lt $end ]; do
    h=$(docker inspect -f '{{.State.Health.Status}}' "$name" 2>/dev/null || echo gone)
    [ "$h" = healthy ] && return 0
    sleep 3
  done
  return 1
}

old_image=$(docker inspect -f '{{.Image}}' "$name" 2>/dev/null || true)
engine_image=$("${compose[@]}" config --images | grep -m1 sticks-engine || true)
"${compose[@]}" pull

if [ -n "$old_image" ] && [ "$(docker image inspect -f '{{.Id}}' "$engine_image" 2>/dev/null)" != "$old_image" ]; then
  if [ -n "$(engine_call POST /internal/drain)" ]; then
    echo "Engine draining; waiting up to ${max}s for running work to finish"
    end=$((SECONDS + max))
    until engine_call GET /internal/idle | grep -q '"idle": *true'; do
      if [ $SECONDS -ge $end ]; then
        echo "::warning title=Engine drain::still busy after ${max}s; switching anyway (held work resumes on the new engine)"
        break
      fi
      sleep 5
    done
  else
    echo "Engine has no drain route (older pin); switching without draining"
  fi
fi

"${compose[@]}" up -d
if wait_healthy 180; then
  engine_call POST /internal/resume >/dev/null
  echo "New engine healthy and resumed"
  exit 0
fi

echo "::error title=Engine not healthy::the new engine did not become healthy; rolling back"
docker logs --tail 80 "$name" 2>&1 | tail -80 || true
if [ -n "$old_image" ] && [ -n "$engine_image" ]; then
  docker tag "$old_image" "$engine_image"
  "${compose[@]}" up -d --no-deps sticks-engine 2>/dev/null || "${compose[@]}" up -d
  if wait_healthy 180; then
    engine_call POST /internal/resume >/dev/null
    echo "Old engine restored and resumed"
  fi
fi
exit 1
