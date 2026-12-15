<#
.SYNOPSIS
    Builds the FastFree Setup Windows app and its Inno Setup installer.

.DESCRIPTION
    PowerShell 5.1 compatible (no null-coalescing operator, no ternary operator,
    no parallel pipeline operators). Fail-fast: every gate prints a message and
    stops the build with a distinct exit code.

    Steps:
      1. Resolve the repo root from this script location (tools\fastfast_client
         ..\..) and require apps\fastfast_client to exist.
      2. Prerequisites: git, uv (required), signtool (optional), ISCC.exe
         (required, Inno Setup 6). A missing Inno Setup stops here with
         install instructions instead of failing late after a long build.
      3. In the project folder: uv sync --frozen, compileall, pytest -q when a
         tests folder exists (skip with warning when it does not).
      4. uv run flet build windows, optionally passing --build-version and
         --build-number. The build\windows folder must contain the built .exe
         at its top level; the discovered exe name is passed to Inno Setup.
      5. Optional Authenticode signing of the exe and dll files when
         -CertPath or -Thumbprint is given. Without signing parameters the
         build stays UNSIGNED.
      6. Copy installer.iss into the project folder as installer.iss.tmp-build
         and compile that copy with ISCC.exe, producing
         build\installer\fastfree-setup-<version>-setup.exe. The temporary
         copy is removed afterwards; never edit or commit it.
      7. Print the SHA256 hash and the Authenticode status of the setup exe.
         A NotSigned status is reported only and never fails the build.

    Exit codes:
      0  success
      2  layout error (project folder or installer.iss missing)
      3  Inno Setup compiler ISCC.exe not found
      4  git not found or git --version failed
      5  uv not found or uv --version failed
      6  uv sync --frozen failed
      7  python -m compileall failed
      8  pytest failed
      9  flet build windows failed
      10 built exe not found at the top level of build\windows
      11 signing requested but signtool missing, or a signtool call failed
      12 ISCC.exe compilation failed
      13 setup exe not found under build\installer after ISCC ran

.NOTES
    Caller decides the execution policy; this script never changes it.
    If needed, run it as:
      powershell -ExecutionPolicy RemoteSigned -File tools\fastfast_client\build-windows.ps1
    Examples:
      powershell -ExecutionPolicy RemoteSigned -File tools\fastfast_client\build-windows.ps1 -BuildVersion 1.2.3 -BuildNumber 42
      powershell -ExecutionPolicy RemoteSigned -File tools\fastfast_client\build-windows.ps1 -BuildVersion 1.2.3 -Thumbprint <thumbprint-from-cert-store>
      powershell -ExecutionPolicy RemoteSigned -File tools\fastfast_client\build-windows.ps1 -BuildVersion 1.2.3 -CertPath C:\path\to\signing.pfx
#>
param(
    [string]$BuildVersion,
    [string]$BuildNumber,
    [string]$CertPath,
    [string]$Thumbprint,
    [string]$TimestampUrl = 'http://timestamp.digicert.com'
)

$ErrorActionPreference = 'Stop'

$script:PushedLocation = $false
$script:TempIssPath = $null
# Default must stay in sync with the MyAppVersion fallback in installer.iss.
$script:DefaultAppVersion = '0.1.0'

function Stop-Build {
    param(
        [int]$ExitCode,
        [string]$Message
    )
    Write-Host ''
    Write-Host "ERROR: $Message" -ForegroundColor Red
    Write-Host "Build stopped. Exit code: $ExitCode" -ForegroundColor Red
    if ($script:PushedLocation) {
        Pop-Location
        $script:PushedLocation = $false
    }
    if (-not [string]::IsNullOrWhiteSpace($script:TempIssPath)) {
        if (Test-Path -LiteralPath $script:TempIssPath -PathType Leaf) {
            Remove-Item -LiteralPath $script:TempIssPath -Force -ErrorAction SilentlyContinue
        }
        $script:TempIssPath = $null
    }
    exit $ExitCode
}

