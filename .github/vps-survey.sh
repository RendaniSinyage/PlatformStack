#!/bin/bash
DB=p_platform_usesticks_com_a96ced1e
docker exec platform-db-1 psql -U postgres -d $DB -Atc "select column_name from information_schema.columns where table_name='tabPulsar Document'" | tr '\n' ' '; echo
docker exec platform-db-1 psql -U postgres -d $DB -Atc "select doctype, count(*) from \"tabPulsar Document\" where doctype ilike '%mail%' or doctype ilike '%error%' group by 1"
docker exec platform-db-1 psql -U postgres -d $DB -Atc "select name, regexp_replace(left(data::text,700),'[A-Za-z0-9._%+-]+@','***@','g') from \"tabPulsar Document\" where doctype='Email Queue' order by name desc limit 4"
echo "--- hub-mail mainlog"
M=platform-hub-mail-1
docker exec $M sh -c 'tail -n 60 /var/log/exim4/mainlog 2>/dev/null || ls /var/log' | sed -E 's/[A-Za-z0-9._%+-]+@/***@/g'
docker exec $M sh -c 'exim -bpc 2>/dev/null; exim -bp 2>/dev/null | head -20' | sed -E 's/[A-Za-z0-9._%+-]+@/***@/g'
