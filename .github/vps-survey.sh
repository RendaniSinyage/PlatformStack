#!/usr/bin/env bash
set +e
echo "== FC-NET2"
c=rokct-sticks-engine
sudo docker inspect -f '{{.State.StartedAt}}' $c
sudo docker exec $c sh -c 'ls -l /dev/net/tun; ip tuntap add dev fctest mode tap user 199999; echo tuntap=$?; ip link del fctest 2>/dev/null'
sudo docker logs --since 30m $c 2>&1 | grep -ciE "set up the job's network"
sudo docker logs $c 2>&1 | grep -iE "firecracker|VM network" | tail -3
