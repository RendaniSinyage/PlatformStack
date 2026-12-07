S="sudo -n"
echo "### PORTS"; $S ss -Hltnp 'sport = :25 or sport = :587 or sport = :80 or sport = :443' | awk '{print $4, $6}'
echo "### HOST UNITS"; for u in exim4 caddy; do echo "$u $(systemctl is-active $u) $(systemctl is-enabled $u 2>&1)"; done
echo "### CONTAINERS"; $S docker ps -a --format '{{.Names}} | {{.Status}}' | sort
echo "### HUB-MAIL DKIM"; $S docker exec hub-mail ls /etc/exim4/dkim 2>&1 | head; $S docker logs --tail 15 hub-mail 2>&1 | cut -c1-160
echo "### MEM"; free -m | head -3; df -h / | tail -1
