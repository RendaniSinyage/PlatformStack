#!/bin/bash
DB=p_platform_usesticks_com_a96ced1e
APP=$(docker ps --format '{{.Names}}' | grep -E 'platform-app' | head -1)
echo "app=$APP"
for v in IGNITION_ADMIN_EMAIL ADMIN_EMAIL; do docker exec $APP sh -c "[ -n \"\$$v\" ] && echo $v=set domain=\${$v#*@} || echo $v=unset"; done
echo "--- email queue (last 8)"
docker exec platform-db-1 psql -U postgres -d $DB -Atc "select modified, data::json->>'status', regexp_replace(coalesce(data::json->>'recipients',data::json->>'recipient',''),'^[^@]*','***'), left(coalesce(data::json->>'error',''),300) from \"tabPulsar Document\" where doctype='Email Queue' order by modified desc limit 8"
echo "--- error log (last 5)"
docker exec platform-db-1 psql -U postgres -d $DB -Atc "select modified, left(coalesce(data::json->>'method',''),80), left(coalesce(data::json->>'error',''),400) from \"tabPulsar Document\" where doctype='Error Log' order by modified desc limit 5"
echo "--- hub-mail log"
M=$(docker ps --format '{{.Names}}' | grep -i mail | head -1); echo "mail=$M"
docker logs --since 2h $M 2>&1 | sed -E 's/[A-Za-z0-9._%+-]+@gmail\.com/***@gmail.com/g' | tail -40
echo "--- app log link_workspace"
docker logs --since 2h $APP 2>&1 | grep -iE "link_workspace|sendmail|smtp" | tail -15
