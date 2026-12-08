#!/bin/bash
Q(){ docker exec platform-db-1 sh -c "psql -U \${POSTGRES_USER:-postgres} -d p_platform_usesticks_com_a96ced1e -Atc \"$1\"" 2>&1; }
Q "select table_name from information_schema.tables where table_name ilike '%user%' or table_name ilike '%doc%store%' or table_name like 'pulsar%' limit 20"
Q "select name, creation, enabled, user_type from \\\"tabUser\\\" order by creation limit 10"
