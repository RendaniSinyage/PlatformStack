#!/bin/bash
DB=p_platform_usesticks_com_a96ced1e
docker exec platform-db-1 psql -U postgres -d $DB -Atc "\d \"tabPulsar Document\"" | head -20
docker exec platform-db-1 psql -U postgres -d $DB -Atc "select doctype,count(*) from \"tabPulsar Document\" where doctype ilike '%session%' group by 1"
