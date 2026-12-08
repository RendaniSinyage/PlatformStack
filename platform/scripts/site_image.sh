#!/usr/bin/env bash
# Build one Next.js site's image on the GitHub runner and push it to GHCR (Ray 2026-12-08: sites are built
# in CI, the VPS only pulls). Usage: site_image.sh <name> <repo-url> <commit> <site-url> <site-env-file>
# Pushes ghcr.io/rokctai/site-<name>:<commit> and :latest. Needs docker logged in to ghcr.io and
# GIT_TOKEN (reads private site repos; passed as a build secret, never in a layer).
set -euo pipefail
name=$1 repo=$2 sha=$3 url=$4 envfile=$5
img=ghcr.io/rokctai/site-$name
here=$(cd "$(dirname "$0")/.." && pwd)
tok=$(mktemp)
printf '%s' "${GIT_TOKEN:-}" >"$tok"
docker build "$here/juvo-shell" \
  --build-arg SHELL_REPO="$repo" --build-arg SHELL_REF="$sha" --build-arg SHELL_SHA="$sha" \
  --build-arg NEXT_PUBLIC_SITE_URL="$url" \
  --secret id=git_token,src="$tok" --secret id=site_env,src="$envfile" \
  --label org.opencontainers.image.source=https://github.com/RokctAI/PlatformStack \
  --label org.opencontainers.image.revision="$sha" \
  -t "$img:$sha" -t "$img:latest"
rm -f "$tok"
docker push -q "$img:$sha"
docker push -q "$img:latest"
echo "pushed $img:$sha"
