#!/bin/bash
sudo docker ps -a --format '{{.Names}} {{.Status}}' | grep -E "gravity|hub-mail|ingress|engine"
timeout 5 bash -c 'exec 3<>/dev/tcp/127.0.0.1/25; head -1 <&3'
df -h / | tail -1
