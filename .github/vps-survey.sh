s(){ echo; echo "### $1"; }
s CADDY_PKG; dpkg -l caddy | tail -1 | awk '{print $2,$3}'; ls -la /etc/caddy; systemctl show caddy -p FragmentPath -p ExecStart --no-pager | head -3
s CADDYFILE; sudo -n cat /etc/caddy/Caddyfile 2>&1; sudo -n ls /etc/caddy/* 2>&1
s CADDY_CERTS; sudo -n find /var/lib/caddy -path '*certificates*' -name '*.crt' 2>/dev/null | head
s RAKAZO_COMPOSE; docker inspect rakazo-web-1 --format '{{index .Config.Labels "com.docker.compose.project.working_dir"}}'
s RAKAZO_DBS; docker exec rakazo-postgres-1 sh -c 'psql -U "${POSTGRES_USER:-postgres}" -XAt -c "select datname, pg_size_pretty(pg_database_size(datname)) from pg_database where not datistemplate"' 2>&1
s DB_SERVICE; docker inspect db-service --format '{{.Created}} {{range .Mounts}}{{.Name}}{{.Source}} {{end}}' 2>&1
s INSTALL_HISTORY; grep -hE " install " /var/log/dpkg.log* 2>/dev/null | grep -iE 'caddy|exim|docker-ce|certbot' | head
