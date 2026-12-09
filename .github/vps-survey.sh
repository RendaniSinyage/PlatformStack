#!/bin/bash
docker exec platform-db-1 psql -U postgres -d p_platform_usesticks_com_a96ced1e -Atc "select doctype, count(*) from \"tabPulsar Document\" where doctype ilike '%roadmap%' group by 1"
docker exec platform-db-1 psql -U postgres -d p_platform_usesticks_com_a96ced1e -Atc "select doctype, name, left(data::text,300) from \"tabPulsar Document\" where doctype ilike '%roadmap%' limit 3"
