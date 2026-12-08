S="sudo -n"
uptime; free -m | head -3
$S docker ps -a --format '{{.Names}} | {{.Status}} | {{.Image}}' | grep -E "site-|hub-mail|ingress"
echo "### OOM"; $S dmesg -T 2>/dev/null | grep -iE "out of memory|killed process" | tail -5
echo "### build procs"; ps aux --sort=-rss | head -6 | cut -c1-160
echo "### mail"; timeout 5 bash -c 'exec 3<>/dev/tcp/127.0.0.1/25; head -1 <&3'
