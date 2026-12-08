#!/bin/bash
DB=p_platform_usesticks_com_a96ced1e
docker exec platform-db-1 psql -U postgres -d $DB -Atc "select doctype, name, (select string_agg(k || '=' || case when coalesce(v,'')='' then '<empty>' else '<set>' end, ', ') from json_each_text(data::json) as t(k,v)) from \"tabPulsar Document\" where doctype ilike '%telephony%' or doctype ilike '%porta%' limit 10"
