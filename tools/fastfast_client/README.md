# FastFree Setup - Windows build and installer

This folder contains the production packaging for the FastFree Setup desktop
app (`apps/fastfast_client`, a Flet/Python app). It produces one deliverable:
a per-user Inno Setup installer for Windows x64.

| File | Purpose |
|---|---|
| `build-windows.ps1` | PowerShell 5.1 build script: prerequisites, checks, Flet build, optional signing, Inno compile, hash report. |
| `installer.iss` | Inno Setup 6 script. Copied into the project folder at build time (see below); not compiled in place. |
| `README.md` | This file. |

## Prerequisites (build machine)

- Windows with PowerShell 5.1 (`powershell.exe`).
- Git for Windows on `PATH` (the script also accepts
  `C:\Program Files\Git\cmd\git.exe`).
- uv on `PATH` (or at `%USERPROFILE%\.local\bin\uv.exe`). The Flet CLI itself
  comes from the project environment: the script runs `uv sync --frozen`
  first, then `uv run flet build windows`.
- Visual Studio with the "Desktop development with C++" workload. The Flet
  Windows build uses the Flutter/Windows C++ toolchain, so this workload must
  be present before `flet build windows` can succeed.
- Inno Setup 6 (provides `ISCC.exe`). Install with:

  ```powershell
  winget install --id JRSoftware.InnoSetup -e
  ```

  The build script looks for `ISCC.exe` on `PATH`, then under
  `%LOCALAPPDATA%\Programs\Inno Setup 6`, then under
  `%ProgramData%\Inno Setup 6`, then in the standard Program Files locations.
  If it is missing, the script stops before building anything (exit code 3).
