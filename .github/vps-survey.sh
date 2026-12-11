#!/usr/bin/env bash
set +e
A=$(docker ps --format '{{.Names}}' | grep -E "^platform-app-[0-9]+$" | head -1)
docker exec $A sh -c 'echo PP=$PYTHONPATH; ls /opt/pulsar /opt/pulsar/apps 2>&1 | head; which ign; head -3 $(which ign)'
docker exec $A sh -c 'cd /tmp; ign --help 2>&1 | head -3; find / -name install_v16.py -path "*erp*" 2>/dev/null | head -3'
