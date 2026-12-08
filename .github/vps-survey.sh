#!/bin/bash
C=platform-app-worker-1
F=$(docker exec $C sh -c 'find / -path /proc -prune -o -name error_capture.py -print 2>/dev/null | grep pulsar | head -1'); echo "$F"
docker exec $C sh -c "grep -nE 'def |open\(|insert|Error Log|path|dir' $F | head -40"
docker exec $C sh -c 'grep -rl fe5f13fb102c79f40ecc8cb4c7a3c12e / --include=*.log --include=*.json --include=*.jsonl 2>/dev/null | head -3'
