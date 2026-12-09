#!/bin/bash
docker exec rokct-sticks-engine sh -c 'echo dir=$STICKS_SECRETS_DIR; ls -la ${STICKS_SECRETS_DIR:-/run/secrets} 2>&1 | awk "{print \$1,\$5,\$9}"; f=${STICKS_SECRETS_DIR:-/run/secrets}/gateway_key; [ -f $f ] && { a=$(cat $f | tr -d "\n"); [ "$a" = "$STICKS_GATEWAY_KEY" ] && echo file_matches_env || echo file_differs; }'
