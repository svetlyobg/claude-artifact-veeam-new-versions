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
    # Older versions (v6..v1.5) – uncomment to include
    # '6.3.3.38'
    # '6.3.2.1302'
    # '6.3.2.1205'
    # '6.3.1.1074'
    # '6.3.0.177'
    # '6.2.0.121'
    # '6.1.2.134'
    # '6.1.0.349'
    # '6.0.2.1090'
    # '6.0.0.960'
    # '5.0.3.4708'
    # '5.0.2.4680'
    # '5.0.1.4584'
    # '5.0.0.4301'
    # '4.0.2.2208'
    # '4.0.1.2169'
    # '4.0.0.1811'
    # '3.0.1.1039'
    # '3.0.0.748'
    # '2.2.0.589'
    # '2.1.0.423'
    # '2.0.0.700'
    # '1.5.0.306'
)

$UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'
New-Item -ItemType Directory -Force -Path $Dir | Out-Null

foreach ($b in $builds) {
    $major = ([version]$b).Major
    if ($major -eq 1) {
        $file = "VeeamEndpointBackup_$b.zip"
        $url  = "https://download2.veeam.com/$file"
    } else {
        $file = "VeeamAgentWindows_$b.zip"
        $url  = "https://download2.veeam.com/VAW/v$major/$file"
    }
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
