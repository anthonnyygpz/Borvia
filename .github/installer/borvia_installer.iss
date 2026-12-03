#ifndef MyAppVersion
  #define MyAppVersion "0.1.0"
#endif

#ifndef SourceDir
  #define SourceDir "..\..\build\windows"
#endif

#ifndef OutputDir
  #define OutputDir "..\..\build\installer"
#endif

#ifndef OutputBaseFilename
  #define OutputBaseFilename "Borvia-Setup"
#endif

[Setup]
AppId={{B8F4E2A1-6C3D-4A9E-9F12-7D8B5C4E3A21}}
AppName=Borvia
AppVersion={#MyAppVersion}
AppVerName=Borvia {#MyAppVersion}
AppPublisher=Borvia
VersionInfoVersion={#MyAppVersion}
DefaultDirName={autopf}\Borvia
DefaultGroupName=Borvia
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir={#OutputDir}
OutputBaseFilename={#OutputBaseFilename}
SetupIconFile=..\..\Borvia-Icon.ico
UninstallDisplayIcon={app}\Borvia.exe
Compression=lzma2/fast
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Borvia"; Filename: "{app}\Borvia.exe"
Name: "{autodesktop}\Borvia"; Filename: "{app}\Borvia.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\Borvia.exe"; Description: "{cm:LaunchProgram,Borvia}"; Flags: nowait postinstall skipifsilent
