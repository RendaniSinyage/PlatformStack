#!/bin/bash
Q(){ docker exec platform-db-1 sh -c "psql -U \${POSTGRES_USER:-postgres} -d p_platform_usesticks_com_a96ced1e -Atc \"$1\"" 2>&1; }
Q "select table_name from information_schema.tables where table_name in ('tabEmail Account','tabCommunication','tabUnhandled Email','tabIMAP Folder','tabError Snapshot','tabScheduled Job Log')"
Q "select count(*) from information_schema.tables where table_name like 'tab%'"
docker exec platform-app-worker-1 sh -c 'sed -n 220,230p /opt/pulsar/framework/pulsar/email_receive.py'
