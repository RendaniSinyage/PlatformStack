#!/usr/bin/env bash
set +e
ls -ld /var/log/journal; journalctl --disk-usage; grep -vE "^#|^$" /etc/systemd/journald.conf /etc/systemd/journald.conf.d/* 2>/dev/null; df -h / | tail -1
