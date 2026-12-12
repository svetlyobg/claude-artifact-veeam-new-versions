<#
  Find-VAWBuilds.ps1
  Probes the Veeam CDN for Veeam Agent for Microsoft Windows (VAW) builds (list from KB2683)
  under known file-name patterns, writes every URL that answers 200 to VAW-found.csv.

  Usage:
    .\Find-VAWBuilds.ps1                     # probe all builds (13.2 .. 1.0)
    .\Find-VAWBuilds.ps1 -MinMajor 6         # only v6 and v13
    .\Find-VAWBuilds.ps1 -Download           # probe + download what was found (curl, resumable)
#>
param(
    [string]$Dir = "$env:USERPROFILE\Downloads\Veeam",
    [int]$MinMajor = 1,
    [switch]$Download
)

# All builds from KB2683 (13.2 down to Veeam Endpoint Backup 1.0)
# Label | Build | Release date (KB2683)
$releases = @(
  ,@('13.2',       '13.2.0.151', '2026-12-01')
  ,@('13.1.2',     '13.1.2.812', '2026-10-27')
  ,@('13.1.1',     '13.1.1.700', '2026-08-13')
  ,@('13.1',       '13.1.0.544', '2026-07-29')
  ,@('13.0.4',     '13.0.4.1341', '2026-08-25')
  ,@('13.0.3',     '13.0.3.1220', '2026-05-27')
  ,@('13.0.2',     '13.0.2.1102', '2026-03-12')
  ,@('13.0.1 P1',  '13.0.1.1009', '2026-01-06')
  ,@('13.0.1',     '13.0.1.120', '2025-11-19')
  ,@('13',         '13.0.0.835', '2025-09-03')
  ,@('6.3.4',      '6.3.4.207', '2026-10-06')
  ,@('6.3.3',      '6.3.3.38', '2026-03-12')
  ,@('6.3.2.1302', '6.3.2.1302', '2025-10-14')
  ,@('6.3.2',      '6.3.2.1205', '2025-06-17')
  ,@('6.3.1',      '6.3.1.1074', '2025-03-19')
  ,@('6.3',        '6.3.0.177', '2024-12-03')
  ,@('6.2',        '6.2.0.121', '2024-08-28')
  ,@('6.1.2',      '6.1.2.134', '2024-05-21')
  ,@('6.1',        '6.1.0.349', '2023-12-05')
  ,@('6.0.2',      '6.0.2.1090', '2023-04-13')
  ,@('6 GA',       '6.0.0.960', '2023-02-14')
  ,@('6 RTM',      '6.0.0.959', '2023-01-30')
  ,@('5.0.3.5029', '5.0.3.5029', '2024-03-07')
  ,@('5.0.3',      '5.0.3.4708', '2022-03-12')
  ,@('5.0.2',      '5.0.2.4680', '2021-12-22')
  ,@('5.0.1 GA',   '5.0.1.4584', '2021-10-07')
  ,@('5 GA',       '5.0.0.4301', '2021-02-24')
  ,@('5 RTM',      '5.0.0.4300', '2021-02-11')
  ,@('4.0.2',      '4.0.2.2208', '2022-03-12')
  ,@('4.0.1',      '4.0.1.2169', '2020-08-04')
  ,@('4',          '4.0.0.1811', '2020-02-18')
  ,@('3.0.2',      '3.0.2.1170', '2019-07-16')
  ,@('3.0.1',      '3.0.1.1039', '2019-03-26')
  ,@('3',          '3.0.0.748', '2019-01-22')
  ,@('2.2',        '2.2.0.589', '2018-07-03')
  ,@('2.1',        '2.1.0.423', '2017-12-19')
  ,@('2.0',        '2.0.0.700', '2017-05-11')
  ,@('1.5',        '1.5.0.306', '2016-03-17')
  ,@('1.1',        '1.1.1.212', '2015-10-05')
  ,@('1.0',        '1.0.0.1954', '2015-04-14')
)

$UA  = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'
$csv = Join-Path $Dir 'VAW-found.csv'
New-Item -ItemType Directory -Force -Path $Dir | Out-Null

function Get-Head($u) {
    try {
        $r = Invoke-WebRequest $u -Method Head -UseBasicParsing -UserAgent $UA -TimeoutSec 15 -ErrorAction Stop
        if ($r.StatusCode -eq 200) { return [int64]"$($r.Headers['Content-Length'])" }
    } catch { }
    return $null
}

function Get-Candidates($b) {
    $major = ([version]$b).Major
    if ($major -eq 1) {
        "https://download2.veeam.com/VeeamEndpointBackup_$b.zip"
        "https://download2.veeam.com/VAW/v1/VeeamEndpointBackup_$b.zip"
        "https://download5.veeam.com/VeeamEndpointBackup_$b.zip"
    } else {
        "https://download2.veeam.com/VAW/v$major/VeeamAgentWindows_$b.zip"
        "https://download2.veeam.com/VAW/v$major/VeeamAgentWindows_$b.exe"
        "https://download2.veeam.com/VeeamAgentWindows_$b.zip"
        "https://download5.veeam.com/VAW/v$major/VeeamAgentWindows_$b.zip"
    }
}

$found = foreach ($rel in $releases) {
    $label, $b, $date = $rel
    if (([version]$b).Major -lt $MinMajor) { continue }
    $hit = $null
    foreach ($u in (Get-Candidates $b)) {
        $len = Get-Head $u
        if ($len) {
            $hit = [pscustomobject]@{
                Version = $label
                Build   = $b
                Date    = $date
                GB      = [math]::Round($len/1GB, 2)
                Bytes   = $len
                Url     = $u
            }
            break
        }
    }
    if ($hit) { Write-Host ("{0,-12} {1,-13} OK   {2,5} GB  {3}" -f $label, $b, $hit.GB, $hit.Url) -ForegroundColor Green; $hit }
    else      { Write-Host ("{0,-12} {1,-13} --   not found" -f $label, $b) -ForegroundColor DarkGray }
}

$found = @($found)
$found | Export-Csv $csv -NoTypeInformation -Encoding UTF8
"`n$($found.Count) of $($releases.Count) builds found -> $csv"

if ($Download) {
    foreach ($f in $found) {
        $dest = Join-Path $Dir ($f.Url -split '/')[-1]
        if ((Test-Path $dest) -and (Get-Item $dest).Length -eq $f.Bytes) { "$($f.Version): already downloaded"; continue }
        "$($f.Version): downloading $($f.GB) GB"
        curl.exe -L -C - --fail -o "$dest" "$($f.Url)"
    }
}
