# Resolve Microsoft's latest supported v14 packages and pin a matching pair.

$ErrorActionPreference = 'Stop'
$csvPath = Join-Path $PSScriptRoot 'VCRedist.csv'
$installerPath = Join-Path $PSScriptRoot 'VCRedistSetup.iss'
$installer = [IO.File]::ReadAllText($installerPath)
$app = [regex]::Match($installer, '(?m)^#define AppVersion "(\d+\.\d+\.\d+\.\d+)"\r?$')
$runtime = [regex]::Match($installer, '(?m)^#define V14Version "(\d+\.\d+\.\d+\.\d+)"\r?$')
if (-not $app.Success -or -not $runtime.Success) {
    throw 'Could not read AppVersion and V14Version.'
}
$current = [version]$runtime.Groups[1].Value
$packages = @(Import-Csv -LiteralPath $csvPath)

function Resolve-MicrosoftDownload {
    param([Net.Http.HttpClient]$Client, [string]$Architecture)

    $url = [uri]"https://aka.ms/vc14/vc_redist.$Architecture.exe"
    $cdn = '\Ahttps://download\.visualstudio\.microsoft\.com/download/pr/[0-9a-f-]+/([0-9a-f]{64})/VC_redist\.' + $Architecture + '\.exe\z'
    for ($hop = 0; $hop -lt 5; $hop++) {
        $request = $Client.GetAsync($url, [Net.Http.HttpCompletionOption]::ResponseHeadersRead)
        $response = $request.GetAwaiter().GetResult()
        try {
            $target = $response.Headers.Location
            if ([int]$response.StatusCode -notin @(301, 302, 303, 307, 308) -or
                -not $target -or -not $target.IsAbsoluteUri) {
                throw "The Microsoft $Architecture download did not redirect to an absolute URL."
            }
        } finally {
            $response.Dispose()
        }
        if ($target.AbsoluteUri -match $cdn) {
            return @{ Url = $target; Hash = $Matches[1] }
        }
        if ($target.Scheme -ne 'https' -or $target.Host -ne 'aka.ms' -or
            -not $target.IsDefaultPort -or $target.UserInfo) {
            throw "The Microsoft $Architecture download has an unexpected CDN URL or is missing its SHA256."
        }
        $url = $target
    }
    throw "Too many redirects for the Microsoft $Architecture download."
}

$folder = Join-Path ([IO.Path]::GetTempPath()) ("vcredist-update-" + [Guid]::NewGuid())
[IO.Directory]::CreateDirectory($folder) | Out-Null
$handler = [Net.Http.HttpClientHandler]::new()
$handler.AllowAutoRedirect = $false
$client = [Net.Http.HttpClient]::new($handler)
$client.Timeout = [TimeSpan]::FromSeconds(30)
try {
    $updates = foreach ($arch in @('x86', 'x64')) {
        $name = "vcredist_140_2015-2022_$arch.exe"
        $entry = @($packages | Where-Object Name -CEQ $name)
        if ($entry.Count -ne 1) { throw "Expected one manifest entry for $name." }

        $download = Resolve-MicrosoftDownload -Client $client -Architecture $arch
        $path = Join-Path $folder $name
        Invoke-WebRequest -Uri $download.Url -OutFile $path -MaximumRedirection 0 -TimeoutSec 120
        $hash = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
        if ($hash -ne $download.Hash) {
            throw "CDN SHA256 mismatch for $name."
        }
        $signature = Get-AuthenticodeSignature -LiteralPath $path
        if ($signature.Status -ne 'Valid' -or
            $signature.SignerCertificate.GetNameInfo('SimpleName', $false) -cne 'Microsoft Corporation') {
            throw "Microsoft Authenticode verification failed for $name ($($signature.Status))."
        }
        $fileVersion = (Get-Item -LiteralPath $path).VersionInfo
        $version = [version]::new($fileVersion.FileMajorPart, $fileVersion.FileMinorPart,
            $fileVersion.FileBuildPart, $fileVersion.FilePrivatePart)
        if ($version.Major -ne 14 -or $version -lt $current) {
            throw "Unexpected v14 version for ${arch}: $version; currently bundled: $current."
        }
        if ($version -eq $current -and $hash -ne $entry[0].Hash) {
            throw "The $arch package changed without a version bump."
        }
        Write-Host "Verified Microsoft $arch version $version and SHA256 $hash"
        [pscustomobject]@{ Name = $name; Url = $download.Url.AbsoluteUri; Hash = $hash; Version = $version }
    }

    if ($updates[0].Version -ne $updates[1].Version) {
        throw 'Microsoft is serving different v14 versions for x86 and x64. Try again after rollout.'
    }
    $latest = $updates[0].Version
    if ($latest -eq $current) {
        Write-Output 'No newer Microsoft v14 packages.'
        'changed=false' >> $env:GITHUB_OUTPUT
        return
    }

    $appVersion = [version]$app.Groups[1].Value
    if ($appVersion.Revision -ge 65535) { throw 'Setup version revision is exhausted.' }
    $nextApp = [version]::new($appVersion.Major, $appVersion.Minor, $appVersion.Build, ($appVersion.Revision + 1))
    $csv = [IO.File]::ReadAllText($csvPath)
    foreach ($update in $updates) {
        $row = '(?m)^' + [regex]::Escape($update.Name) + ',[^\r\n]+'
        $csv = $csv -replace $row, "$($update.Name),$($update.Url),$($update.Hash)"
    }
    $installer = $installer.Replace("#define AppVersion `"$appVersion`"", "#define AppVersion `"$nextApp`"")
    $installer = $installer.Replace("#define V14Version `"$current`"", "#define V14Version `"$latest`"")
    [IO.File]::WriteAllText($csvPath, $csv)
    [IO.File]::WriteAllText($installerPath, $installer, [Text.UTF8Encoding]::new($true))

    "changed=true" >> $env:GITHUB_OUTPUT
    "runtime=$latest" >> $env:GITHUB_OUTPUT
} finally {
    $client.Dispose()
    Remove-Item -LiteralPath $folder -Recurse -Force
}
