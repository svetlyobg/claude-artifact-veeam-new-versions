<#
  Download-VBR.ps1
  Downloads the listed Veeam Backup & Replication (VBR) ISOs from the direct CDN (no login).
  Usage: .\Download-VBR.ps1 [-Dir D:\ISO\Veeam] [-CheckOnly]
#>
param(
    [string]$Dir = "$env:USERPROFILE\Downloads\Veeam",
    [switch]$CheckOnly
)

$builds = @(
    'VeeamBackup&Replication_13.2.0.193_20261126.iso'
    'VeeamBackup&Replication_13.1.2.57_20261023.iso'
    'VeeamBackup&Replication_13.1.1.18_20260812.iso'
    'VeeamBackup&Replication_13.1.0.411_20260723.iso'
    'VeeamBackup&Replication_13.0.3.63_20260814.iso'
    'VeeamBackup&Replication_13.0.2.29_20260522.iso'
    'VeeamBackup&Replication_13.0.1.2067_20260310.iso'
    'VeeamBackup&Replication_13.0.1.1071_20251217.iso'
    'VeeamBackup&Replication_13.0.1.180_20251114.iso'
    'VeeamSoftwareAppliance_13.0.0.4967_20250822.iso'
    'VeeamBackup&Replication_12.3.2.4934_20260918.iso'
    'VeeamBackup&Replication_12.3.2.4854_20260605.iso'
    'VeeamBackup&Replication_12.3.2.4465_20260307.iso'
    'VeeamBackup&Replication_12.3.2.4165_20251014.iso'
    'VeeamBackup&Replication_12.3.2.3617_20250610.iso'
    'VeeamBackup&Replication_12.3.1.1139_20250315.iso'
    'VeeamBackup&Replication_12.3.0.310_20241201.iso'
    'VeeamBackup&Replication_12.2.0.334_20240824.iso'
    'VeeamBackup&Replication_12.1.2.172_20240515.iso'
    'VeeamBackup&Replication_12.1.1.56_20240116.iso'
    'VeeamBackup&Replication_12.1.0.2131_20231205.iso'
    'VeeamBackup&Replication_12.0.0.1420_P20230718.iso'
    'VeeamBackup&Replication_12.0.0.1420_20230413.iso'
    'VeeamBackup&Replication_12.0.0.1420_20230223.iso'
    'VeeamBackup&Replication_12.0.0.1420_20230209.iso'
    # Older versions (v11, v10, v9.5) – uncomment to include
    # 'VeeamBackup&Replication_11.0.1.1261_20240306.iso'
    # 'VeeamBackup&Replication_11.0.1.1261_20230227.iso'
    # 'VeeamBackup&Replication_11.0.1.1261_20220302.iso'
    # 'VeeamBackup&Replication_11.0.1.1261_20211211.iso'
    # 'VeeamBackup&Replication_11.0.1.1261_20211123.iso'
    # 'VeeamBackup&Replication_11.0.1.1261_20211005.iso'
    # 'VeeamBackup&Replication_11.0.0.837_20210525.iso'
    # 'VeeamBackup&Replication_11.0.0.837_20210507.iso'
    # 'VeeamBackup&Replication_11.0.0.837_20210401.iso'
    # 'VeeamBackup&Replication_11.0.0.837_20210324.iso'
    # 'VeeamBackup&Replication_11.0.0.837_20210319.iso'
    # 'VeeamBackup&Replication_11.0.0.837_20210220.iso'
    # 'VeeamBackup&Replication_10.0.1.4854_20220304.iso'
    # 'VeeamBackup&Replication_10.0.1.4854_20210609.iso'
    # 'VeeamBackup&Replication_10.0.1.4854_20201202.iso'
    # 'VeeamBackup&Replication_10.0.1.4854_20200723.iso'
    # 'VeeamBackup&Replication_9.5.4.2753.Update4a.iso'
    # 'VeeamBackup&Replication_9.5.4.2615.Update4.iso'
)

$UA = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'
New-Item -ItemType Directory -Force -Path $Dir | Out-Null

foreach ($file in $builds) {
    $b     = [regex]::Match($file, '\d+\.\d+\.\d+\.\d+').Value
    $major = ([version]$b).Major
    $url   = "https://download2.veeam.com/VBR/v$major/$file"
    $dest  = Join-Path $Dir $file

    try {
        $r  = Invoke-WebRequest $url -Method Head -UseBasicParsing -UserAgent $UA
        $gb = [math]::Round([int64]"$($r.Headers['Content-Length'])" / 1GB, 2)
    } catch {
        Write-Warning "$file : not available ($($_.Exception.Message))"
        continue
    }

    if ($CheckOnly) { "{0,-13} OK  {1,5} GB  {2}" -f $b, $gb, $url; continue }

    if ((Test-Path $dest) -and (Get-Item $dest).Length -eq [int64]"$($r.Headers['Content-Length'])") {
        "$file : already downloaded, skipping"
        continue
    }

    "$file : downloading $gb GB -> $dest"
    curl.exe -L -C - --fail -o "$dest" "$url"
    if ($LASTEXITCODE -eq 0) {
        "$file : done, SHA256 $((Get-FileHash $dest -Algorithm SHA256).Hash)"
    } else {
        Write-Warning "$file : curl exit code $LASTEXITCODE"
    }
}
