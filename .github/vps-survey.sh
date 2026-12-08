#!/bin/bash
echo "== certs"; for d in /etc/letsencrypt/live/*/; do n=$(basename $d); e=$(sudo openssl x509 -enddate -noout -in $d/cert.pem 2>/dev/null|cut -d= -f2); echo "$n $e"; done 2>/dev/null
sudo docker exec platform-hub-cert-1 sh -c 'ls /etc/letsencrypt/live 2>/dev/null; for d in /etc/letsencrypt/live/*/; do echo "$(basename $d) $(openssl x509 -enddate -noout -in $d/cert.pem | cut -d= -f2)"; done' 2>&1 | tail -30
echo "== hub-cert log tail"; sudo docker logs --since 24h platform-hub-cert-1 2>&1 | grep -iE "mail\.|challenge|detail|Domain:|Type:" | tail -15
echo "== dns"; for h in mail.rokct.ai mail.juvo.app mail.usesticks.com; do echo "$h $(getent hosts $h | awk '{print $1}' | tr '\n' ' ')"; done
echo "== disk by docker"; sudo docker system df
echo "== images"; sudo docker images --format '{{.Repository}}:{{.Tag}} {{.Size}} {{.CreatedSince}}' | sort | head -60
echo "== big dirs"; sudo du -xsh /var/lib/docker/* 2>/dev/null | sort -h | tail -6; sudo du -xsh /home/* /var/log /tmp 2>/dev/null | sort -h | tail -6
echo "== worker email error"; sudo docker logs --since 3h platform-app-worker-1 2>&1 | grep -B3 -A15 "email_receive" | sed -E 's/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+/<addr>/g; s/(password|token|secret)[^ ]*/\1=<x>/Ig' | head -40
echo "== gravity"; sudo docker inspect -f '{{.Config.Image}} {{index .Config.Labels "com.docker.compose.project"}} {{index .Config.Labels "com.docker.compose.project.working_dir"}} {{.HostConfig.RestartPolicy.Name}}' gravity-syncer
