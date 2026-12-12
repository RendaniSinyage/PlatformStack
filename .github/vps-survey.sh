#!/usr/bin/env bash
set +e
c=platform-hub-mail-1
echo "queue: $(sudo docker exec $c exim -bpc)"
sudo docker exec $c sh -c 'grep -E "^2026-12-12 11:(2[0-9]|3[0-9])" /var/log/exim4/mainlog | grep -cE " (<=|=>) "; echo deliveries_after_restart: $(grep -E "^2026-12-12 1[12]:" /var/log/exim4/mainlog | awk "\$2>\"11:27:46\"" | grep -c " => "); echo defers_or_bounces_after: $(grep -E "^2026-12-12 1[12]:" /var/log/exim4/mainlog | awk "\$2>\"11:27:46\"" | grep -cE " (==|\*\*) "); grep -E "^2026-12-12 1[12]:" /var/log/exim4/mainlog | awk "\$2>\"11:27:46\"" | grep -E " (==|\*\*) " | cut -c1-200 | tail -5; grep -E "^2026-12-12 11:2[6-9]" /var/log/exim4/rejectlog 2>/dev/null | wc -l'
