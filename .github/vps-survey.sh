#!/bin/bash
Q(){ docker exec platform-db-1 sh -c "psql -U \${POSTGRES_USER:-postgres} -d p_platform_usesticks_com_a96ced1e -Atc \"$1\"" 2>&1; }
echo "== pulsar users"; Q "select name, data::json->>'enabled' from \\\"tabPulsar Document\\\" where doctype='Pulsar User' order by name"
echo "== User docs"; Q "select name, data::json->>'creation', data::json->>'user_type', data::json->>'enabled' from \\\"tabPulsar Document\\\" where doctype='User' order by data::json->>'creation' limit 10"
echo "== subs"; Q "select doctype, count(*) from \\\"tabPulsar Document\\\" where doctype in ('Company Subscription','Onboarding Session','Tenant') group by 1"
echo "== engine users"; docker exec sticks-engine-postgres-1 sh -c 'for d in $(psql -U postgres -Atc "select datname from pg_database where not datistemplate and datname<>\x27postgres\x27"); do echo db=$d; psql -U postgres -d $d -Atc "select email, created_at from \"user\" order by created_at limit 5" 2>&1 | head -5; done'
