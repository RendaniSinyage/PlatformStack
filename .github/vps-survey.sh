#!/usr/bin/env bash
set +e
echo "== FC-CHECK2"
c=rokct-sticks-engine
sudo docker inspect -f '{{.State.StartedAt}} {{.Config.Image}}' $c
sudo docker logs $c 2>&1 | grep -iE "firecracker|probe|Stick jobs" | tail -5
sudo docker exec $c cat /sbin/sticks-init 2>/dev/null | head -1
sudo docker exec $c sh -c 'debugfs -R "ls /mnt" /opt/sticks-vm/rootfs.ext4 2>&1 | tail -2'
