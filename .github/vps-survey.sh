#!/bin/bash
docker ps -a --format '{{.Names}}|{{.Status}}|{{.Image}}' | sort
docker network inspect rokct_tenants --format '{{range .Containers}}{{.Name}} {{end}}'
