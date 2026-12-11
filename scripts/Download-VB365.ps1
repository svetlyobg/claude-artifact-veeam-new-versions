<#
  Download-VB365.ps1
  Downloads the listed Veeam Backup for Microsoft 365 ISOs from the direct CDN (no login).
  Usage: .\Download-VB365.ps1 [-Dir D:\ISO\Veeam] [-CheckOnly]
#>
param(
    [string]$Dir = "$env:USERPROFILE\Downloads\Veeam",
    [switch]$CheckOnly
)

$builds = @(
    '8.3.0.2201'
    '8.4.0.1457'
    '8.5.0.1014'
    '8.6.0.5011'
    '8.6.0.5021'
    '8.7.2.7'
)

$UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'
New-Item -ItemType Directory -Force -Path $Dir | Out-Null

foreach ($b in $builds) {
    $major = ([version]$b).Major
    $file  = "VeeamBackupMicrosoft365_$b.iso"
    $url   = "https://download5.veeam.com/VBO/v$major/$file"
    $dest  = Join-Path $Dir $file

    try {
        $r  = Invoke-WebRequest $url -Method Head -UseBasicParsing -UserAgent $UA
        $gb = [math]::Round([int64]"$($r.Headers['Content-Length'])" / 1GB, 2)
    } catch {
        Write-Warning "$b : not available ($($_.Exception.Message))"
        continue
    }

    if ($CheckOnly) { "{0,-12} OK  {1} GB  {2}" -f $b, $gb, $url; continue }

    if ((Test-Path $dest) -and (Get-Item $dest).Length -eq [int64]"$($r.Headers['Content-Length'])") {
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
