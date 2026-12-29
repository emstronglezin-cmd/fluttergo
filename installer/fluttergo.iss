; =============================================================================
; Flutter Go - Windows installer (Inno Setup 6)
; =============================================================================
; Build (after `scripts/build_windows.ps1` has produced cli\fluttergo\build\fluttergo.exe):
;   ISCC.exe /DAppVersion=<version> installer\fluttergo.iss
; Output:
;   dist\FlutterGo-Setup-<AppVersion>.exe
;
; Design notes:
;  - Installs per-user (no Administrator required): {localappdata}\Programs\FlutterGo
;  - PATH integration is AUTOMATIC (no checkbox, nothing to choose): the
;    installer always registers {app} in the USER PATH (HKCU\Environment),
;    never the system PATH.
;  - Duplicate PATH entries are avoided (checked in Pascal code below).
;  - A Start Menu shortcut is created by default (can be unchecked).
;  - fluttergo.exe is verified hidden right after install (--version).
;  - ChangesEnvironment=yes broadcasts WM_SETTINGCHANGE so new shells pick up
;    the PATH. Already-open terminals must be reopened (documented in README).
;  - Uninstall removes the PATH entry it added and deletes installed files.
; =============================================================================

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif

#define AppName "Flutter Go"
#define AppExeName "fluttergo.exe"
#define GuiExeName "fluttergo_desktop.exe"
#define AppPublisher "Flutter Go"
#define AppURL "https://github.com/emstronglezin-cmd/fluttergo"

