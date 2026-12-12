#!/usr/bin/env bash
set +e
echo "== STACKS"; sudo docker logs --since 2026-12-12T12:55:00 rokct-sticks-engine 2>&1 | grep -A14 -E "boards pass failed|credits boot settle failed" | cut -c1-300 | head -60
echo "== PREVIOUS (journal, before 12:55)"; sudo journalctl CONTAINER_NAME=rokct-sticks-engine --since "2026-12-12 09:00" --until "2026-12-12 12:55" --no-pager -o cat 2>/dev/null | grep -E "boards pass failed|credits boot settle failed" | cut -c1-250 | tail -10
echo "journal earliest: $(sudo journalctl CONTAINER_NAME=rokct-sticks-engine --no-pager -o short-iso 2>/dev/null | head -1 | cut -c1-30)"
