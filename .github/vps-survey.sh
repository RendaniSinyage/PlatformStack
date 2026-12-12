#!/usr/bin/env bash
set +e
c=platform-hub-mail-1
sudo docker inspect -f '{{.State.StartedAt}} {{.State.Status}}' $c
echo "queue $(sudo docker exec $c exim -bpc)"
sudo docker exec $c ls -l /usr/local/bin/refresh_certs.sh
sudo docker exec $c sh -c 'ps -ef | grep -c "sleep 21600"'
