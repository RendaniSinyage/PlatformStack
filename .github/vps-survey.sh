#!/bin/bash
echo "== renewal conf (before)"; for d in mail.rokct.ai mail.juvo.app; do sudo docker exec platform-hub-cert-1 grep -E "authenticator|webroot_path|standalone" /etc/letsencrypt/renewal/$d.conf; done
echo "== reissue via webroot"
for d in mail.rokct.ai mail.juvo.app; do
  sudo docker exec platform-hub-cert-1 certbot certonly --webroot -w /var/www/acme --non-interactive --agree-tos --register-unsafely-without-email --force-renewal --cert-name $d -d $d 2>&1 | grep -E "Successfully|saved|error|Detail|failed" | head -4
  sudo docker exec platform-hub-cert-1 sh -c "openssl x509 -enddate -noout -in /etc/letsencrypt/live/$d/cert.pem"
done
echo "== gravity off"; cd /home/frappe/PlatformStack/platform && sudo docker stop gravity-syncer >/dev/null && sudo docker rm gravity-syncer >/dev/null && echo removed
sudo docker rmi ghcr.io/rokctai/occultation/gravity:latest ghcr.io/rokctai/occultation/gravity:previous >/dev/null 2>&1; echo gravity images removed
echo "== disk before"; df -h / | tail -1
for i in $(sudo docker images --format '{{.Repository}}:{{.Tag}}' | grep -E '^rokct/site-'); do sudo docker rmi "$i" >/dev/null 2>&1 && echo "rm $i"; done
sudo docker builder prune -af | tail -1
sudo docker image prune -f | tail -1
echo "== disk after"; df -h / | tail -1; sudo docker system df
