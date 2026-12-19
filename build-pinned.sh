#!/usr/bin/env bash
# Run with Git Bash or Bash. Export only committed runtime changes.
set -euo pipefail
root=$(cd "$(dirname "$0")" && pwd)
source_repo=${WEBLATE_SOURCE:-"$root/../weblate"}
version=2026.12.2
if [[ ${1:-} == --version ]]; then
    version=${2:?Missing version}
    shift 2
fi

case "$version" in
    5.10.4)
        upstream=e8da2c460e99add16510984669cb43f9dfcf8d87
        revision=1fc2c41cbeb8b367a12c5c5be4b548557c9c6141
        digest=9cbbcab6264bc80248955182be72a07ba54f2ef21ffee212642ac74d8d919e86
        alert=weblate/trans/models/alert.py
        ;;
    2026.12.2)
        upstream=468089239403ed87346797cf5e3e2f825b74bb45
        revision=d9f2fe2a6740e3c8129c6bc3bc58465fe5a9feb2
        digest=16900ec3e38ca194e097cb68af140a04a40b803b85f81f83db29a6e641d2bf39
        alert=weblate/trans/alerts/files.py
        ;;
    *) echo "Unsupported Weblate release: $version" >&2; exit 2 ;;
esac

src() { git -C "$source_repo" -c core.autocrlf=false "$@"; }
[[ $(src rev-parse "$revision^") == "$upstream" ]] || {
    echo "Expected custom commit $revision directly on $upstream" >&2
    exit 1
}

files=(weblate/templates/robots.txt weblate/trans/models/translation.py "$alert")
# Do not silently omit new production changes when refreshing a pin.
changed=$(src diff --name-only "$upstream" "$revision" -- . ':(exclude)**/tests/**')
[[ $(printf '%s\n' "${files[@]}" | LC_ALL=C sort) == "$changed" ]] || {
    echo "Unexpected runtime changes for $revision" >&2
    exit 1
}

if [[ $# == 0 ]]; then
    context=$(mktemp -d)
    trap 'rm -rf -- "$context"' EXIT
elif [[ $# == 2 && $1 == --prepare && -n $2 ]]; then
    context=$2
    mkdir -- "$context"
else
    echo "Usage: bash build-pinned.sh [--version 5.10.4|2026.12.2] [--prepare NEW_DIRECTORY]" >&2
    exit 2
fi

mkdir "$context/patches"
src -c diff.suppressBlankEmpty=true diff --no-color --no-ext-diff --full-index \
    --src-prefix=a/ --dst-prefix=b/ "$upstream" "$revision" -- "${files[@]}" \
    > "$context/patches/custom.diff"
for file in "${files[@]}"; do
    hash=$(src show "$upstream:$file" | sha256sum)
    printf '%s  %s\n' "${hash%% *}" "$file"
done > "$context/patches/upstream.sha256"

sed -e "s/@VERSION@/$version/g" -e "s/@DIGEST@/$digest/g" \
    -e "s/@REVISION@/$revision/g" -e "s|@ALERT@|$alert|g" \
    "$root/Dockerfile.pinned" > "$context/Dockerfile.pinned"

image="weblate:$version-${revision:0:7}"
if [[ $# == 0 ]]; then
    docker build -f "$context/Dockerfile.pinned" -t "$image" "$context"
else
    echo "Prepared $image in $context"
fi