function Assert-NativeOk {
    param(
        [int]$ExitCode,
        [string]$StepName
    )
    if ($LASTEXITCODE -ne 0) {
        Stop-Build -ExitCode $ExitCode -Message "$StepName failed with exit code $LASTEXITCODE."
    }
}

function Resolve-Tool {
    param(
        [string]$CommandName,
        [string[]]$FallbackPaths
    )
    $cmd = Get-Command -Name $CommandName -ErrorAction SilentlyContinue
    if ($null -ne $cmd) {
        if (-not [string]::IsNullOrWhiteSpace($cmd.Source)) {
            return $cmd.Source
        }
    }
    foreach ($candidate in $FallbackPaths) {
        if (-not [string]::IsNullOrWhiteSpace($candidate)) {
            if (Test-Path -LiteralPath $candidate -PathType Leaf) {
                return $candidate
            }
        }
    }
    return $null
}

function Resolve-SignTool {
    $pattern = 'C:\Program Files (x86)\Windows Kits\10\bin\*\x64\signtool.exe'
    $found = Get-ChildItem -Path $pattern -File -ErrorAction SilentlyContinue |
        Sort-Object -Property FullName -Descending |
        Select-Object -First 1
    if ($null -ne $found) {
        return $found.FullName
    }
    return $null
}

Write-Host '== FastFree Setup Windows build =='

# ---------------------------------------------------------------------------
# Step 1: repo layout. This script lives in tools\fastfast_client, so the
# repo root is two levels up from the script folder.
# ---------------------------------------------------------------------------
$ScriptDir = $PSScriptRoot
if ([string]::IsNullOrWhiteSpace($ScriptDir)) {
    $ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
}
$RepoRoot = [System.IO.Path]::GetFullPath((Join-Path $ScriptDir '..\..'))
$ProjectDir = Join-Path $RepoRoot 'apps\fastfast_client'
$SourceIss = Join-Path $ScriptDir 'installer.iss'

Write-Host "Repo root : $RepoRoot"
Write-Host "Project   : $ProjectDir"

if (-not (Test-Path -LiteralPath $ProjectDir -PathType Container)) {
    Stop-Build -ExitCode 2 -Message "Project folder not found: $ProjectDir. The apps\fastfast_client scaffold must exist before this build can run. Nothing was built."
}
if (-not (Test-Path -LiteralPath $SourceIss -PathType Leaf)) {
    Stop-Build -ExitCode 2 -Message "Installer script not found: $SourceIss. Expected installer.iss next to build-windows.ps1 in tools\fastfast_client."
}

# ---------------------------------------------------------------------------
# Step 2: prerequisites. git and uv are required; signtool is optional;
# ISCC.exe (Inno Setup 6) is required and checked now, before any long build.
# ---------------------------------------------------------------------------
Write-Host ''
Write-Host '[2/7] Checking prerequisites...'

$GitExe = Resolve-Tool -CommandName 'git' -FallbackPaths @('C:\Program Files\Git\cmd\git.exe')
if ($null -eq $GitExe) {
    Stop-Build -ExitCode 4 -Message 'git not found on PATH and the fallback C:\Program Files\Git\cmd\git.exe is missing. Install Git for Windows or add git to PATH, then rerun.'
}
& $GitExe --version
Assert-NativeOk -ExitCode 4 -StepName 'git --version'
Write-Host "git      : $GitExe"

$uvFallback = Join-Path $env:USERPROFILE '.local\bin\uv.exe'
$UvExe = Resolve-Tool -CommandName 'uv' -FallbackPaths @($uvFallback)
if ($null -eq $UvExe) {
    Stop-Build -ExitCode 5 -Message "uv not found on PATH and the fallback $uvFallback is missing. Install uv (see https://docs.astral.sh/uv/getting-started/installation/) or add uv to PATH, then rerun."
}
& $UvExe --version
Assert-NativeOk -ExitCode 5 -StepName 'uv --version'
Write-Host "uv       : $UvExe"

