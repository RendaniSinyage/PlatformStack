s(){ echo; echo "### $1"; }
s OS; cat /etc/os-release | head -4; uname -r; uptime
s CPU; nproc; lscpu | grep -E 'Model name|Virtualization|Hypervisor'
s KVM; ls -l /dev/kvm 2>&1
s MEM; free -h
s DISK; df -hT -x tmpfs -x devtmpfs
s SERVICES_RUNNING; systemctl list-units --type=service --state=running --no-pager --no-legend | awk '{print $1}'
s PORTS; ss -tlnp 2>/dev/null | awk 'NR>1{print $4, $6}' | sort -u
s DOCKER; command -v docker && docker --version && docker ps -a --format '{{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}' && docker volume ls -q | head -50
s WEBSERVERS; for b in nginx apache2 httpd caddy traefik; do command -v $b; done; nginx -v 2>&1
s NGINX_SITES; ls -la /etc/nginx/sites-enabled /etc/nginx/conf.d 2>&1; grep -rhoE 'server_name[^;]+' /etc/nginx 2>/dev/null | sort -u
s APACHE_SITES; ls /etc/apache2/sites-enabled 2>&1
s CERTS; ls /etc/letsencrypt/live 2>&1; command -v certbot && certbot certificates 2>&1 | grep -E 'Certificate Name|Domains|Expiry|Key Type'
s PANELS; ls -d /usr/local/cpanel /usr/local/hestia /usr/local/vesta /opt/plesk /www/server /usr/local/CyberCP 2>/dev/null
s POSTGRES_PKGS; dpkg -l 2>/dev/null | grep -iE 'postgres|pgvector|postgis|timescale' | awk '{print $2, $3}'
s POSTGRES_PROCS; ps -eo pid,user,args | grep -E '[p]ostgres|[p]ostmaster' | head -5
s POSTGRES_CLUSTERS; pg_lsclusters 2>&1
s POSTGRES_DOCKER; docker ps --format '{{.Names}} {{.Image}}' 2>/dev/null | grep -iE 'postgres|pg|supabase|timescale'
s POSTGRES_SQL
sudo -u postgres psql -XAt -c "select version();" -c "show data_directory;" -c "show port;" -c "show listen_addresses;" -c "select datname, pg_size_pretty(pg_database_size(datname)) from pg_database where not datistemplate;" -c "select name, installed_version from pg_available_extensions where installed_version is not null;" -c "select name, default_version from pg_available_extensions where name in ('vector','postgis','pg_trgm','timescaledb','pg_cron');" 2>&1
for d in $(sudo -u postgres psql -XAt -c "select datname from pg_database where not datistemplate" 2>/dev/null); do echo "-- ext in $d:"; sudo -u postgres psql -XAt -d "$d" -c "select extname||' '||extversion from pg_extension" 2>&1; done
s OTHER_DBS; for b in mysqld mariadbd redis-server mongod; do pgrep -a $b; done
s USERS_HOME; ls /home /opt /srv /var/www 2>&1
s FIREWALL; ufw status 2>&1 | head -20
