#!/usr/bin/env bash
set +e
H=platform-db-1; HU=$(sudo docker exec $H sh -c 'echo $POSTGRES_USER'); HD=p_platform_usesticks_com_a96ced1e
hq(){ sudo docker exec $H psql -U "$HU" -d $HD -c "$1" 2>&1 | cut -c1-300; }
hq "SELECT table_schema, table_name FROM information_schema.tables WHERE table_schema NOT IN ('pg_catalog','information_schema') AND (table_name ILIKE '%perm%' OR table_name ILIKE '%compan%' OR table_name ILIKE '%doc%') LIMIT 30"
hq "SELECT count(*) FROM information_schema.tables WHERE table_schema NOT IN ('pg_catalog','information_schema')"
