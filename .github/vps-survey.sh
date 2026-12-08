#!/bin/bash
echo "== engine nets"; sudo docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}} {{$v.Aliases}}; {{end}}' rokct-sticks-engine
echo "== ingress nets"; sudo docker inspect -f '{{range $k,$v := .NetworkSettings.Networks}}{{$k}}; {{end}}' rokct-ingress
echo "== ingress conf sticks"; sudo docker exec rokct-ingress sh -c 'grep -rn "sticks-engine" /etc/nginx/ | head -10'
echo "== ingress resolve"; sudo docker exec rokct-ingress sh -c 'getent hosts sticks-engine rokct-sticks-engine; wget -qO- -T5 http://sticks-engine:3100/health 2>&1 | head -c 200; echo; wget -qO- -T5 http://rokct-sticks-engine:3100/health 2>&1 | head -c 200'
echo "== engine listen"; sudo docker exec rokct-sticks-engine sh -c 'wget -qO- -T5 http://127.0.0.1:3100/health 2>&1 | head -c 200 || curl -s http://127.0.0.1:3100/health | head -c 200'
echo "== ingress err"; sudo docker logs --since 30m rokct-ingress 2>&1 | grep -i "sticks-engine" | tail -5
