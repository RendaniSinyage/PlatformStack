#!/bin/bash
docker exec rokct-sticks-engine sh -c 'ls -la /run/sticks 2>&1; which sticks-engine-entrypoint; cat $(which sticks-engine-entrypoint) | head -60; ps aux 2>/dev/null | head; ls /opt/sticks/build 2>&1 | head'
