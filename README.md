# FastFree Releases

Final production binaries for the FastFree apps (Android APK + Windows
installer). This is the **public download repository** for FastFree:
every finished release is published here, and only here.

No application source code lives in this repository. The code stays in the
private repository `FastFreeCloud/fastfree`; this repo contains all three
GitHub Actions workflows (`fastfree_ci.yml`, `fastfree_release.yml`,
`fastfree_website.yml`) and the released binaries themselves (as GitHub
Release assets).

## Repository structure

```text
fastfree_releases/
|-- .github/workflows/fastfree_ci.yml       # Shared Pixi quality gate (dispatch + call)
|-- .github/workflows/fastfree_release.yml  # Poll + Build and Release (lives HERE)
|-- .github/workflows/fastfree_website.yml  # Flet Control Center site deploy (single Pages publisher)
|-- .github/dependabot.yml                  # Weekly GitHub Actions updates
|-- assets/icon.svg                         # FastFree logo (brand asset)
|-- tools/                                  # Inno Setup templates + Setup build script
|-- wiki-content/                           # Prepared wiki pages (push after Wiki's first page)
|-- PACKAGES.md                             # GitHub Packages plan (not published yet)
`-- README.md                               # This file
```

The build toolchain (Python 3.12, uv, etc.) is defined by the private
source repo's Pixi project (`pixi.toml` + `pixi.lock`, checked out into
`source/` by the workflows with `SOURCE_READ_TOKEN` and activated with
`prefix-dev/setup-pixi` v0.87.0, locked). There are **no workflows** in the
private repo.

## How a release is produced

```text
private FastFreeCloud/fastfree              this repo (fastfree_releases)
(source + pixi.toml/pixi.lock; NO workflows) --------------------------------------
push to master / v* tag                     fastfree_release.yml
  ^                                         (poll job: cron 7,22,37,52;
  |                                          or workflow_dispatch action=poll)
  |                                         checks the private repo and self-dispatches:
  |                                         fastfree_release.yml (action=release)
  |                                         1. meta: validate version / prerelease /
  |                                            source pin (fail-closed)
  |                                         2. ci -> calls fastfree_ci.yml:
  |                                            Verify (ubuntu + windows):
  |                                            setup-pixi from source/; pixi run ci
  |                                         3. build-apk (Ubuntu + Pixi):
  |                                            setup-pixi activates the private
  |                                            source's pixi.toml + pixi.lock
  |                                            from source/; build 3 APKs
  |                                         4. build-windows (Windows):
  |                                            setup-pixi from source/; 3 Inno
  |                                            Setup installers, canonical names
  |                                         5. publish: verify the 6 canonical files,
  |                                            generate SHA256SUMS.txt + checksums.json
  |                                            + manifest.json, create the GitHub
  |                                            Release (GITHUB_TOKEN)
```

`fastfree_release.yml` intentionally has **no `push` trigger**; the shared
`fastfree_ci.yml` gate runs on `ubuntu-latest` and `windows-latest` via
`workflow_dispatch` or `workflow_call` (called by `fastfree_release.yml`
before build/publish), not from a private-repo workflow. Releases start
here: automatically from the `fastfree_release.yml` poll job (cron
`7,22,37,52 * * * *` checks the private `master` SHA and `v*` tags, and
self-dispatches `action=release` only when something is new — state is kept
as `built-src-<sha>` / `try-src-<sha>-<n>` marker tags in this repo, with a
3-attempt cap per commit), or manually via `workflow_dispatch` with inputs
`action=poll|release`, `version`, `prerelease`, `source_ref`. An empty
version produces a prerelease `build-<number>` tag; a `vX.Y.Z` version
produces a stable `vX.Y.Z` release.

Manual dispatch (`gh`):

```bash
# Poll the private source now
gh workflow run fastfree_release.yml -R FastFreeCloud/fastfree_releases -f action=poll

# Build and publish a specific private source ref
gh workflow run fastfree_release.yml -R FastFreeCloud/fastfree_releases -f action=release -f version=X.Y.Z -f source_ref=master

# Run the shared quality gate alone
gh workflow run fastfree_ci.yml -R FastFreeCloud/fastfree_releases
```

## Assets per release

Canonical file names, identical in every release:

| File | Platform |
|---|---|
| `fastfree_worckspass.apk` | Android |
| `fastfree_worckspass_installer.exe` | Windows |
| `fastfree_setup.apk` | Android |
| `fastfree_setup_installer.exe` | Windows |
| `fastfree_erp.apk` | Android |
| `fastfree_erp_installer.exe` | Windows |
| `SHA256SUMS.txt` | SHA-256 checksums (all assets) |
| `checksums.json` | Per-file sha256, size, versionCode |
| `manifest.json` | Updates manifest per app (download urls + SHA-256) |

## Verify a download before installing

Always compare the SHA-256 of the file you downloaded with
`SHA256SUMS.txt` / `checksums.json` from the same release:

```powershell
# Windows (PowerShell)
Get-FileHash .\fastfree_worckspass_installer.exe -Algorithm SHA256
```

```bash
# Linux / macOS
sha256sum -c SHA256SUMS.txt
```

If the hash does not match, do not run/install the file.

## Signing — honest status

- **Android:** stable releases are signed with the shared release keystore
  configured in this repo's secrets; the workflow **fails closed** (no
  publish) if that keystore is missing on a stable release. Prerelease
  (`build-*`) builds may be unsigned/debug-signed.
- **Windows:** installers are **unsigned**. SmartScreen may therefore warn
  that the publisher is unknown — that is expected for an unsigned file,
  and it is not by itself proof of safety or of danger. Verify the SHA-256
  first, and only then use Windows' own path ("More info" -> "Run anyway").
  Never disable Windows protection as a general instruction, and only ever
  download from the official links on this repo / its Releases page.

## Website (GitHub Pages)

The Pages site is the FastFree Control Center, built as a static Flet web
app from the private repo (`apps/fastfree_website`) by `fastfree_website.yml`
— the **single Pages publisher** (`push` on its own path in this repo's
`master` + `workflow_dispatch`). Its GitHub data (releases, workflow runs,
issues, pull requests, commits) is a snapshot baked at build time from
the public GitHub API; the Releases assets above remain the source of
truth for downloads. Pages source must be **GitHub Actions** in
Settings > Pages.

## Source code

Private: `FastFreeCloud/fastfree` (Flet/Python apps + Dart/Dox backend +
Pixi project; no Actions workflows). This public repo hosts all three
`fastfree_*` workflows and receives binaries and the built website only —
never source, secrets, or tokens.
