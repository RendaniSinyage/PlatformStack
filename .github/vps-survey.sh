#!/bin/bash
Q="docker exec sticks-engine-postgres-1 psql -U postgres -d sticks_shared -Atc"
$Q "select column_name from information_schema.columns where table_name='runs'" | tr '\n' ' '; echo
$Q "select * from runs where \"botId\"=(select id from bots where \"spawnKey\"='sticks-hub-lead') order by \"createdAt\"" | cut -c1-600
