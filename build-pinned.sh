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
        upstream=d287a11cecefd24a2c7792df83542a3e2ab3bbe7
        revision=6def2ecd99f8caed10aea885e7fe35274238dca8
        digest=9cbbcab6264bc80248955182be72a07ba54f2ef21ffee212642ac74d8d919e86
        alert=weblate/trans/models/alert.py
        ;;
    2026.12.2)
        upstream=280ddbc434cdc663b52b2d21466f881ecef0e931
        revision=ff10b663e6069b709d4c40f7c760a222b1d3d68d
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
