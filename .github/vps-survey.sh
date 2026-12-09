#!/bin/bash
M=platform-hub-mail-1
docker exec $M sh -c 'P="$SMTP_AUTH_PASS"; exim -be "\${if crypteq{$P}{\${extract{2}{:}{\${lookup{$SMTP_AUTH_USER}lsearch{/etc/exim4/passwd}{\$value}fail}}}}{yes}{no}}"; exim -be "\${lookup{$SMTP_AUTH_USER}lsearch{/etc/exim4/passwd}{found}{notfound}}"; printf "%s" "$P" | grep -q "[^A-Za-z0-9]" && echo pass-has-special || echo pass-plain; ls -ld /etc/exim4'
docker exec $M sh -c 'grep -n "server_condition\|driver\|public_name\|server_advertise" /etc/exim4/conf.d/auth/* 2>/dev/null | head -20; ls /etc/exim4/conf.d/auth/'
