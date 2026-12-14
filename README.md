# FastFree Releases

Final production binaries for the FastFree apps (APK + Windows).

This repository is the **public download target only**. It contains no
application source code and no CI workflows of its own.

Every push to the private source repository `FastFreeCloud/fastfree`
(`master` branch or a `v*` tag) runs the production workflow
`.github/workflows/release.yml` **inside that private repository**
(Devbox Action for the APK environment, Flet build for Android/Windows),
and the workflow publishes the finished binaries here as a GitHub Release
with `SHA256SUMS.txt`.

## Assets per release

- FastFree Worckspass — APK + Windows zip
- FastFree Setup — APK + Windows installer (`.exe`)
- FastFree ERP — APK + Windows zip
- `SHA256SUMS.txt` — checksums for all assets

Signing: Android APKs are debug-signed unless a signing keystore is
configured in the source repo. Windows installers are unsigned unless a
code-signing certificate is provided later (SmartScreen warning expected).
