#!/bin/bash
echo "== df"; df -h / /var/lib/docker 2>/dev/null
echo "== docker system df"; sudo docker system df
echo "== images"; sudo docker images --format '{{.Repository}}:{{.Tag}} {{.Size}} {{.CreatedSince}}' | sort | head -80
echo "== dangling"; sudo docker images -f dangling=true -q | wc -l
echo "== big dirs"; sudo du -xsh /var/lib/docker/* /home/ubuntu/* /var/log /tmp 2>/dev/null | sort -h | tail -15
echo "== volumes"; sudo docker system df -v | sed -n '/VOLUME NAME/,/^$/p' | sort -k3 -h | tail -15
