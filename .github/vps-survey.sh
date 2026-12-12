#!/usr/bin/env bash
set +e
for c in $(sudo docker ps --format '{{.Names}}'); do echo "$c $(sudo docker inspect -f '{{.HostConfig.LogConfig.Type}}' $c) $(sudo docker inspect -f '{{.State.StartedAt}}' $c)"; done
sudo journalctl CONTAINER_NAME=rokct-sticks-engine -n 2 --no-pager | cut -c1-150
