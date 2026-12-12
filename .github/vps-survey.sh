#!/usr/bin/env bash
set +e
c=platform-app-25
echo "== ENV"; sudo docker exec $c sh -c 'env | grep -E "ADMIN_EMAIL|ADMIN_PASSWORD" | sed -E "s/=(.).*/=\1***(set)/"'
echo "== LOG"; sudo docker logs --since 30m $c 2>&1 | grep -vE "GET /(health|assets)" | grep -iE "login|auth|session|admin|error|Traceback|exception|40[0-9]|50[0-9]" | sed -E 's/(pwd|password|token|sid)[=:"][^ &,]*/\1=***/Ig' | tail -60
echo "== ENGINE"; sudo docker logs --since 30m rokct-sticks-engine 2>&1 | grep -iE "login|sign|auth|error|40[0-9]|50[0-9]" | sed -E 's/(pwd|password|token)[=:"][^ &,]*/\1=***/Ig' | tail -30
