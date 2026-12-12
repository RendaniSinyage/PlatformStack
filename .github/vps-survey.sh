#!/usr/bin/env bash
set +e
echo "== FC-CHECK3"
c=rokct-sticks-engine
sudo docker inspect -f '{{.State.StartedAt}}' $c
sudo docker logs $c 2>&1 | grep -iE "firecracker|probe" | tail -4
