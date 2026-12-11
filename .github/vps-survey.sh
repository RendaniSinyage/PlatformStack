#!/usr/bin/env bash
set +e
for f in $(ls -t /tmp/tmp.*/out.txt 2>/dev/null | head -2); do echo "== $f $(stat -c %y $f)"; grep -E '^(ANSWERED BY|SUMMARY)' $f; done
