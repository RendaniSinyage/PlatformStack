#!/usr/bin/env bash
set +e
sudo docker logs rokct-sticks-engine 2>&1 | grep "threads/get failed" | tail -1 | grep -oE "validation.issues=.*" | cut -c1-600
