#!/bin/bash
docker ps --format '{{.Names}}' | grep -iE "engine|ingress"
E=$(docker ps --format '{{.Names}}' | grep -i "sticks-engine" | grep -v gateway | head -1); echo "engine=$E"
docker logs --since 15m $E 2>&1 | grep -v "health" | tail -40 | sed -E 's/[A-Za-z0-9._%+-]+@gmail\.com/***@gmail.com/g'
I=$(docker ps --format '{{.Names}}' | grep -i ingress | head -1)
docker logs --since 10m $I 2>&1 | grep -vE "ping|/health|status" | grep -E "\" (4|5)[0-9][0-9] " | tail -30
