# Kleiyo Windows Terminal Installer
# Usage:
#   irm https://raw.githubusercontent.com/Kleireez/Kleio/main/install.ps1 | iex
# Optional params:
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/Kleireez/Kleio/main/install.ps1))) -Version 0.6.2 -Dir "D:\Apps\Kleio" -NoLaunch

param(
    [string]$Version = "",
    [string]$Dir = "",
    [switch]$NoLaunch,
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Repo = "Kleireez/Kleio"
$Headers = @{
    "User-Agent" = "Kleio-Installer/1.0"
    "Accept"     = "application/vnd.github+json"
}

function Write-Step([string]$Msg) {
    Write-Host "[Kleiyo] $Msg" -ForegroundColor Cyan
}

function Test-TrustedUrl([string]$Url) {
    try {
        $uri = [Uri]$Url
        $h = $uri.Host.ToLowerInvariant()
        return ($uri.Scheme -eq "https") -and ($h -eq "github.com" -or $h.EndsWith(".githubusercontent.com"))
    } catch {
        return $false
    }
}

function Parse-Sha256([string]$Raw) {
    if (-not $Raw) { return $null }
    $clean = $Raw.Trim() -replace '^(?i)sha256:', ''
    $token = ($clean -split '\s+')[0]
    if ($token -match '^[0-9a-fA-F]{64}$') {
        return $token.ToLowerInvariant()
    }
    return $null
}

$cleanVer = $Version.Trim().TrimStart('v', 'V')
if ($cleanVer) {
    $apiUrl = "https://api.github.com/repos/$Repo/releases/tags/v$cleanVer"
} else {
    $apiUrl = "https://api.github.com/repos/$Repo/releases/latest"
}

Write-Step "Mencari rilis Kleiyo dari GitHub..."
$release = Invoke-RestMethod -Uri $apiUrl -Headers $Headers -TimeoutSec 15
$tag = [string]$release.tag_name
$ver = $tag.TrimStart('v', 'V')

$exeAsset = $release.assets | Where-Object { $_.name -match 'x64-setup\.exe$' } | Select-Object -First 1
if (-not $exeAsset) {
    $exeAsset = $release.assets | Where-Object { $_.name -match '\.exe$' } | Select-Object -First 1
}
if (-not $exeAsset) {
    throw "Installer Windows (.exe) tidak ditemukan pada rilis $tag."
}

$downloadUrl = [string]$exeAsset.browser_download_url
if (-not (Test-TrustedUrl $downloadUrl)) {
    throw "URL unduhan tidak berasal dari host GitHub resmi: $downloadUrl"
}

# Resolve expected SHA-256 from sidecar .sha256 asset or GitHub release digest.
$expectedHash = $null
$shaAsset = $release.assets | Where-Object { $_.name -eq "$($exeAsset.name).sha256" } | Select-Object -First 1
if ($shaAsset -and (Test-TrustedUrl $shaAsset.browser_download_url)) {
    try {
        $shaText = (Invoke-WebRequest -Uri $shaAsset.browser_download_url -Headers $Headers -UseBasicParsing -TimeoutSec 15).Content
        $expectedHash = Parse-Sha256 ([string]$shaText)
    } catch {
        $expectedHash = $null
    }
}
if (-not $expectedHash -and $exeAsset.PSObject.Properties['digest']) {
    $expectedHash = Parse-Sha256 ([string]$exeAsset.digest)
}
if (-not $expectedHash) {
    throw "Checksum SHA-256 untuk $($exeAsset.name) tidak ditemukan; instalasi dibatalkan demi keamanan."
}

if ($DryRun) {
    Write-Step "Dry-run OK: $tag | $($exeAsset.name) | sha256=$expectedHash"
    return
}

function Assert-FreeSpace([string]$TargetPath, [long]$MinBytes = 300MB) {
    try {
        $root = [System.IO.Path]::GetPathRoot([System.IO.Path]::GetFullPath($TargetPath))
        if (-not $root) { return }
        $drive = [System.IO.DriveInfo]::new($root)
        if ($drive.AvailableFreeSpace -lt $MinBytes) {
            $freeMB = [math]::Floor($drive.AvailableFreeSpace / 1MB)
            $needMB = [math]::Floor($MinBytes / 1MB)
            throw "Ruang disk di $root tidak cukup ($freeMB MB tersisa, butuh minimal $needMB MB). Kosongkan disk atau pasang ke drive lain dengan -Dir `"$env:LOCALAPPDATA\Kleio`"."
        }
    } catch [System.IO.IOException] {
        return
    }
}

$targetDirCheck = $Dir.Trim()
if (-not $targetDirCheck) {
    $regExisting = Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*" -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName -eq "Kleio" } | Select-Object -First 1
    if ($regExisting -and $regExisting.InstallLocation) {
        $targetDirCheck = $regExisting.InstallLocation.Trim('"')
    } else {
        $targetDirCheck = Join-Path $env:LOCALAPPDATA "Kleio"
    }
}
Assert-FreeSpace $env:TEMP
Assert-FreeSpace $targetDirCheck

$tempExe = Join-Path $env:TEMP "Kleio-setup-$ver-$PID.exe"
try {
    Write-Step "Mengunduh Kleiyo $tag ($($exeAsset.name))..."
    $prevProgress = $ProgressPreference
    $ProgressPreference = "SilentlyContinue"
    try {
        Invoke-WebRequest -Uri $downloadUrl -OutFile $tempExe -Headers $Headers -UseBasicParsing -TimeoutSec 300
    } finally {
        $ProgressPreference = $prevProgress
    }

    Write-Step "Memverifikasi SHA-256..."
    $actualHash = (Get-FileHash -LiteralPath $tempExe -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actualHash -ne $expectedHash) {
        throw "Verifikasi SHA-256 gagal! Expected=$expectedHash Actual=$actualHash"
    }

    $running = Get-Process -Name "kleio" -ErrorAction SilentlyContinue
    if ($running) {
        Write-Step "Menutup Kleiyo yang sedang berjalan..."
        $running | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Sleep -Milliseconds 1200
    }

    Write-Step "Memasang Kleiyo $tag..."
    $installArgs = if ($Dir.Trim()) { "/S /D=$($Dir.Trim().TrimEnd('\'))" } else { "/S" }
    $proc = Start-Process -FilePath $tempExe -ArgumentList $installArgs -Wait -PassThru
    if ($proc.ExitCode -ne 0) {
        throw "Installer berhenti dengan kode keluar $($proc.ExitCode)."
    }

    Write-Host "[Kleiyo] Berhasil memasang Kleiyo $tag!" -ForegroundColor Green

    if (-not $NoLaunch) {
        $candidates = @()
        if ($Dir.Trim()) {
            $candidates += Join-Path $Dir.Trim() "kleio.exe"
        }
        $reg = Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*" -ErrorAction SilentlyContinue |
            Where-Object { $_.DisplayName -eq "Kleio" } | Select-Object -First 1
        if ($reg -and $reg.InstallLocation) {
            $candidates += Join-Path ($reg.InstallLocation.Trim('"')) "kleio.exe"
        }
        $candidates += Join-Path $env:LOCALAPPDATA "Kleio\kleio.exe"

        $exePath = $candidates | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
        if ($exePath) {
            Write-Step "Membuka Kleiyo..."
            Start-Process -FilePath $exePath -WorkingDirectory (Split-Path -Parent $exePath)
        }
    }
} finally {
    if (Test-Path -LiteralPath $tempExe) {
        Remove-Item -LiteralPath $tempExe -Force -ErrorAction SilentlyContinue
    }
}
