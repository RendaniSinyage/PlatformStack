#!/bin/bash
docker logs platform-app-1 2>&1 | grep -B2 -A25 'Traceback' | grep -viE 'password|secret|token' | tail -40
