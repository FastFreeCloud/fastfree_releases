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
|-- .github/workflows/static.yml    # Pages deploy on every master push (see note below)
|-- .github/dependabot.yml          # Weekly GitHub Actions updates
|-- index.html                      # Static download page (served by static.yml)
|-- assets/icon.svg                 # FastFree logo (used by both pages)
|-- landing/index.html              # Download landing-page template (Arabic, RTL)
|-- tools/                          # Inno Setup templates + Setup build script
|-- wiki-content/                   # Prepared wiki pages (push after Wiki's first page)
|-- .devcontainer/                  # Devbox remote container (Codespaces)
|-- PACKAGES.md                     # GitHub Packages plan (not published yet)
|-- devbox.json + devbox.lock       # Devbox project (APK build toolchain)
|-- devbox.d/fastfree/              # Devbox plugin (packages + services)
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

The release and poll workflows intentionally have **no `push` trigger**
(`static.yml` is the exception: it redeploys the Pages download page on
every `master` push — see the Pages note below), and the private repo
contains **no workflow files at all** (code only). Releases start here:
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

Honest status: **two deployers currently coexist** and the last successful
deploy wins. `static.yml` redeploys the whole repo (root `index.html`,
always linking the latest stable release) on every `master` push, while
`release.yml`'s `publish-pages` job deploys only the generated landing
page after a release publish — so a `master` push can overwrite the
generated page (with its per-release checksum table) until the next
release. Unifying to the single generated publisher is planned but not
done yet; this README does not claim otherwise. Pages source must be
**GitHub Actions** in Settings > Pages for either deployer to work.

## Source code

Private: `FastFreeCloud/fastfree` (Flet/Python apps + Dart/Dox backend) —
code only, no workflow files. This public repo receives binaries only —
never source, secrets, or tokens.
