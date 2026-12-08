#!/bin/bash
Q(){ docker exec platform-db-1 sh -c "psql -U \${POSTGRES_USER:-postgres} -d p_platform_usesticks_com_a96ced1e -Atc \"$1\"" 2>&1; }
for t in "tabError Log" "tabAPI Error Log" "tabTenant Error Log"; do echo "== $t"; Q "select count(*), max(creation) from \\\"$t\\\"" ; done
echo "== Error Log cols"; Q "select column_name from information_schema.columns where table_name='tabError Log'" | tr '\n' ' '
echo; echo "== Error Log by method"; Q "select method, count(*), max(creation) from \\\"tabError Log\\\" group by 1 order by 2 desc limit 10"
echo "== latest email error"; Q "select left(error,1500) from \\\"tabError Log\\\" where error ilike '%receive_accounts%' or method ilike '%receive%' order by creation desc limit 1" | grep -viE 'password|secret|token'
