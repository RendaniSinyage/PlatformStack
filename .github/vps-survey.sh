#!/usr/bin/env bash
set +e
A=$(docker ps --format '{{.Names}}' | grep -E "^platform-app-[0-9]+$" | head -1)
docker exec -e PYTHONPATH=/opt/pulsar/framework:/opt/pulsar/sdk/pay/erp/pulsar/src $A python3 -c '
import os
from pulsar.ignition import pulsar_site
from pulsar.ignition.layout import Layout
from pulsar import hub_company_v16 as h
print(h.wizard_args(os.environ, __import__("datetime").date.today()))
url=pulsar_site.site_db_url(Layout("/srv/pulsar"), os.environ["PULSAR_SITE"])
d,reg=pulsar_site._registry(url, pulsar_site.db.connect)
print("get:", reg.store.get("Company", os.environ["HUB_COMPANY_NAME"]))
print("rows:", len(list(reg.store.rows_of("Company"))))
d.close()
' 2>&1 | tail -8 | cut -c1-400