# Flutter: `flet build windows` needs a Flutter SDK on PATH (matching the
# version Flet requires). On this machine Flutter lives in the repo-local
# FVM install (.fvm\flutter_sdk\bin) and git may also be off PATH in old
# shells, both of which make Flet fall into its interactive prompt. Put
# both on this session's PATH and force UTF-8 Python output so Rich does
# not crash on the cp1252 legacy console renderer.
$env:PYTHONUTF8 = '1'
$flutterCmd = Get-Command flutter -ErrorAction SilentlyContinue
$flutterBinDir = $null
if ($null -ne $flutterCmd) {
    $flutterBinDir = Split-Path -Parent $flutterCmd.Source
}
else {
    $fvmFlutter = Join-Path $RepoRoot '.fvm\flutter_sdk\bin\flutter.bat'
    if (Test-Path -LiteralPath $fvmFlutter -PathType Leaf) {
        $flutterBinDir = Split-Path -Parent $fvmFlutter
    }
}
if (-not [string]::IsNullOrWhiteSpace($flutterBinDir)) {
    $env:PATH = "$flutterBinDir;$env:PATH"
    Write-Host "flutter  : $flutterBinDir\flutter.bat (added to PATH for this build)"
}
else {
    Write-Warning 'flutter not found on PATH and no repo-local FVM flutter at .fvm\flutter_sdk\bin\flutter.bat; flet build windows will fail at step 4.'
}
$gitBinDir = Split-Path -Parent $GitExe
if ($env:PATH -notlike "*$gitBinDir*") {
    $env:PATH = "$gitBinDir;$env:PATH"
}

$SignToolExe = Resolve-SignTool
if ($null -eq $SignToolExe) {
    Write-Warning 'signtool.exe not found under the Windows SDK (C:\Program Files (x86)\Windows Kits\10\bin\*\x64\). Code signing is optional; without it this build stays UNSIGNED.'
}
else {
    Write-Host "signtool : $SignToolExe"
}

$localAppIscc = Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe'
$programDataIscc = $null
if (-not [string]::IsNullOrWhiteSpace($env:ProgramData)) {
    $programDataIscc = Join-Path $env:ProgramData 'Inno Setup 6\ISCC.exe'
}
$IsccExe = Resolve-Tool -CommandName 'ISCC.exe' -FallbackPaths @(
    $localAppIscc,
    $programDataIscc,
    'C:\Program Files\Inno Setup 6\ISCC.exe',
    'C:\Program Files (x86)\Inno Setup 6\ISCC.exe'
)
if ($null -eq $IsccExe) {
    Write-Host ''
    Write-Host 'ERROR: Inno Setup 6 compiler (ISCC.exe) not found.' -ForegroundColor Red
    Write-Host 'Install it with: winget install --id JRSoftware.InnoSetup -e'
    Write-Host 'Or download Inno Setup 6 from https://jrsoftware.org/isdl.php and rerun this script.'
    Stop-Build -ExitCode 3 -Message 'Inno Setup 6 (ISCC.exe) is missing; see the install hint above. The app build was not started.'
}
Write-Host "ISCC     : $IsccExe"

# ---------------------------------------------------------------------------
# Step 3: dependencies, byte-compile check, and tests inside the project.
# ---------------------------------------------------------------------------
Write-Host ''
Write-Host '[3/7] Syncing dependencies and running checks...'
Push-Location -LiteralPath $ProjectDir
$script:PushedLocation = $true

& $UvExe sync --frozen
Assert-NativeOk -ExitCode 6 -StepName 'uv sync --frozen'

& $UvExe run python -m compileall -q src
Assert-NativeOk -ExitCode 7 -StepName 'python -m compileall -q src'

$TestsDir = Join-Path $ProjectDir 'tests'
if (Test-Path -LiteralPath $TestsDir -PathType Container) {
    # Use a fresh per-run basetemp inside the project: the shared
    # %TEMP%\pytest-of-<user> folder can be locked/ACL-denied on this
    # machine (WinError 5 at fixture setup), which fails tests that
    # only need tmp_path. A unique folder under build\ avoids that.
    $PytestBaseTemp = Join-Path $ProjectDir ("build\pytest-tmp-" + $PID)
    New-Item -ItemType Directory -Force -Path (Split-Path $PytestBaseTemp -Parent) | Out-Null
    & $UvExe run pytest -q "--basetemp=$PytestBaseTemp"
    Assert-NativeOk -ExitCode 8 -StepName 'pytest -q'
}
else {
    Write-Warning "SKIP: tests folder not found at $TestsDir - pytest skipped (warning only, not a failure)."
}

