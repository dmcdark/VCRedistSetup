#define AppId "{7E2EDE57-7806-4829-AC20-3A571AD4E623}"
#define AppName "VCRedistSetup"
#define AppExeName "VCRedistSetup"
#define AppVersion "2026.1.0.0"
#define V14Version "14.50.35719.0"
#define AppPublisher "VCRedistSetup contributors"
#define AppCopyright "Copyright (c) 2024 YukiIsait"

[Setup]
AppId={{#AppId}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName}
AppPublisher={#AppPublisher}
AppCopyright={#AppCopyright}
VersionInfoVersion={#AppVersion}
VersionInfoCompany={#AppPublisher}
VersionInfoDescription={#AppName}
VersionInfoProductName={#AppName}
OutputBaseFilename={#AppExeName}
CreateAppDir=no
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=admin
Compression=lzma2/max
SolidCompression=yes
WizardStyle=classic
SetupLogging=yes
Uninstallable=no
SetupIconFile=Icon.ico

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Types]
Name: "Full"; Description: "Full"
Name: "Custom"; Description: "Custom"; Flags: iscustom
Name: "AMD64"; Description: "AMD64"; Check: Is64BitInstallMode
Name: "I386"; Description: "I386"

[Components]
Name: "x64_140"; Description: "Microsoft Visual C++ 2015-2022 Redistributable (x64)"; Types: Full AMD64; Check: Is64BitInstallMode
Name: "x86_140"; Description: "Microsoft Visual C++ 2015-2022 Redistributable (x86)"; Types: Full I386
Name: "x64_120"; Description: "Microsoft Visual C++ 2013 Redistributable (x64)"; Types: Full AMD64; Check: Is64BitInstallMode
Name: "x86_120"; Description: "Microsoft Visual C++ 2013 Redistributable (x86)"; Types: Full I386
Name: "x64_110"; Description: "Microsoft Visual C++ 2012 Redistributable (x64)"; Types: Full AMD64; Check: Is64BitInstallMode
Name: "x86_110"; Description: "Microsoft Visual C++ 2012 Redistributable (x86)"; Types: Full I386
Name: "x64_100"; Description: "Microsoft Visual C++ 2010 Redistributable (x64)"; Types: Full AMD64; Check: Is64BitInstallMode
Name: "x86_100"; Description: "Microsoft Visual C++ 2010 Redistributable (x86)"; Types: Full I386
Name: "x64_90"; Description: "Microsoft Visual C++ 2008 Redistributable (x64)"; Types: Full AMD64; Check: Is64BitInstallMode
Name: "x86_90"; Description: "Microsoft Visual C++ 2008 Redistributable (x86)"; Types: Full I386
Name: "x64_80"; Description: "Microsoft Visual C++ 2005 Redistributable (x64)"; Types: Full AMD64; Check: Is64BitInstallMode
Name: "x86_80"; Description: "Microsoft Visual C++ 2005 Redistributable (x86)"; Types: Full I386

[Files]
Source: "VCRedist\vcredist_80_2005_x64.exe"; Flags: dontcopy
Source: "VCRedist\vcredist_90_2008_x64.exe"; Flags: dontcopy
Source: "VCRedist\vcredist_100_2010_x64.exe"; Flags: dontcopy
Source: "VCRedist\vcredist_110_2012_x64.exe"; Flags: dontcopy
Source: "VCRedist\vcredist_120_2013_x64.exe"; Flags: dontcopy
Source: "VCRedist\vcredist_140_2015-2022_x64.exe"; Flags: dontcopy

Source: "VCRedist\vcredist_80_2005_x86.exe"; Flags: dontcopy
Source: "VCRedist\vcredist_90_2008_x86.exe"; Flags: dontcopy
Source: "VCRedist\vcredist_100_2010_x86.exe"; Flags: dontcopy
Source: "VCRedist\vcredist_110_2012_x86.exe"; Flags: dontcopy
Source: "VCRedist\vcredist_120_2013_x86.exe"; Flags: dontcopy
Source: "VCRedist\vcredist_140_2015-2022_x86.exe"; Flags: dontcopy

[Code]
var
    RestartRequired: Boolean;

function HasV14Version(const RootKey: Integer; const Architecture: String): Boolean;
var
    Key, Version: String;
    Installed: Cardinal;
    InstalledVersion, BundledVersion: Int64;
begin
    Key := 'SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\' + Architecture;
    Result := False;
    if not RegQueryDWordValue(RootKey, Key, 'Installed', Installed) or (Installed <> 1) then
        Exit;
    if not RegQueryStringValue(RootKey, Key, 'Version', Version) then
        Exit;
    if Copy(Version, 1, 1) = 'v' then
        Delete(Version, 1, 1);
    if StrToVersion(Version, InstalledVersion) and StrToVersion('{#V14Version}', BundledVersion) then
        Result := ComparePackedVersion(InstalledVersion, BundledVersion) >= 0;
end;

function V14AlreadyInstalled(const Architecture: String): Boolean;
begin
    Result := HasV14Version(HKLM32, Architecture);
    if (not Result) and (Architecture = 'x64') and IsWin64 then
        Result := HasV14Version(HKLM64, Architecture);
end;

function RunInstaller(const FileName, Parameters, WorkingDir: String): Integer;
begin
    if not Exec(FileName, Parameters, WorkingDir, SW_HIDE, ewWaitUntilTerminated, Result) then
        RaiseException(Format('Could not start %s (%d): %s', [ExtractFileName(FileName), Result, SysErrorMessage(Result)]));
    Log(Format('%s exited with code %d', [ExtractFileName(FileName), Result]));
end;

procedure InstallPackage(const Architecture, Generation, Year: String);
var
    FileName, Download, Folder, MSI, Parameters: String;
    ExitCode: Integer;
begin
    if not WizardIsComponentSelected(Architecture + '_' + Generation) then
        Exit;
    if (Architecture = 'x64') and (not Is64BitInstallMode) then
        Exit;
    if (Generation = '140') and V14AlreadyInstalled(Architecture) then
    begin
        Log('Keeping the installed v14 runtime for ' + Architecture);
        Exit;
    end;

    FileName := 'vcredist_' + Generation + '_' + Year + '_' + Architecture + '.exe';
    Log('Installing ' + FileName);
    try
        ExtractTemporaryFile(FileName);
        Download := ExpandConstant('{tmp}\') + FileName;

        if (Generation = '80') or (Generation = '90') then
        begin
            { The legacy wrappers use different extraction switches. Run their MSIs
              directly so we can suppress restarts and read the Windows Installer result. }
            Folder := ExpandConstant('{tmp}\') + Architecture + '_' + Generation;
            if not ForceDirectories(Folder) then
                RaiseException('Could not create the temporary extraction directory.');
            if Generation = '80' then
            begin
                Parameters := '/Q:A /C /T:"' + Folder + '"';
                MSI := 'vcredist.msi';
            end
            else
            begin
                Parameters := '/q /x:"' + Folder + '"';
                MSI := 'vc_red.msi';
            end;
            ExitCode := RunInstaller(Download, Parameters, Folder);
            MSI := Folder + '\' + MSI;
            if (ExitCode <> 0) or (not FileExists(MSI)) then
                RaiseException(Format('Could not extract the Windows Installer package (exit code %d).', [ExitCode]));
            ExitCode := RunInstaller(ExpandConstant('{sys}\msiexec.exe'), '/i "' + MSI + '" /qn /norestart', Folder);
        end
        else if Generation = '100' then
            ExitCode := RunInstaller(Download, '/q /norestart', ExpandConstant('{tmp}'))
        else
            ExitCode := RunInstaller(Download, '/install /quiet /norestart', ExpandConstant('{tmp}'));

        case ExitCode of
            0: Log('Installed ' + FileName);
            3010:
                begin
                    Log('Installed ' + FileName + '; restart required');
                    RestartRequired := True;
                end;
            1641:
                begin
                    RestartRequired := True;
                    RaiseException('Windows Installer initiated a restart (exit code 1641).');
                end;
        else
            RaiseException(Format('Installation failed (exit code %d).', [ExitCode]));
        end;
    except
        RaiseException(FileName + ': ' + GetExceptionMessage);
    end;
end;

procedure InstallArchitecture(const Architecture: String);
begin
    InstallPackage(Architecture, '80', '2005');
    InstallPackage(Architecture, '90', '2008');
    InstallPackage(Architecture, '100', '2010');
    InstallPackage(Architecture, '110', '2012');
    InstallPackage(Architecture, '120', '2013');
    InstallPackage(Architecture, '140', '2015-2022');
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
begin
    Result := '';
    try
        InstallArchitecture('x64');
        InstallArchitecture('x86');
    except
        Result := GetExceptionMessage;
        Log(Result);
        NeedsRestart := RestartRequired;
    end;
end;

function NeedRestart: Boolean;
begin
    Result := RestartRequired;
end;
