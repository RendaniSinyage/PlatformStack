#!/usr/bin/env bash
set +e
q(){ sudo docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -c "$1" 2>&1 | cut -c1-300; }
q "SELECT * FROM sticks_drain"; q "SELECT * FROM sticks_drain_sites"
grep -n "drain\|resume" /home/ubuntu/*/platform/scripts/engine_switch.sh 2>/dev/null | head; sudo find / -name engine_switch.sh -not -path "*/proc/*" 2>/dev/null | head -3
