# Download and verify the pinned Microsoft Visual C++ Redistributables.

$ErrorActionPreference = 'Stop'
$vcredistPath = Join-Path -Path $PSScriptRoot -ChildPath VCRedist
$csvPath = Join-Path -Path $PSScriptRoot -ChildPath VCRedist.csv
$packages = @(Import-Csv -LiteralPath $csvPath)
$allowedHosts = @('download.microsoft.com', 'download.visualstudio.microsoft.com')
$seenNames = @{}

if ($packages.Count -eq 0) {
    throw 'VCRedist.csv must contain at least one package.'
}
$columns = ($packages[0].PSObject.Properties.Name | Sort-Object) -join ','
if ($columns -ne 'Hash,Name,Url') {
    throw 'VCRedist.csv must have Name, Url, and Hash columns.'
}

foreach ($package in $packages) {
    $url = $null
    if ($package.Name -notmatch '\Avcredist_[0-9]+_[0-9]+(?:-[0-9]+)?_x(?:86|64)\.exe\z' -or
        $package.Hash -notmatch '\A[0-9a-f]{64}\z' -or
        -not [Uri]::TryCreate($package.Url, [UriKind]::Absolute, [ref]$url) -or
        $url.Scheme -ne 'https' -or $url.Host -notin $allowedHosts -or
        -not $url.IsDefaultPort -or $url.UserInfo) {
        throw 'VCRedist.csv contains an invalid Name, Url, or Hash.'
    }
    if ($seenNames.ContainsKey($package.Name)) {
        throw "VCRedist.csv contains duplicate package $($package.Name)."
    }
    $seenNames[$package.Name] = $true
}

function Test-PackageHash {
    param([string]$Path, [string]$Hash)

    $file = Get-Item -LiteralPath $Path
    return ($file.Length -gt 0 -and (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -eq $Hash)
}

[IO.Directory]::CreateDirectory($vcredistPath) | Out-Null
$lockPath = Join-Path -Path $vcredistPath -ChildPath '.download.lock'
$downloadLock = [IO.File]::Open($lockPath, 'OpenOrCreate', 'Write', 'None')
try {
    foreach ($package in $packages) {
        $name = $package.Name
        $downloadPath = Join-Path -Path $vcredistPath -ChildPath $name
        if (Test-Path -LiteralPath $downloadPath) {
            if (-not (Test-Path -LiteralPath $downloadPath -PathType Leaf)) {
                throw "The package path for $name is not a file."
            }
            if (Test-PackageHash -Path $downloadPath -Hash $package.Hash) {
                Write-Output "Using verified cached package $name"
                continue
            }
            Write-Output "Removing invalid cached package $name"
            Remove-Item -LiteralPath $downloadPath
        }

        $temporaryPath = "$downloadPath.partial"
        try {
            Write-Output "Downloading $name"
            Invoke-WebRequest -Uri $package.Url -OutFile $temporaryPath -UseBasicParsing -MaximumRedirection 0 -TimeoutSec 120
            if (-not (Test-PackageHash -Path $temporaryPath -Hash $package.Hash)) {
                throw 'the downloaded file is empty or its SHA256 does not match'
            }
            Move-Item -LiteralPath $temporaryPath -Destination $downloadPath
            Write-Output "Verified $name"
        } catch {
            throw "Download failed for ${name}: $($_.Exception.Message)"
        } finally {
            if (Test-Path -LiteralPath $temporaryPath -PathType Leaf) {
                Remove-Item -LiteralPath $temporaryPath
            }
        }
    }
} finally {
    $downloadLock.Dispose()
}
