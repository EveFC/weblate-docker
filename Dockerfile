# Generated from Dockerfile.pinned by build-pinned.sh.
FROM weblate/weblate:2026.12.2.0@sha256:16900ec3e38ca194e097cb68af140a04a40b803b85f81f83db29a6e641d2bf39
USER root
ENV WEBLATE_DOCKER_GIT_REVISION=d9f2fe2a6740e3c8129c6bc3bc58465fe5a9feb2
LABEL org.opencontainers.image.revision="d9f2fe2a6740e3c8129c6bc3bc58465fe5a9feb2"
LABEL org.opencontainers.image.source="https://github.com/TSKModding/weblate"

# Keep the matching official virtualenv, static assets and migration entrypoint.
# Refuse to overwrite any file that differs from the upstream release.
COPY patches/upstream.sha256 patches/custom.diff /tmp/
RUN set -eu; \
    python=/app/venv/bin/python; \
    test "$("$python" -c 'from importlib.metadata import version; print(version("Weblate"))')" = "2026.12.2"; \
    cd "$("$python" -c 'import sysconfig; print(sysconfig.get_path("purelib"))')"; \
    sha256sum -c /tmp/upstream.sha256; \
    git apply --whitespace=error /tmp/custom.diff; \
    "$python" -m compileall -q -f -j 1 weblate/trans/models/translation.py weblate/trans/alerts/files.py; \
    rm /tmp/custom.diff /tmp/upstream.sha256
USER 1000
