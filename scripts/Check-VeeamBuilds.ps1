<#
  Check-VeeamBuilds.ps1
  Checks Veeam KB build lists (KB2680 VBR, KB4106 VB365, KB2683 VAW) for new builds,
  verifies the direct download URL answers, logs it, shows a popup, optionally downloads.

  Usage:
    .\Check-VeeamBuilds.ps1              # check + notify
    .\Check-VeeamBuilds.ps1 -Download    # check + notify + download new builds
  First run only records the current builds (no popup, no download).
#>
param(
    [switch]$Download,
    [string]$Dir = "$env:USERPROFILE\Downloads\Veeam"
)

$ErrorActionPreference = 'Stop'
$StateFile = Join-Path $Dir 'veeam-builds.json'
$LogFile   = Join-Path $Dir 'veeam-check.log'
$UA        = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'
New-Item -ItemType Directory -Force -Path $Dir | Out-Null

function Write-Log($msg) {
    "$(Get-Date -Format 'yyyy-MM-dd HH:mm')  $msg" | Tee-Object -FilePath $LogFile -Append
}

function Get-LatestBuild($kb, $pattern) {
    $html = (Invoke-WebRequest "https://www.veeam.com/$kb" -UseBasicParsing -UserAgent $UA).Content
    [regex]::Matches($html, $pattern) |
        ForEach-Object { [version]$_.Value } |
        Sort-Object -Descending -Unique |
        Select-Object -First 1
}

function Test-Url($u) {
    try {
        $r = Invoke-WebRequest $u -Method Head -UseBasicParsing -UserAgent $UA
        return ($r.StatusCode -eq 200)
    } catch { return $false }
}

$products = @(
    @{ Name = 'VBR';   KB = 'kb2680'; Pattern = '\b13\.\d+\.\d+\.\d+\b'
       # ISO name carries a build date -> try the last 60 days
       Urls = { param($b) 0..60 | ForEach-Object {
                  $d = (Get-Date).AddDays(-$_).ToString('yyyyMMdd')
                  "https://download2.veeam.com/VBR/v$($b.Major)/VeeamBackup&Replication_${b}_$d.iso" } } }
    @{ Name = 'VB365'; KB = 'kb4106'; Pattern = '\b8\.\d+\.\d+\.\d+\b'
       Urls = { param($b) "https://download5.veeam.com/VBO/v$($b.Major)/VeeamBackupMicrosoft365_$b.iso" } }
    @{ Name = 'VAW';   KB = 'kb2683'; Pattern = '\b13\.\d+\.\d+\.\d+\b'
       Urls = { param($b) "https://download2.veeam.com/VAW/v$($b.Major)/VeeamAgentWindows_$b.zip" } }
)

$state = @{}
$firstRun = -not (Test-Path $StateFile)
if (-not $firstRun) {
    (Get-Content $StateFile -Raw | ConvertFrom-Json).PSObject.Properties |
        ForEach-Object { $state[$_.Name] = $_.Value }
}

$found = @()
foreach ($p in $products) {
    try {
        $b = Get-LatestBuild $p.KB $p.Pattern
        if (-not $b) { Write-Log "$($p.Name): no build found in $($p.KB) (page layout changed?)"; continue }

        if ($state[$p.Name] -and ([version]$state[$p.Name] -ge $b)) {
            Write-Log "$($p.Name): no change ($($state[$p.Name]))"; continue
        }

        if ($firstRun) {
            $state[$p.Name] = "$b"; Write-Log "$($p.Name): baseline $b"; continue
        }

        $url = & $p.Urls $b | Where-Object { Test-Url $_ } | Select-Object -First 1
        if (-not $url) {
            Write-Log "$($p.Name): $b listed in $($p.KB) but no download URL answers yet - will retry next run"
            continue
        }

        Write-Log "$($p.Name): NEW $b -> $url"
        $found += "$($p.Name) $b"
        $state[$p.Name] = "$b"

        if ($Download) {
            $dest = Join-Path $Dir ([uri]::UnescapeDataString(($url -split '/')[-1]))
            Start-BitsTransfer -Source $url -Destination $dest
            Write-Log "$($p.Name): downloaded $dest"
        }
    } catch {
        Write-Log "$($p.Name): ERROR $($_.Exception.Message)"
    }
}

$state | ConvertTo-Json | Set-Content $StateFile -Encoding UTF8

if ($found) {
    (New-Object -ComObject WScript.Shell).Popup("New Veeam builds:`n$($found -join "`n")", 0, 'Veeam build check', 64) | Out-Null
}