# ---------------------------------------------------------------------------
# Step 4: Flet Windows build, then verify the built exe at top level.
# ---------------------------------------------------------------------------
Write-Host ''
Write-Host '[4/7] Building the Windows app with Flet...'

$fletArgs = @('run', 'flet', 'build', 'windows', '--yes')
if (-not [string]::IsNullOrWhiteSpace($BuildVersion)) {
    $fletArgs += '--build-version'
    $fletArgs += $BuildVersion
}
if (-not [string]::IsNullOrWhiteSpace($BuildNumber)) {
    $fletArgs += '--build-number'
    $fletArgs += $BuildNumber
}
& $UvExe @fletArgs
Assert-NativeOk -ExitCode 9 -StepName 'flet build windows'

$BuildWindowsDir = Join-Path $ProjectDir 'build\windows'
if (-not (Test-Path -LiteralPath $BuildWindowsDir -PathType Container)) {
    Stop-Build -ExitCode 10 -Message "Flet build output folder not found: $BuildWindowsDir. The expected layout is build\windows with the app exe at its top level."
}
$exeCandidates = @(Get-ChildItem -LiteralPath $BuildWindowsDir -Filter '*.exe' -File)
if ($exeCandidates.Count -eq 0) {
    Stop-Build -ExitCode 10 -Message "No exe found at the top level of $BuildWindowsDir. Expected layout: build\windows\*.exe. Check the flet build output before rerunning."
}
$BuiltExe = $null
foreach ($candidate in $exeCandidates) {
    if ($candidate.Name -like '*fastfree-setup*') {
        $BuiltExe = $candidate
        break
    }
}
if ($null -eq $BuiltExe) {
    $BuiltExe = $exeCandidates[0]
}
$BuiltExeName = $BuiltExe.Name
Write-Host "Built exe: $($BuiltExe.FullName)"

# ---------------------------------------------------------------------------
# Step 5: optional Authenticode signing of exe and dll files.
# Explicit certificate selection only: /f <pfx> for -CertPath, or
# /sha1 <thumbprint> for -Thumbprint. (signtool /a auto-select is not used,
# so the signing identity is deterministic.)
# ---------------------------------------------------------------------------
Write-Host ''
Write-Host '[5/7] Signing (optional)...'

$SigningRequested = (-not [string]::IsNullOrWhiteSpace($CertPath)) -or (-not [string]::IsNullOrWhiteSpace($Thumbprint))
if ($SigningRequested) {
    if ($null -eq $SignToolExe) {
        Stop-Build -ExitCode 11 -Message 'Signing was requested (-CertPath or -Thumbprint) but signtool.exe was not found. Install the Windows SDK, or omit the signing parameters to produce an UNSIGNED build on purpose.'
    }
    $signBaseArgs = @('sign', '/fd', 'SHA256')
    if (-not [string]::IsNullOrWhiteSpace($Thumbprint)) {
        $signBaseArgs += '/sha1'
        $signBaseArgs += $Thumbprint
    }
    else {
        $signBaseArgs += '/f'
        $signBaseArgs += $CertPath
    }
    if (-not [string]::IsNullOrWhiteSpace($TimestampUrl)) {
        $signBaseArgs += '/tr'
        $signBaseArgs += $TimestampUrl
        $signBaseArgs += '/td'
        $signBaseArgs += 'SHA256'
    }
    $filesToSign = @(Get-ChildItem -LiteralPath $BuildWindowsDir -Recurse -File |
        Where-Object { $_.Extension -eq '.exe' -or $_.Extension -eq '.dll' })
    if ($filesToSign.Count -eq 0) {
        Stop-Build -ExitCode 11 -Message "Signing was requested but no exe or dll files were found under $BuildWindowsDir. Nothing was signed."
    }
    foreach ($fileToSign in $filesToSign) {
        Write-Host "signing: $($fileToSign.FullName)"
        & $SignToolExe @signBaseArgs $fileToSign.FullName
        if ($LASTEXITCODE -ne 0) {
            Stop-Build -ExitCode 11 -Message "signtool failed with exit code $LASTEXITCODE for $($fileToSign.FullName). Check the certificate, its password or store entry, and the timestamp URL."
        }
    }
}
else {
    Write-Host 'UNSIGNED build (SmartScreen warning expected)'
    Write-Host 'No -CertPath or -Thumbprint was supplied, so no files are signed. Pass one of them to produce a signed build.'
}