[Setup]
AppId={{7F3D9A52-1B7C-4E7D-9C1E-8A4B2D6C0E9F}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} Desktop {#AppVersion}
AppPublisher={#AppPublisher}
AppPublisherURL={#AppURL}
AppSupportURL={#AppURL}/issues
AppUpdatesURL={#AppURL}/releases
DefaultDirName={localappdata}\Programs\FlutterGo
SetupIconFile=..\brand\fluttergo.ico
DisableProgramGroupPage=yes
; Per-user install: no admin privileges required.
PrivilegesRequired=lowest
OutputDir=..\dist
OutputBaseFilename=FlutterGo-Setup-{#AppVersion}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ChangesEnvironment=yes
UninstallDisplayName={#AppName} {#AppVersion}
UninstallDisplayIcon={app}\gui\{#GuiExeName}
VersionInfoVersion={#AppVersion}
VersionInfoDescription=Flutter Go installer
SetupLogging=yes
; Let Windows report files still open so the uninstaller is not silently
; blocked by a lingering handle (e.g. an editor or a shell in {app}).
CloseApplications=yes
RestartApplications=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "french"; MessagesFile: "compiler:Languages\French.isl"

[Tasks]
Name: "startmenu"; Description: "Create a Start Menu shortcut (opens PowerShell with Flutter Go ready)"; GroupDescription: "Shortcuts:"
Name: "desktopicon"; Description: "Create a Desktop shortcut for Flutter Go Desktop"; GroupDescription: "Shortcuts:"; Flags: checkedonce

[Files]
Source: "..\cli\fluttergo\build\{#AppExeName}"; DestDir: "{app}"; Flags: ignoreversion
; Flutter Go Desktop (GUI) - full Release bundle (exe + flutter_windows.dll + data)
Source: "..\gui\build\windows\x64\runner\Release\*"; DestDir: "{app}\gui"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\README.md"; DestDir: "{app}"; DestName: "README.md"; Flags: ignoreversion
Source: "..\LICENSE"; DestDir: "{app}"; DestName: "LICENSE.txt"; Flags: ignoreversion

[Icons]
; IconFilename is always set explicitly to the Flutter Go icon installed with
; the app, so no shortcut can fall back to a generic or foreign icon.
Name: "{userprograms}\Flutter Go"; Filename: "powershell.exe"; Parameters: "-NoExit -Command ""& '{app}\{#AppExeName}' --version; Write-Host 'Type: fluttergo doctor'"""; WorkingDir: "{app}"; Tasks: startmenu; IconFilename: "{app}\gui\{#GuiExeName}"; IconIndex: 0

Name: "{userprograms}\Flutter Go Desktop"; Filename: "{app}\gui\{#GuiExeName}"; WorkingDir: "{app}\gui"; Tasks: startmenu; IconFilename: "{app}\gui\{#GuiExeName}"; IconIndex: 0
Name: "{autodesktop}\Flutter Go Desktop"; Filename: "{app}\gui\{#GuiExeName}"; WorkingDir: "{app}\gui"; Tasks: desktopicon; IconFilename: "{app}\gui\{#GuiExeName}"; IconIndex: 0
[Run]
Filename: "{app}\{#AppExeName}"; Parameters: "--version"; Flags: runhidden postinstall skipifsilent; Description: "Verify installation (fluttergo --version)"

Filename: "{app}\gui\{#GuiExeName}"; Parameters: "--smoke-test"; Flags: runhidden postinstall skipifsilent; Description: "Verify Flutter Go Desktop (--smoke-test)"
[UninstallDelete]
; Explicit removal: the uninstaller must leave nothing behind, including the
; CLI binary itself. Without these lines an open handle (terminal sitting in
; the install dir, antivirus scan) can leave fluttergo.exe orphaned with no
; error shown to the user.
Type: files; Name: "{app}\{#AppExeName}"
Type: filesandordirs; Name: "{app}\gui"
Type: files; Name: "{app}\README.md"
Type: files; Name: "{app}\LICENSE.txt"
Type: dirifempty; Name: "{app}"

[Code]
const
  EnvKey = 'Environment';

function GetUserPath(): string;
begin
  if not RegQueryStringValue(HKEY_CURRENT_USER, EnvKey, 'Path', Result) then
    Result := '';
end;

// Returns True if Dir is already present in the user's PATH (case-insensitive,
// tolerant of trailing backslashes).
function PathContains(const PathValue, Dir: string): Boolean;
var
  Normalized, NormDir: string;
begin
  Normalized := ';' + Lowercase(PathValue) + ';';
  NormDir := Lowercase(RemoveBackslashUnlessRoot(Dir));
  Result :=
    (Pos(';' + NormDir + ';', Normalized) > 0) or
    (Pos(';' + NormDir + '\;', Normalized) > 0);
end;

procedure AddDirToUserPath(const Dir: string);
var
  PathValue: string;
begin
  PathValue := GetUserPath();
  if PathContains(PathValue, Dir) then
    Exit; // Avoid duplicate entries.
  if (PathValue <> '') and (Copy(PathValue, Length(PathValue), 1) <> ';') then
    PathValue := PathValue + ';';
  PathValue := PathValue + Dir;
  RegWriteExpandStringValue(HKEY_CURRENT_USER, EnvKey, 'Path', PathValue);
end;

procedure RemoveDirFromUserPath(const Dir: string);
var
  PathValue, NewPath, Item: string;
  Items: TStringList;
  I: Integer;
  NormDir: string;
begin
  PathValue := GetUserPath();
  if PathValue = '' then
    Exit;
  NormDir := Lowercase(RemoveBackslashUnlessRoot(Dir));
  Items := TStringList.Create;
  try
    Items.StrictDelimiter := True;
    Items.Delimiter := ';';
    Items.DelimitedText := PathValue;
    NewPath := '';
    for I := 0 to Items.Count - 1 do
    begin
      Item := Trim(Items[I]);
      if Item = '' then
        Continue;
      if Lowercase(RemoveBackslashUnlessRoot(Item)) = NormDir then
        Continue; // Drop our entry.
      if NewPath <> '' then
        NewPath := NewPath + ';';
      NewPath := NewPath + Item;
    end;
    RegWriteExpandStringValue(HKEY_CURRENT_USER, EnvKey, 'Path', NewPath);
  finally
    Items.Free;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
    AddDirToUserPath(ExpandConstant('{app}')); // Always: nothing to select.
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usPostUninstall then
    RemoveDirFromUserPath(ExpandConstant('{app}'));
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  if CurPageID = wpFinished then
  begin
    WizardForm.FinishedLabel.Caption :=
      'Flutter Go is ready.' + #13#10 + #13#10 +
      'fluttergo was added to your user PATH automatically.' + #13#10 +
      'Flutter Go Desktop was installed alongside it (Start Menu / Desktop shortcut).' + #13#10 +
      'Open a NEW PowerShell or CMD window (open windows keep the old PATH),' + #13#10 +
      'then just type:' + #13#10 + #13#10 +
      '    fluttergo doctor' + #13#10 + #13#10 +
      'or launch Flutter Go Desktop from the Start Menu.';
  end;
end;
