#!/usr/bin/env bash
set +e
A=$(docker ps --format '{{.Names}}' | grep -E "^platform-app-[0-9]+$" | head -1)
docker exec -e PYTHONPATH=/opt/pulsar/framework $A python3 -c '
import os
from pulsar.ignition import pulsar_site
from pulsar.ignition.layout import Layout
url=pulsar_site.site_db_url(Layout("/srv/pulsar"), os.environ["PULSAR_SITE"])
d,reg=pulsar_site._registry(url, pulsar_site.db.connect)
rows=[r for r in reg.store.rows_of("Error Log") if "brain" in str(r.get("method",""))+str(r.get("error",""))]
for r in rows[-5:]: print(r.get("creation"), str(r.get("method"))[:80], str(r.get("error"))[:300].replace("\n"," | "))
d.close()
' 2>&1 | tail -8
