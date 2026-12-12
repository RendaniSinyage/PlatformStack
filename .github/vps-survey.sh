#!/usr/bin/env bash
set +e
c=platform-app-25
sudo docker exec $c sh -c 'echo "email_is_admin_usesticks: $( [ "$IGNITION_ADMIN_EMAIL" = admin@usesticks.com ] && echo yes || echo no)"; echo "pw_len ${#IGNITION_ADMIN_PASSWORD}"'
sudo docker exec $c sh -c 'grep -rn "IGNITION_ADMIN_EMAIL\|ENV_ADMIN_EMAIL" $(python3 -c "import pulsar,os;print(os.path.dirname(pulsar.__file__))") 2>/dev/null | head -20'
sudo docker exec $c sh -c 'grep -rn "def _throttle_keys\|def _blocked\|_persist" $(python3 -c "import pulsar,os;print(os.path.dirname(pulsar.__file__))")/http_api.py | head'
