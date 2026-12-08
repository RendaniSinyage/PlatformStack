#!/bin/bash
echo "== exim4"; systemctl is-active exim4
echo "== ports 25/587"; sudo ss -ltnp | grep -E ':(25|587) ' 
echo "== hub-mail"; sudo docker ps -a --format '{{.Names}} {{.Status}}' | grep -i mail
echo "== mailq"; sudo exim -bpc 2>/dev/null
echo "== recent mainlog"; sudo tail -5 /var/log/exim4/mainlog 2>/dev/null
echo "== site containers"; sudo docker ps --format '{{.Names}} {{.Image}} {{.Status}}' | grep site-
