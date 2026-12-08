#!/usr/bin/env bash
# Build one Next.js site's image on the GitHub runner and push it to GHCR (Ray 2026-12-08: sites are built
# in CI, the VPS only pulls). Usage: site_image.sh <name> <repo-url> <commit> <site-url>
# No env file or secret build values go into the image (Ray 2026-12-08): only public NEXT_PUBLIC_SITE_URL.
# Secrets reach the site at run time on the VPS (env_file). GHCR packages stay private: no source label
# (a package linked to public PlatformStack would inherit public visibility), pushed with MONOREPO_PAT.
# Pushes ghcr.io/rokctai/site-<name>:<commit> and :latest. Needs docker logged in to ghcr.io and
# GIT_TOKEN (reads private site repos; passed as a build secret, never in a layer).
set -euo pipefail
name=$1 repo=$2 sha=$3 url=$4 img=ghcr.io/rokctai/site-$name
here=$(cd "$(dirname "$0")/.." && pwd)
tok=$(mktemp)
printf '%s' "${GIT_TOKEN:-}" >"$tok"
docker build "$here/juvo-shell" \
  --build-arg SHELL_REPO="$repo" --build-arg SHELL_REF="$sha" --build-arg SHELL_SHA="$sha" \
  --build-arg NEXT_PUBLIC_SITE_URL="$url" \
  --secret id=git_token,src="$tok" \
  --label org.opencontainers.image.revision="$sha" \
  -t "$img:$sha" -t "$img:latest"
rm -f "$tok"
# A package first pushed by this workflow's own token only accepts that token; one pushed with
# MONOREPO_PAT only accepts the PAT. Try the current login, then the workflow token (FALLBACK_TOKEN).
push() {
  docker push -q "$img:$sha" && docker push -q "$img:latest"
}
if ! push; then
  [ -n "${FALLBACK_TOKEN:-}" ] || exit 1
  printf '%s' "$FALLBACK_TOKEN" | docker login ghcr.io -u "${GITHUB_ACTOR:-x}" --password-stdin >/dev/null
  push
fi
echo "pushed $img:$sha"
