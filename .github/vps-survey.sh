#!/bin/bash
echo "== hub-mail logs"; sudo docker logs --since 90m platform-hub-mail-1 2>&1 | grep -viE "^$" | tail -25
echo "== hub-mail queue"; sudo docker exec platform-hub-mail-1 sh -c 'exim -bp 2>/dev/null | head -20 || postqueue -p | head -20'
echo "== smtp banner"; timeout 5 bash -c 'exec 3<>/dev/tcp/127.0.0.1/25; head -1 <&3'
