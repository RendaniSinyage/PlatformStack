#!/usr/bin/env bash
set +e
c=platform-app-25
sudo docker exec -w /opt/pulsar/framework $c python3 - <<'PY' 2>&1 | tail -20
import os
from pulsar.ignition import pulsar_api
try:
    a = pulsar_api.make_auth(dict(os.environ))
    print("persist", a._persist())
    r = a.authenticate(os.environ["IGNITION_ADMIN_EMAIL"], os.environ["IGNITION_ADMIN_PASSWORD"], addr="9.9.9.9")
    print("ENV CREDS LOGIN OK", type(r).__name__)
except Exception as e:
    print("ERR", type(e).__name__, getattr(e,"status",""), str(e)[:200])
PY
sudo docker exec $c sh -c 'env | grep -E "^STICKS_(TENANT|TENANT_SITE|ENGINE_URL)=" | sed -E "s/=(.{0,40}).*/=\1/"'
