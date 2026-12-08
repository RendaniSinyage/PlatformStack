#!/bin/bash
Q(){ docker exec platform-db-1 sh -c "psql -U \${POSTGRES_USER:-postgres} -d p_platform_usesticks_com_a96ced1e -Atc \"$1\"" 2>&1; }
Q "select data::json->>'email' is not null and data::json->>'email'<>'', length(coalesce(data::json->>'email','')) from \\\"tabPulsar Document\\\" where doctype='User' and name='Administrator'"
