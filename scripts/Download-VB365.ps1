<#
  Download-VB365.ps1
  Downloads the listed Veeam Backup for Microsoft 365 ISOs/ZIPs from the direct CDN (no login).
  Usage: .\Download-VB365.ps1 [-Dir D:\ISO\Veeam] [-CheckOnly]
#>
param(
    [string]$Dir = "$env:USERPROFILE\Downloads\Veeam",
    [switch]$CheckOnly
)

$builds = @(
    '8.7.2.7'
    '8.6.0.5021'
    '8.6.0.5011'
    '8.5.0.1014'
    '8.4.0.1457'
    '8.3.0.2201'
    # Older versions (v8.2..v1.0) – uncomment to include
    # '8.2.0.2202'
    # '8.2.0.2008'
    # '8.1.0.305'
    # '8.0.3.1044'
    # '8.0.2.159'
    # '7.1.0.1301'
    # '7.0.0.2911'
    # '6.1.0.222'
    # '5.0.3.1033'
    # '5.0.2.22'
    # '5.0.1.225'
    # '4.0.1.531'
    # '3.0.0.422'
    # '1.5.0.1099'
    # '1.0.0.860'
)

$UA    = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'
$hosts = 'download5.veeam.com', 'download2.veeam.com'
New-Item -ItemType Directory -Force -Path $Dir | Out-Null

foreach ($b in $builds) {
    $major = ([version]$b).Major
    $file  = if ($major -le 5) { "VeeamBackupOffice365_$b.zip" } else { "VeeamBackupMicrosoft365_$b.iso" }
    $dest  = Join-Path $Dir $file

    $url = $null; $bytes = $null
    foreach ($h in $hosts) {
        $cand = "https://$h/VBO/v$major/$file"
        try {
            $r = Invoke-WebRequest $cand -Method Head -UseBasicParsing -UserAgent $UA -ErrorAction Stop
            if ($r.StatusCode -eq 200) { $url = $cand; $bytes = [int64]"$($r.Headers['Content-Length'])"; break }
        } catch { }
    }
    if (-not $url) {
        Write-Warning "$b : not available"
        continue
    }

    $gb = [math]::Round($bytes / 1GB, 2)
    if ($CheckOnly) { "{0,-12} OK  {1,5} GB  {2}" -f $b, $gb, $url; continue }

    if ((Test-Path $dest) -and (Get-Item $dest).Length -eq $bytes) {
        "$b : already downloaded, skipping"
        continue
    }

    "$b : downloading $gb GB -> $dest"
    curl.exe -L -C - --fail -o "$dest" "$url"
    if ($LASTEXITCODE -eq 0) {
        "$b : done, SHA256 $((Get-FileHash $dest -Algorithm SHA256).Hash)"
    } else {
        Write-Warning "$b : curl exit code $LASTEXITCODE"
    }
}
