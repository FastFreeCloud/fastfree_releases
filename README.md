# FastFree Releases

Final production binaries for the FastFree apps (APK + Windows installer).

This repository is the **public download target only**. No application source
code lives here: the code stays in the private repository
`FastFreeCloud/fastfree`.

## Where the workflow lives

The Build and Release workflow (`.github/workflows/release.yml`) lives **in
this repository**. It is triggered by a `repository_dispatch` event sent from
the private source repo (its tiny `dispatch-release.yml` dispatcher) or by a
manual `workflow_dispatch` here. The workflow checks out the private source
read-only and builds all apps, then publishes the finished binaries here as
a GitHub Release in this same repo.

## Assets per release

Canonical file names, identical in every release:

- `fastfree_worckspass.apk` — Android
- `fastfree_worckspass_installer.exe` — Windows installer
- `fastfree_setup.apk` — Android
- `fastfree_setup_installer.exe` — Windows installer
- `fastfree_erp.apk` — Android
- `fastfree_erp_installer.exe` — Windows installer
- `SHA256SUMS.txt` — SHA-256 checksums for all assets
- `checksums.json` — per-file sha256, size and versionCode

Signing: stable Android APKs are signed with the shared keystore configured
in this repo's secrets (the workflow fails closed when it is missing);
prerelease builds may be unsigned/debug-signed. Windows installers are
unsigned, so SmartScreen may warn about an unknown publisher — verify the
SHA-256 checksum before running.

## Landing page

`landing/index.html` is only a template: after each release the workflow
renders it with the release tag and checksums and deploys it as the Pages
showcase for these downloads. Pages shows downloads only; it is not a source
of truth separate from the releases above. (Pages must be enabled once in
this repo's Settings with source "GitHub Actions" — this README does not
claim it is enabled.)
