; =============================================================================
; Flutter Go — Windows installer (Inno Setup 6)
; =============================================================================
; Build (after `scripts/build_windows.ps1` has produced cli\fluttergo\build\fluttergo.exe):
;   ISCC.exe /DAppVersion=0.8.0 installer\fluttergo.iss
; Output:
;   dist\FlutterGo-Setup-<AppVersion>.exe
;
; Design notes:
;  - Installs per-user (no Administrator required): {localappdata}\Programs\FlutterGo
;  - PATH integration is an explicit, user-selectable task (checked by default).
;    It edits the USER PATH only (HKCU\Environment), never the system PATH.
;  - Duplicate PATH entries are avoided (checked in Pascal code below).
;  - ChangesEnvironment=yes broadcasts WM_SETTINGCHANGE so new shells pick up
;    the PATH. Already-open terminals must be reopened (documented in README).
;  - Uninstall removes the PATH entry it added and deletes installed files.
; =============================================================================

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif

#define AppName "Flutter Go"
#define AppExeName "fluttergo.exe"
#define AppPublisher "Flutter Go"
#define AppURL "https://github.com/emstronglezin-cmd/fluttergo"

[Setup]
AppId={{7F3D9A52-1B7C-4E7D-9C1E-8A4B2D6C0E9F}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppPublisher}
AppPublisherURL={#AppURL}
AppSupportURL={#AppURL}/issues
AppUpdatesURL={#AppURL}/releases
DefaultDirName={localappdata}\Programs\FlutterGo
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
UninstallDisplayIcon={app}\{#AppExeName}
VersionInfoVersion={#AppVersion}
VersionInfoDescription=Flutter Go CLI installer
SetupLogging=yes

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "french"; MessagesFile: "compiler:Languages\French.isl"

[Tasks]
Name: "addtopath"; Description: "Add Flutter Go to PATH (recommended — makes 'fluttergo' available in PowerShell and CMD)"; GroupDescription: "PATH integration:"
Name: "startmenu"; Description: "Create a Start Menu shortcut (opens PowerShell with Flutter Go ready)"; GroupDescription: "Shortcuts:"; Flags: unchecked

[Files]
Source: "..\cli\fluttergo\build\{#AppExeName}"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\README.md"; DestDir: "{app}"; DestName: "README.md"; Flags: ignoreversion
Source: "..\LICENSE"; DestDir: "{app}"; DestName: "LICENSE.txt"; Flags: ignoreversion

[Icons]
Name: "{userprograms}\Flutter Go"; Filename: "powershell.exe"; Parameters: "-NoExit -Command ""& '{app}\{#AppExeName}' --version; Write-Host 'Type: fluttergo doctor'"""; WorkingDir: "{app}"; Tasks: startmenu

[Run]
Filename: "{app}\{#AppExeName}"; Parameters: "--version"; Flags: runhidden postinstall skipifsilent; Description: "Verify installation (fluttergo --version)"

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
  begin
    if WizardIsTaskSelected('addtopath') then
      AddDirToUserPath(ExpandConstant('{app}'));
  end;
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
      'Flutter Go has been installed.' + #13#10 + #13#10 +
      'Open a NEW PowerShell or CMD window, then run:' + #13#10 +
      '    fluttergo --version' + #13#10 +
      '    fluttergo doctor' + #13#10 + #13#10 +
      'Note: terminals that were already open must be restarted to pick up the new PATH.';
  end;
end;
