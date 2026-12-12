#!/usr/bin/env bash
set +e
H=platform-db-1; HU=$(sudo docker exec $H sh -c 'echo $POSTGRES_USER'); HD=p_platform_usesticks_com_a96ced1e
hq(){ sudo docker exec $H psql -U "$HU" -d $HD -c "$1" 2>&1 | sed -E 's/"(password_hash|api_secret|token)": *"[^"]*"/"\1":"***"/g' | cut -c1-400; }
hq '\d "tabPulsar Document"'
hq 'SELECT doctype, count(*) FROM "tabPulsar Document" WHERE doctype IN ('"'"'Company'"'"','"'"'User Permission'"'"','"'"'User'"'"') GROUP BY 1'
hq 'SELECT name FROM "tabPulsar Document" WHERE doctype='"'"'Company'"'"''
hq 'SELECT name, data FROM "tabPulsar Document" WHERE doctype='"'"'User Permission'"'"' LIMIT 20'
hq 'SELECT name, left(cast(data as text),250) FROM "tabPulsar Document" WHERE doctype='"'"'User'"'"' AND cast(data as text) ILIKE '"'"'%is_stick%'"'"' LIMIT 10'
