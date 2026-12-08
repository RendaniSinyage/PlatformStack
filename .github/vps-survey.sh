#!/bin/bash
echo "== before"; df -h / | tail -1
sudo docker image prune -f | tail -1
sudo docker builder prune -af | tail -1
echo "== after"; df -h / | tail -1
sudo docker system df
