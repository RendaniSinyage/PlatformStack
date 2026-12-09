#!/bin/bash
M=platform-hub-mail-1
docker exec $M sh -c 'grep -q "extract{2}" /etc/exim4/conf.d/auth/10_server_auth && sed -i "s/extract{2}{:}{\${lookup/extract{1}{:}{\${lookup/" /etc/exim4/conf.d/auth/10_server_auth; grep -c "extract{1}" /etc/exim4/conf.d/auth/10_server_auth; update-exim4.conf && kill -HUP 1 && echo reloaded'
sleep 3
docker exec $M sh -c 'P="$SMTP_AUTH_PASS"; exim -be "\${if crypteq{$P}{\${extract{1}{:}{\${lookup{$SMTP_AUTH_USER}lsearch{/etc/exim4/passwd}{\$value}fail}}}}{yes}{no}}"'
