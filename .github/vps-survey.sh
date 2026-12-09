#!/bin/bash
M=platform-hub-mail-1
docker exec $M sh -c 'grep -v "80.94.92.183" /var/log/exim4/mainlog | tail -n 25; exim -bp | head' | sed -E 's/[A-Za-z0-9._%+-]+@gmail\.com/***@gmail.com/g'
docker exec $M sh -c 'tail -n 10 /var/log/exim4/rejectlog 2>/dev/null; tail -n 10 /var/log/exim4/paniclog 2>/dev/null' | sed -E 's/[A-Za-z0-9._%+-]+@gmail\.com/***@gmail.com/g'
docker logs --since 20m platform-app-1 2>&1 | grep -iE "smtp|mail|link_workspace|error" | tail -15 | sed -E 's/[A-Za-z0-9._%+-]+@gmail\.com/***@gmail.com/g'
