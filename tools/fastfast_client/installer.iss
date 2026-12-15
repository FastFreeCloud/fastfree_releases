; FastFree Setup - Inno Setup 6 installer script.
; build-windows.ps1 copies this file to apps\fastfast_client\installer.iss.tmp-build
; and compiles THAT copy, so every relative path below resolves against the
; project folder (apps\fastfast_client), not against this tools folder:
;   Source "build\windows\*"  -> apps\fastfast_client\build\windows\*
;   OutputDir build\installer -> apps\fastfast_client\build\installer\
; If you compile this file by hand, first copy it into apps\fastfast_client
; (same relative layout) or the Source and OutputDir paths will not resolve.

#ifndef MyAppVersion
#define MyAppVersion "0.1.0"
#endif

#ifndef AppExeName
; Fallback for direct manual compiles only. build-windows.ps1 always passes
; /DAppExeName=<exe discovered at the top level of build\windows>, so the
; shortcuts and uninstall icon follow the real built exe name.
#define AppExeName "fastfree-setup.exe"
#endif

[Setup]
; AppId is the once-only identity of this application. Windows uses it to
; recognise upgrades of an existing install. NEVER change it after v1;
; a new AppId would install side-by-side and break the update procedure.
AppId={{48f8ceaf-80b8-4e0d-b526-e159c11a8f8b}
AppName=FastFree Setup
AppVersion={#MyAppVersion}
AppVerName=FastFree Setup {#MyAppVersion}
AppPublisher=FastFree
; Per-user install by default: no administrator rights and no UAC prompt at
; install time. With PrivilegesRequired=lowest, {autopf} resolves to the
; per-user Programs folder of the current user. Runtime elevation, when ever
; needed, is handled by the application helper, never by this installer.
PrivilegesRequired=lowest
DefaultDirName={autopf}\FastFree\Setup
DefaultGroupName=FastFree\Setup
DisableProgramGroupPage=yes
OutputDir=build\installer
OutputBaseFilename=fastfree-setup-{#MyAppVersion}-setup
; lzma2 with solid compression: smaller setup exe, slightly longer compile.
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesInstallIn64BitMode=x64compatible
CloseApplications=yes
RestartApplications=no
UninstallDisplayIcon={app}\{#AppExeName}
SetupLogging=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Files]
; The whole Flet build output, verbatim. No per-file registry data and no
; secrets are installed; user data under %APPDATA% is never touched here.
Source: "build\windows\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\FastFree Setup"; Filename: "{app}\{#AppExeName}"

[Run]
Filename: "{app}\{#AppExeName}"; Description: "{cm:LaunchProgram,FastFree Setup}"; Flags: nowait postinstall skipifsilent
