#!/usr/bin/env bash
set +e
echo "== FC-NET"
c=rokct-sticks-engine
sudo docker exec $c sh -c 'ls -l /dev/net/tun; ip tuntap add dev fctest mode tap user 199999; echo tuntap=$?; ip link del fctest 2>/dev/null; which ip iptables; capsh --print 2>/dev/null | head -2'
sudo docker logs $c 2>&1 | grep -iE "network|firecracker" | tail -5
