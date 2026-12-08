#!/bin/sh
# Weekly VPS cleanup (Ray 2026-12-08), installed by deploy-master as /etc/cron.weekly/rokct-docker-clean.
# Never touches volumes, containers or data. Logs to /var/log/rokct-docker-clean.log.
exec >>/var/log/rokct-docker-clean.log 2>&1
echo "== $(date -u +%FT%TZ) before: $(df -h / | awk 'NR==2{print $3" used, "$4" free"}')"
# Images no container uses (running or stopped), older than a week. A stopped stack keeps its containers,
# so its images stay; only images nothing refers to go.
docker image prune -af --filter until=168h | tail -1
# Build cache beyond 4 GB.
docker builder prune -f --keep-storage 4GB | tail -1
# Container logs: docker's default json-file driver never rotates, so cap each at 100 MB.
for f in /var/lib/docker/containers/*/*-json.log; do
  [ -f "$f" ] && [ "$(stat -c %s "$f")" -gt 104857600 ] && echo "truncated $f" && truncate -s 0 "$f"
done
# System journal: keep two weeks.
journalctl --vacuum-time=14d >/dev/null 2>&1 || true
echo "   after: $(df -h / | awk 'NR==2{print $3" used, "$4" free"}')"