# ---------------------------------------------------------------------------
# Step 6: compile the installer. installer.iss is copied into the project
# folder as installer.iss.tmp-build and that copy is compiled, so the
# relative paths inside the .iss (build\windows for Source, build\installer
# for OutputDir) resolve against the project folder regardless of the
# original location in tools\fastfast_client. The copy is deleted after.
# ---------------------------------------------------------------------------
Write-Host ''
Write-Host '[6/7] Compiling the Inno Setup installer...'

$EffectiveVersion = $script:DefaultAppVersion
if (-not [string]::IsNullOrWhiteSpace($BuildVersion)) {
    $EffectiveVersion = $BuildVersion
}

$TempIssPath = Join-Path $ProjectDir 'installer.iss.tmp-build'
$script:TempIssPath = $TempIssPath
Copy-Item -LiteralPath $SourceIss -Destination $TempIssPath -Force

$isccArgs = @()
$isccArgs += "/DMyAppVersion=$EffectiveVersion"
$isccArgs += "/DAppExeName=$BuiltExeName"
$isccArgs += $TempIssPath
& $IsccExe @isccArgs
if ($LASTEXITCODE -ne 0) {
    Stop-Build -ExitCode 12 -Message "ISCC.exe failed with exit code $LASTEXITCODE while compiling $TempIssPath. See the Inno Setup output above."
}
Remove-Item -LiteralPath $TempIssPath -Force -ErrorAction SilentlyContinue
$script:TempIssPath = $null

$InstallerOutDir = Join-Path $ProjectDir 'build\installer'
$ExpectedSetupName = "fastfree-setup-$EffectiveVersion-setup.exe"
$ExpectedSetupPath = Join-Path $InstallerOutDir $ExpectedSetupName
$SetupExe = $null
if (Test-Path -LiteralPath $ExpectedSetupPath -PathType Leaf) {
    $SetupExe = Get-Item -LiteralPath $ExpectedSetupPath
}
else {
    $foundSetups = @(Get-ChildItem -LiteralPath $InstallerOutDir -Filter 'fastfree-setup-*-setup.exe' -File -ErrorAction SilentlyContinue |
        Sort-Object -Property LastWriteTime -Descending)
    if ($foundSetups.Count -gt 0) {
        $SetupExe = $foundSetups[0]
        Write-Warning "Expected installer $ExpectedSetupPath not found; using the newest matching installer $($SetupExe.FullName) instead."
    }
    else {
        Stop-Build -ExitCode 13 -Message "Setup exe not found under $InstallerOutDir after ISCC ran (expected $ExpectedSetupName). Nothing was hashed or reported as a result."
    }
}

Pop-Location
$script:PushedLocation = $false

# ---------------------------------------------------------------------------
# Step 7: report hash and signature status. NotSigned never fails the build.
# ---------------------------------------------------------------------------
Write-Host ''
Write-Host '[7/7] Installer result:'
$hash = Get-FileHash -LiteralPath $SetupExe.FullName -Algorithm SHA256
$sig = Get-AuthenticodeSignature -LiteralPath $SetupExe.FullName
Write-Host "Installer         : $($SetupExe.FullName)"
Write-Host "SHA256            : $($hash.Hash)"
Write-Host "Signature status  : $($sig.Status)"
Write-Host "Signature message : $($sig.StatusMessage)"
if ($sig.Status -eq 'NotSigned') {
    Write-Host 'Note: this installer is NotSigned, so Windows SmartScreen will warn on first run. This is expected for unsigned builds and does not fail this script.'
}
Write-Host 'Build finished successfully.'
exit 0
