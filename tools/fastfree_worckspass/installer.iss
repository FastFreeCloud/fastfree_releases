; FastFree Worckspass - Inno Setup 6 installer script.
; Structure mirrors tools\fastfast_client\installer.iss (FastFree Setup).
; The release workflow copies this file to apps\fastfree_worckspass\installer.iss.tmp-ci
; and compiles THAT copy, so every relative path below resolves against the
; project folder (apps\fastfree_worckspass), not against this tools folder:
;   Source "build\windows\*"  -> apps\fastfree_worckspass\build\windows\*
;   OutputDir build\installer -> apps\fastfree_worckspass\build\installer\
; If you compile this file by hand, first copy it into apps\fastfree_worckspass
; (same relative layout) or the Source and OutputDir paths will not resolve.
; AppId is the once-only identity of this application: NEVER change it after v1.

#ifndef MyAppVersion
#define MyAppVersion "0.1.0"
#endif

#ifndef AppExeName
; Fallback for direct manual compiles only. The release workflow always passes
; /DAppExeName=<exe discovered at the top level of build\windows>, so the
; shortcuts and uninstall icon follow the real built exe name.
#define AppExeName "fastfree_worckspass.exe"
#endif

[Setup]
; AppId is the once-only identity of this application. Windows uses it to
; recognise upgrades of an existing install. NEVER change it after v1;
; a new AppId would install side-by-side and break the update procedure.
AppId={{7315e1e0-3a16-409c-92db-aecf89bda62a}
AppName=FastFree Worckspass
AppVersion={#MyAppVersion}
AppVerName=FastFree Worckspass {#MyAppVersion}
AppPublisher=FastFree
; Per-user install by default: no administrator rights and no UAC prompt at
; install time. With PrivilegesRequired=lowest, {autopf} resolves to the
; per-user Programs folder of the current user. Runtime elevation, when ever
; needed, is handled by the application helper, never by this installer.
PrivilegesRequired=lowest
DefaultDirName={autopf}\FastFree\Worckspass
DefaultGroupName=FastFree\Worckspass
DisableProgramGroupPage=yes
OutputDir=build\installer
OutputBaseFilename=fastfree-worckspass-{#MyAppVersion}-setup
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
Name: "{group}\FastFree Worckspass"; Filename: "{app}\{#AppExeName}"

[Run]
Filename: "{app}\{#AppExeName}"; Description: "{cm:LaunchProgram,FastFree Worckspass}"; Flags: nowait postinstall skipifsilent
