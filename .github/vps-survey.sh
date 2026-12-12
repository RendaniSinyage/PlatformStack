#!/usr/bin/env bash
set +e
echo "== FC-CHECK"
c=rokct-sticks-engine
sudo docker inspect -f '{{.State.StartedAt}} {{.State.Status}}' $c
sudo docker logs $c 2>&1 | grep -iE "firecracker|microvm|kvm|VM files|sandbox helper|probe|Stick jobs" | tail -20
sudo docker exec $c sh -c 'ls -l /dev/kvm /opt/sticks-vm; ls /run/sticks/vm 2>&1 | head'
