#!/bin/bash
M=platform-hub-mail-1
docker exec $M sh -c 'cut -d: -f1 /etc/exim4/passwd; ls -l /etc/exim4/passwd; echo "env user=$SMTP_AUTH_USER passlen=${#SMTP_AUTH_PASS}"'
docker exec platform-app-1 sh -c 'echo "app user=$IGNITION_SMTP_USER passlen=${#IGNITION_SMTP_PASSWORD}"'
docker exec $M sh -c 'H=$(grep "^$SMTP_AUTH_USER:" /etc/exim4/passwd | cut -d: -f2); S=$(echo "$H" | cut -d\$ -f3); N=$(printf "%s" "$SMTP_AUTH_PASS" | openssl passwd -6 -salt "$S" -stdin); [ "$N" = "$H" ] && echo hash-matches-env || echo hash-differs'
docker exec $M su -s /bin/sh Debian-exim -c "head -c1 /etc/exim4/passwd >/dev/null && echo exim-reads-passwd"
