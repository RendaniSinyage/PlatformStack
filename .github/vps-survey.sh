#!/usr/bin/env bash
set +e
echo "== hostname/mailname"; hostname -f; cat /etc/mailname 2>/dev/null
echo "== listeners 25/465/587"; sudo ss -ltnp | grep -E ':(25|465|587) '
echo "== containers"; sudo docker ps --format '{{.Names}} {{.Ports}}' | grep -iE 'mail|ingress'
for p in 25 587; do echo "== cert $p"; echo | timeout 10 openssl s_client -connect 127.0.0.1:$p -starttls smtp -servername mail.juvo.app 2>/dev/null | openssl x509 -noout -subject -ext subjectAltName -enddate 2>&1 | head -6; done
echo "== cert 465"; echo | timeout 10 openssl s_client -connect 127.0.0.1:465 -servername mail.juvo.app 2>/dev/null | openssl x509 -noout -subject -ext subjectAltName -enddate 2>&1 | head -6
echo "== dns"; for h in mail.juvo.app juvo.app mail.usesticks.com; do echo "$h A: $(getent ahostsv4 $h | head -1)"; done; (command -v dig >/dev/null && dig +short MX juvo.app) || (command -v host >/dev/null && host -t MX juvo.app)
echo "== hub-mail domains"; c=$(sudo docker ps --format '{{.Names}}' | grep -i 'hub-mail' | head -1); echo "container=$c"
[ -n "$c" ] && sudo docker exec $c sh -c 'grep -rhiE "juvo|domain|tls_certificate|primary_hostname" /etc/exim4/update-exim4.conf.conf /etc/exim4/conf.d/main/* /etc/exim4/exim4.conf* 2>/dev/null | grep -v "^#" | head -20; ls /etc/letsencrypt/live 2>/dev/null'
[ -n "$c" ] && sudo docker logs --since 72h $c 2>&1 | grep -iE 'juvo|fetola' | tail -25
echo "== host exim"; systemctl is-active exim4
