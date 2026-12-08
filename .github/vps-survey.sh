S="sudo -n"
$S docker ps --format '{{.Names}} {{.Status}}' | grep -E "site-(hosting|supacharge|sticks)"
for c in hosting supacharge; do echo "## $c"; $S docker exec platform-site-$c-1 sh -c 'test -n "$AUTH_SECRET" && echo secret_set'; curl -s -o /dev/null --resolve cortexagency.co:443:127.0.0.1 https://cortexagency.co/ ; curl -s -o /dev/null --resolve supacharge.school:443:127.0.0.1 https://supacharge.school/; sleep 1; $S docker logs --since 1m platform-site-$c-1 2>&1 | grep -ciE "MissingSecret|UntrustedHost"; done
