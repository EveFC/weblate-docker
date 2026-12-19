#!/usr/bin/env bash
# Run with Git Bash or Bash. By default the Weblate fork is next to this repo.
#   bash build-pinned.sh
#   WEBLATE_SOURCE=/path/to/weblate bash build-pinned.sh --prepare /tmp/weblate-context
set -euo pipefail

root=$(cd "$(dirname "$0")" && pwd)
source_repo=${WEBLATE_SOURCE:-"$root/../weblate"}
docker_revision=601a4ed879537f3deef3059189fd997491367660
revision=$(sed -n 's/^ENV WEBLATE_DOCKER_GIT_REVISION=//p' "$root/Dockerfile.pinned" | tr -d '\r')
[[ $revision =~ ^[0-9a-f]{40}$ ]] || { echo "Invalid Weblate revision" >&2; exit 1; }

if [[ $# == 0 ]]; then
    context=$(mktemp -d)
    trap 'rm -rf -- "$context"' EXIT
elif [[ $# == 2 && $1 == --prepare ]]; then
    context=$2
    mkdir -- "$context"
else
    echo "Usage: bash build-pinned.sh [--prepare NEW_DIRECTORY]" >&2
    exit 2
fi

# Export tracked files with Unix line endings. Exclude Compose data and keys.
git -C "$root" -c core.autocrlf=false archive "$docker_revision" -- requirements.txt etc start health_check |
    tar -xf - -C "$context"
git -C "$source_repo" -c core.autocrlf=false archive --prefix=weblate-src/ "$revision" |
    tar -xf - -C "$context"
cp "$root/Dockerfile.pinned" "$context/"

if [[ $# == 0 ]]; then
    docker build -f "$context/Dockerfile.pinned" -t "weblate:${revision:0:7}" "$context"
fi
