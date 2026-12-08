#!/bin/bash
for f in mail.rokct.ai mail.juvo.app platform.usesticks.com; do echo "== $f"; sudo grep -vE 'key|account|server' /etc/letsencrypt/renewal/$f.conf; sudo openssl x509 -enddate -noout -in /etc/letsencrypt/live/$f/cert.pem; done
echo "== log"; sudo grep -hE 'Detail|Type:|Domain:|Hint|authenticator' /var/log/letsencrypt/letsencrypt.log* 2>/dev/null | tail -12
docker exec platform-hub-cert-1 sh -c 'grep -hE "Detail|Domain:|Type:" /var/log/letsencrypt/letsencrypt.log | tail -8'
for h in mail.rokct.ai mail.juvo.app; do echo "== $h $(dig +short $h | tail -1)"; echo t > /var/www/acme/.well-known/acme-challenge/probe 2>/dev/null || sudo sh -c 'mkdir -p /var/www/acme/.well-known/acme-challenge; echo t > /var/www/acme/.well-known/acme-challenge/probe'; curl -s -o /dev/null -w "%{http_code}\n" http://$h/.well-known/acme-challenge/probe; done
sudo rm -f /var/www/acme/.well-known/acme-challenge/probe
