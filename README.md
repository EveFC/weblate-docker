## Local Weblate builds

Run these commands here in Bash or Git Bash with the customized Weblate repository
at `../weblate` (override with `WEBLATE_SOURCE`). Both source commits must exist
locally. You do not need to switch branches.

```sh
bash build-pinned.sh --version 5.10.4
bash build-pinned.sh
```

| Release | Local source commit | Resulting image |
| --- | --- | --- |
| 5.10.4 | `6def2ecd99f8caed10aea885e7fe35274238dca8` | `weblate:5.10.4-6def2ec` |
| 2026.12.2 | `ff10b663e6069b709d4c40f7c760a222b1d3d68d` | `weblate:2026.12.2-ff10b66` |

The helper renders `Dockerfile.pinned` and exports the runtime patch
from the indicated commit. The build checks the installed Weblate version and
hashes of the original files in the digest-pinned official image before applying
the customizations. The image retains the official dependencies, compiled assets,
startup scripts and non-root runtime. For an exact 5.4.2 rebuild use the build helper
from Docker commit `794bf37` with Weblate commit `31a1663`.

To prepare self-contained build contexts without a Docker engine, specify two
new output directories. Only the generated directories need to reach the builder.

```sh
bash build-pinned.sh --version 5.10.4 --prepare ../context-5.10.4
bash build-pinned.sh --prepare ../context-2026.12.2
docker build -f ../context-5.10.4/Dockerfile.pinned -t weblate:5.10.4-6def2ec ../context-5.10.4
docker build -f ../context-2026.12.2/Dockerfile.pinned -t weblate:2026.12.2-ff10b66 ../context-2026.12.2
```

The default build also works without a sibling source checkout. Run
`docker build -t weblate:2026.12.2-ff10b66 .` to use the checked-in 2026.12.2
patch. To refresh this snapshot, prepare the final version in a new directory,
copy its `Dockerfile.pinned` to `Dockerfile` here, and copy the two generated
files from its `patches/` directory to this repository's `patches/`.

For new pins, check the runtime file list and update the source hash, source import
parent, image digest and Compose tag together. Follow the
[staged upgrade](docker-compose/UPGRADE.md) before starting the default stack.

<a href="https://weblate.org/"><img alt="Weblate" src="https://s.weblate.org/cdn/Logo-Darktext-borders.png" height="80px" /></a>

**Weblate is libre software web-based continuous localization system,
used by over 2500 libre projects and companies in more than 165 countries.**

# Official Docker container for Weblate

[![Website](https://img.shields.io/badge/website-weblate.org-blue.svg)](https://weblate.org/)
[![Translation status](https://hosted.weblate.org/widgets/weblate/-/svg-badge.svg)](https://hosted.weblate.org/engage/weblate/?utm_source=widget)
[![CII Best Practices](https://bestpractices.coreinfrastructure.org/projects/552/badge)](https://bestpractices.coreinfrastructure.org/projects/552)
[![Documenation](https://readthedocs.org/projects/weblate/badge/)][doc]

## Running Weblate

- [Weblate docker-compose](https://github.com/WeblateOrg/docker-compose)
- [OpenShift](https://docs.weblate.org/en/latest/admin/install/openshift.html)
- [Helm chart for Weblate](https://hub.helm.sh/charts/weblate/weblate)

## Exposed ports

The webserver is running on the port 8080.

## Documentation

Detailed documentation is available in [Weblate documentation][doc].

[doc]: https://docs.weblate.org/en/latest/admin/install/docker.html
