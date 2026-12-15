# Packages (GHCR) - plan only

Status: **plan only**. No package is published yet and no workflow in
this repository builds or pushes container images. This document records
the intended design so a future, explicitly approved change can
implement it without guessing.

## Planned images

Built in CI from the Dox-only runtime image in the *private* repo's
`docker/Dockerfile` (checked out read-only into this workflow's runner,
same pattern as the release APK/Windows builds):

| Image | Source | Purpose |
|---|---|---|
| `ghcr.io/fastfreecloud/fastfree/backend` | private `docker/Dockerfile` (Dox-only runtime, no SPA) | Deployable Dox backend container |

Additional `fastfree/*` images follow the same scheme only when a
maintainer approves them here.

## Publishing rules (future)

- Trigger: manual `workflow_dispatch` on the public repo, **stable
  tags only** (`vX.Y.Z`). Prerelease `build-*` tags never publish.
- Versioning = the git release tag. The image tag equals the release
  tag (e.g. `v1.2.3`); `v1.2` convenience tags are out of scope until
  approved. `latest` moves only on stable publishes.
- Job permissions (future): `packages: write` on that job only; login
  with the automatic `GITHUB_TOKEN`. No long-lived registry PATs.
- Secrets are referenced by NAME only in docs; values never appear in
  this repo, its workflows, or image labels.

## Consuming (once published)

```sh
docker pull ghcr.io/fastfreecloud/fastfree/backend:v<version>
docker run --rm -p 8080:8080 ghcr.io/fastfreecloud/fastfree/backend:v<version>
```

Until a first publish is evidenced by a successful `docker pull`, treat
every package name above as a plan, not a download source - the GitHub
Release assets in this repo remain the only download source.