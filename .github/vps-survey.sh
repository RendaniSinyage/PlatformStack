#!/usr/bin/env bash
set +e
E=rokct-sticks-engine
echo "started: $(sudo docker inspect -f '{{.State.StartedAt}} {{.Config.Image}}' $E)"
sudo docker inspect -f '{{index .Config.Labels "org.opencontainers.image.revision"}}' $E
S=$(sudo docker inspect -f '{{.State.StartedAt}}' $E | cut -c1-19 | tr T ' ')
echo "== errors since start"; sudo journalctl CONTAINER_NAME=$E --since "$S" -o cat | grep -E '"level":"?(error|50)|ERROR' | grep -v runAsTenant | cut -c1-300 | tail -10
echo "== noticed/tender requests"; sudo journalctl CONTAINER_NAME=$E --since "$S" -o cat | grep -iE 'notic|tender' | cut -c1-260 | tail -15
echo "== hub ping"; curl -s -o /dev/null -w '%{http_code}\n' https://platform.usesticks.com/api/method/ping
echo "== engine health"; curl -s -o /dev/null -w '%{http_code}\n' https://platform.usesticks.com/sticks-engine/health
echo "== hub sign-in errors since start"; sudo journalctl --since "$S" -o cat CONTAINER_NAME=rokct-ingress | grep -E 'login|signin|sign-in|auth' | awk '{print $9, $7}' | sort | uniq -c | sort -rn | head -8
