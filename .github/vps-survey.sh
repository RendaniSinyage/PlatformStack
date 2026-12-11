#!/usr/bin/env bash
set +e
A=$(docker ps --format '{{.Names}}' | grep -E "^platform-app-[0-9]+$" | head -1)
docker exec $A sh -c 'for p in /proc/[0-9]*; do tr "\0" "\n" < $p/environ 2>/dev/null | grep -qE "^STICKS_ENGINE_URL" && { echo pid ${p#/proc/}; tr "\0" "\n" < $p/environ | grep -E "^STICKS_(ENGINE_URL|PULSAR_LISTEN)"; break; }; done; ls -la /sticks-engine/secrets 2>&1 | head -3; id'
docker exec $A grep -n "hub_company" /opt/pulsar/framework/pulsar/ignition/pulsar_site.py /opt/pulsar/framework/pulsar/ignition/runner.py
docker exec $A python3 -c "import pulsar_erp.setup.install_v16 as m; print('erp ok')" 2>&1 | tail -1
docker exec platform-db-1 psql -U postgres -d p_platform_usesticks_com_a96ced1e -Atc 'select count(*) from "tabCompany"; select name from "tabFiscal Year"' 2>&1 | head
