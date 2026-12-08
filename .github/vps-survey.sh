#!/bin/bash
C=platform-hub-mail-1
docker exec $C sh -c 'ls /etc/exim4 /etc/postfix 2>/dev/null; for f in $(grep -rlis -E "catch|virtual|alias" /etc/exim4 /etc/postfix /etc/aliases 2>/dev/null | head -8); do echo "-- $f"; grep -i -E "catch|\*@|usesticks|^[^#].*@" $f | head -15; done'
docker exec $C sh -c 'grep -rh usesticks /etc 2>/dev/null | head -20'
