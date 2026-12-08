#!/bin/bash
echo "== containers"; sudo docker ps -a --format '{{.Names}}|{{.Status}}' | sort
echo "== restart counts"; for c in $(sudo docker ps -q); do sudo docker inspect -f '{{.Name}} {{.RestartCount}}' $c; done | awk '$2>0'
for c in $(sudo docker ps --format '{{.Names}}' | grep -vE '^platform-site-' ); do
  n=$(sudo docker logs --since 6h $c 2>&1 | grep -ciE 'error|exception|traceback|fatal|panic')
  echo "== $c errors(6h)=$n"
  [ "$n" -gt 0 ] && sudo docker logs --since 6h $c 2>&1 | grep -iE 'error|exception|traceback|fatal|panic' | sed -E 's/[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+/<addr>/g; s/(token|key|secret|password)[=:][^ ]*/\1=<x>/Ig' | sort | uniq -c | sort -rn | head -6
done
echo "== disk"; df -h / | tail -1; free -m | head -2
