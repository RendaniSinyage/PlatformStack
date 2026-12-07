S="sudo -n"
$S docker ps -a --format '{{.Names}} | {{.Status}}' | grep -E "platform-|ingress"
echo "### app logs"; $S docker logs --tail 30 platform-app-1 2>&1 | cut -c1-220
echo "### ingress errors"; $S docker logs --tail 8 rokct-ingress 2>&1 | grep -i error | cut -c1-260
