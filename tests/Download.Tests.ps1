$ErrorActionPreference = 'Stop'
$source = Join-Path (Split-Path -Parent $PSScriptRoot) 'Download.ps1'
$root = Join-Path ([IO.Path]::GetTempPath()) ("vcredist-tests-" + [Guid]::NewGuid())
$name = 'vcredist_80_2005_x86.exe'
$url = 'https://download.microsoft.com/test/vcredist_x86.exe'
$good = [byte[]](1, 2, 3)
$bad = [byte[]](4, 5, 6)

function Test-Download {
    param(
        [string]$Case,
        [byte[]]$Cached,
        [AllowEmptyCollection()]
        [byte[]]$Body = $good,
        [switch]$NetworkFailure,
        [switch]$InvalidCsv,
        [string]$ExpectedError,
        [int]$ExpectedRequests
    )

    $folder = Join-Path $root $Case
    $cache = Join-Path $folder 'VCRedist'
    $path = Join-Path $cache $name
    [IO.Directory]::CreateDirectory($cache) | Out-Null
    Copy-Item -LiteralPath $source -Destination $folder
    $csv = if ($InvalidCsv) { "Name,Url`n$name,$url" } else { "Name,Url,Hash`n$name,$url,$hash" }
    Set-Content -LiteralPath (Join-Path $folder 'VCRedist.csv') -Value $csv
    if ($null -ne $Cached) {
        [IO.File]::WriteAllBytes($path, $Cached)
    }
    $request = @{ Bytes = $Body; Fail = $NetworkFailure; Count = 0 }

    function Invoke-WebRequest {
        param($Uri, $OutFile, [switch]$UseBasicParsing, $MaximumRedirection, $TimeoutSec)

        $request['Count']++
        [IO.File]::WriteAllBytes($OutFile, $request.Bytes)
        if ($request.Fail) {
            throw 'simulated network error after writing a partial file'
        }
    }

    $failure = $null
    try {
        & (Join-Path $folder 'Download.ps1')
    } catch {
        $failure = $_.Exception.Message
    }

    if ($ExpectedError) {
        if ($failure -notlike "*$ExpectedError*" -or (Test-Path -LiteralPath $path)) {
            throw "${Case}: expected failure and no cache file, got '$failure'"
        }
    } elseif ($failure -or (Get-FileHash -LiteralPath $path).Hash -ne $hash) {
        throw "${Case}: expected a verified package, got '$failure'"
    }
    if ($request['Count'] -ne $ExpectedRequests -or (Test-Path -LiteralPath "$path.partial")) {
        throw "${Case}: unexpected request count or leftover partial download"
    }
    Write-Output "PASS $Case"
}

[IO.Directory]::CreateDirectory($root) | Out-Null
try {
    $sample = Join-Path $root 'sample'
    [IO.File]::WriteAllBytes($sample, $good)
    $hash = (Get-FileHash -LiteralPath $sample).Hash

    Test-Download -Case Fresh -ExpectedRequests 1
    Test-Download -Case Cached -Cached $good -ExpectedRequests 0
    Test-Download -Case ReplaceCorrupt -Cached $bad -ExpectedRequests 1
    Test-Download -Case CorruptAndRedownloadFails -Cached $bad -Body $bad -ExpectedError 'SHA256' -ExpectedRequests 1
    Test-Download -Case NetworkError -NetworkFailure -ExpectedError 'network error' -ExpectedRequests 1
    Test-Download -Case Empty -Body ([byte[]]@()) -ExpectedError 'empty' -ExpectedRequests 1
    Test-Download -Case HashMismatch -Body $bad -ExpectedError 'SHA256' -ExpectedRequests 1
    Test-Download -Case MissingHashColumn -InvalidCsv -ExpectedError 'Name, Url, and Hash columns' -ExpectedRequests 0
} finally {
    Remove-Item -LiteralPath $root -Recurse -Force
}
