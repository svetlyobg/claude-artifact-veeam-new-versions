<#
  Download-VAW.ps1
  Downloads the listed Veeam Agent for Microsoft Windows (VAW) ZIPs from the direct CDN (no login).
  Usage: .\Download-VAW.ps1 [-Dir D:\ISO\Veeam] [-CheckOnly]
#>
param(
    [string]$Dir = "$env:USERPROFILE\Downloads\Veeam",
    [switch]$CheckOnly
)

$builds = @(
    '13.2.0.151'
    '13.1.2.812'
    '13.1.1.700'
    '13.1.0.544'
    '13.0.4.1341'
    '13.0.3.1220'
    '13.0.2.1102'
    '13.0.1.1009'
    '13.0.1.120'
    '6.3.4.207'
)

$UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'
New-Item -ItemType Directory -Force -Path $Dir | Out-Null

foreach ($b in $builds) {
    $major = ([version]$b).Major
    $file  = "VeeamAgentWindows_$b.zip"
    $url   = "https://download2.veeam.com/VAW/v$major/$file"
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
