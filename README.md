# FastFree Releases

Final production binaries for the FastFree apps (Android APK + Windows
installer). This is the **public download repository** for FastFree:
every finished release is published here, and only here.

No application source code lives in this repository. The code stays in the
private repository `FastFreeCloud/fastfree`; this repo contains the release
workflow, the download landing-page template, and the released binaries
themselves (as GitHub Release assets).

## Repository structure

```text
fastfree_releases/
|-- .github/workflows/release.yml   # Build and Release (lives HERE)
|-- .github/workflows/poll.yml      # 15-min poller: watches the private repo
|-- devbox.json + devbox.lock       # Devbox project (APK build toolchain)
|-- devbox.d/fastfree/              # Devbox plugin (packages + services)
|-- landing/index.html              # Download landing-page template (Arabic, RTL)
`-- README.md                       # This file
```

## How a release is produced

```text
private FastFreeCloud/fastfree              this repo (fastfree_releases)
(code only — no workflow files there)       --------------------------------------
push to master / v* tag                     poll.yml (every 15 min) checks the
  ^                                         private repo and dispatches:
  |                                         release.yml
                                            1. meta: validate version / prerelease /
                                               source pin (fail-closed)
                                            2. build-apk (Ubuntu + Devbox):
                                               Devbox project in this repo installs
                                               the toolchain; checkout private source
                                               read-only (source/), build 3 APKs
                                            3. build-windows (Windows):
                                               3 Inno Setup installers, canonical names
                                            4. publish: verify the 6 canonical files,
                                               generate SHA256SUMS.txt + checksums.json,
                                               create the GitHub Release (GITHUB_TOKEN)
                                            5. publish-pages: render landing/index.html
                                               with the tag + checksums, deploy to Pages
```

There is intentionally **no `push` trigger** in this repo, and the private
repo contains **no workflow files at all** (code only). Releases start here:
automatically from `poll.yml` (every 15 minutes it checks the private
`master` SHA and `v*` tags, and dispatches `release.yml` only when
something is new — state is kept as `built-src-<sha>` / `try-src-<sha>-<n>`
marker tags in this repo, with a 3-attempt cap per commit), or manually via
`workflow_dispatch` (optionally choosing version / prerelease / source
ref). An empty version produces a prerelease `build-<number>` tag; a
`vX.Y.Z` version produces a stable `vX.Y.Z` release.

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

## Landing page (GitHub Pages showcase)

`landing/index.html` is a template with placeholders (`__TAG__`,
`__VERSION__`, `__CHECKSUMS_ROWS__`). After each successful release the
workflow renders it with that release's tag and checksums and deploys it
via GitHub Pages (source: GitHub Actions). The page is a showcase of the
downloads above — the Releases assets remain the source of truth.
Note: Pages must be enabled once in this repo's Settings (Settings >
Pages > Source = GitHub Actions); until then the `publish-pages` job
cannot deploy, and this README does not claim Pages is enabled.

## Source code

Private: `FastFreeCloud/fastfree` (Flet/Python apps + Dart/Dox backend) —
code only, no workflow files. This public repo receives binaries only —
never source, secrets, or tokens.
