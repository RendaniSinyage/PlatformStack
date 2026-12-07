S="sudo -n"
echo "### ingress resolver"; $S docker exec rokct-ingress grep -ho "valid=[0-9]*s" /etc/nginx/conf.d/ | sort | uniq -c; $S docker ps --format "{{.Names}} {{.Status}}" | grep -E "ingress|site-sticks|site-hosting|site-supacharge|platform-app"; $S docker exec platform-site-hosting-1 printenv AUTH_TRUST_HOST
echo "### cold-start timing"
for pair in site-sticks:usesticks.com site-hosting:cortexagency.co site-supacharge:supacharge.school; do
  c=platform-${pair%%:*}-1; d=${pair#*:}
  t0=$(date +%s.%N); $S docker restart $c >/dev/null
  t1=$(date +%s.%N)
  first=""
  for i in $(seq 1 300); do
    r=$(curl -s -o /dev/null -w "%{http_code} %{time_starttransfer} %{time_total}" --resolve $d:443:127.0.0.1 https://$d/ 2>/dev/null)
    code=${r%% *}
    if [ "$code" = 200 ] || [ "$code" = 307 ]; then first="$r"; break; fi
    sleep 0.2
  done
  t2=$(date +%s.%N)
  warm=""; for k in 1 2 3; do warm="$warm $(curl -s -o /dev/null -w "%{time_starttransfer}" --resolve $d:443:127.0.0.1 https://$d/)"; done
  echo "$d restart_cmd=$(echo "$t1-$t0"|bc)s up_to_first_ok=$(echo "$t2-$t1"|bc)s first_hit(code ttfb total)=[$first] warm_ttfb=[$warm]"
  $S docker logs --since 2m $c 2>&1 | grep -iE "ready|started|error" | tail -3
  $S docker stats --no-stream --format '{{.Name}} mem={{.MemUsage}} cpu={{.CPUPerc}}' $c
done