- Optional, only for signed builds: the Windows SDK (`signtool.exe`, looked
  up under `C:\Program Files (x86)\Windows Kits\10\bin\*\x64\`) and a code
  signing certificate (a `.pfx` file or a certificate in the Windows
  certificate store, referenced by thumbprint).

## Build

From the repo root:

```powershell
powershell -ExecutionPolicy RemoteSigned -File tools\fastfast_client\build-windows.ps1
```

With a version (recommended; also stamped into the app by Flet):

```powershell
powershell -ExecutionPolicy RemoteSigned -File tools\fastfast_client\build-windows.ps1 -BuildVersion 1.2.3 -BuildNumber 42
```

Signed variants (pick one):

```powershell
powershell -ExecutionPolicy RemoteSigned -File tools\fastfast_client\build-windows.ps1 -BuildVersion 1.2.3 -Thumbprint <thumbprint>
powershell -ExecutionPolicy RemoteSigned -File tools\fastfast_client\build-windows.ps1 -BuildVersion 1.2.3 -CertPath C:\path\to\signing.pfx
```

The execution policy is the caller's decision; the script never changes it.
Signing uses SHA256 with a DigiCert timestamp by default (override with
`-TimestampUrl`; pass an empty string to skip timestamping).

What the script does, fail-fast at every gate:

1. Resolves the repo root from its own location (`tools\fastfast_client` up
   two levels) and requires `apps\fastfast_client` to exist.
2. Checks git, uv, signtool (optional), and `ISCC.exe` (required).
3. In `apps\fastfast_client`: `uv sync --frozen`,
   `python -m compileall -q src`, and `pytest -q` when a `tests` folder
   exists (skipped with a warning when it does not).
4. `flet build windows` (with `--build-version` / `--build-number` when
   given). Requires the built exe at the top level of `build\windows`; the
   discovered exe name is passed to Inno Setup, so start-menu shortcuts
   always point at the real exe.
5. Optional signing of all exe/dll files under `build\windows`.
6. Copies `installer.iss` to `apps\fastfast_client\installer.iss.tmp-build`
   and compiles that copy, so the relative `Source`/`OutputDir` paths in the
   `.iss` resolve against the project folder. The temporary copy is deleted
   afterwards - never edit or commit it. Output:
   `apps\fastfast_client\build\installer\fastfree-setup-<version>-setup.exe`.
7. Prints the setup exe SHA256 (`Get-FileHash`) and its Authenticode status
   (`Get-AuthenticodeSignature`). `NotSigned` is reported, never a failure.

Exit codes are distinct per gate and documented in the script header
(2 layout, 3 Inno missing, 4 git, 5 uv, 6 sync, 7 compileall, 8 pytest,
9 flet build, 10 exe not found, 11 signing, 12 ISCC compile, 13 output
missing).

## Unsigned builds - honest warning

Unless you pass `-CertPath` or `-Thumbprint` (and `signtool.exe` is present),
the build is UNSIGNED. That means:

- Windows SmartScreen shows "Windows protected your PC" on first run of the
  setup exe; the user must click "More info" then "Run anyway".
- The same applies to the installed app exe when launched.
- Do not describe an unsigned build as signed or trusted. The script prints
  `UNSIGNED build (SmartScreen warning expected)` and finishes with the
  Authenticode status `NotSigned` so the result is visible in every log.
- If signing parameters are given but `signtool.exe` is missing, the script
  fails (exit 11) instead of silently shipping unsigned.

## Update procedure (summary)

- Ship updates as a full-replace new setup exe built with a higher
  `-BuildVersion`. There is no delta/patch updater.
- The user simply runs the new setup exe over the existing install. Inno
  Setup recognises the upgrade via the fixed `AppId` in `installer.iss`
  (`48f8ceaf-80b8-4e0d-b526-e159c11a8f8b`) and updates in place;
  `CloseApplications=yes` closes a running client first.
- NEVER change the `AppId` after v1. A new AppId installs side-by-side as a
  different app and breaks upgrades (duplicate installs, orphaned data).
- Installs are per-user (`PrivilegesRequired=lowest`, no admin/UAC at
  install time). Runtime elevation, when needed, belongs to the app helper,
  not the installer.
- Uninstall removes only files under the install folder. User data under
  `%APPDATA%` is intentionally retained, so an upgrade/uninstall/reinstall
  cycle keeps the user's state. Delete that folder manually only when a
  full reset is wanted.

## Clean-room smoke checklist

Run all seven on a machine/VM that matches each description; record pass or
fail per item before release. Do not skip item 1.

1. Fresh, no redistributables: clean Windows VM without the Visual C++
   Redistributable. Install the setup exe, launch from the start menu. Pass:
   install completes with no admin prompt and the app opens (no missing-DLL
   errors). A missing-DLL failure here is a release blocker to fix in the
   bundle, not in the test machine.
2. Fresh, with redistributables: same flow on a machine that has the Visual
   C++ Redistributable installed. Pass: install and launch behave exactly as
   in item 1.
3. Upgrade keeps data: install an older version, create user state (sign in,
   change settings), then run the new setup exe over it. Pass: app shows the
   new version and the previous state in `%APPDATA%` is intact and usable.
4. Uninstall retains user data: uninstall, confirm the install folder is
   gone, then check `%APPDATA%`. Pass: program files removed, `%APPDATA%`
   data still present; reinstalling the same version sees the old state.
5. Per-user install: install while signed in as a standard (non-admin)
   user. Pass: no UAC/admin prompt at any point, install lands in the
   per-user Programs folder, start-menu shortcut launches the app.
6. Backend unreachable: block the network or stop the backend, then launch
   the app. Pass: the app shows a graceful connection-error state (no crash,
   no infinite hang), and recovers/retries normally once the backend is
   reachable again.
7. ARM note: on Windows on ARM the x64 installer runs only via emulation
   (if at all). Pass: record the actual result (runs under emulation, smoke
   basics OK, any slowdowns). Never claim native ARM support from this x64
   installer.

## Notes

- Assumed build layout: `build\windows\*.exe` at the top level of the Flet
  output folder (the whole folder is copied into the installer recursively).
- `installer.iss` is never compiled from this folder directly by the script;
  the `installer.iss.tmp-build` copy inside the project is the compiled
  file. If you compile by hand, copy `installer.iss` into
  `apps\fastfast_client` first or relative paths will not resolve.
- No registry secrets, no auto-elevation, and no network access are part of
  the installer. The installer only copies files and creates shortcuts.
