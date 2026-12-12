<#
  Find-VBRBuilds.ps1
  Probes the Veeam CDN for Veeam Backup & Replication ISOs (build list from KB2680).
  VBR ISO names carry a build date (VeeamBackup&Replication_<build>_<yyyyMMdd>.iso) that is
  usually a few days BEFORE the release date, so each build is probed over a date window.
  Every URL that answers 200 goes to VBR-found.csv.

  Usage:
    .\Find-VBRBuilds.ps1                      # v12 and v13 (default)
    .\Find-VBRBuilds.ps1 -MinMajor 10         # v10 .. v13
    .\Find-VBRBuilds.ps1 -DaysBefore 60       # wider date window (slower)
    .\Find-VBRBuilds.ps1 -Download            # probe + download what was found (curl, resumable)
#>
param(
    [string]$Dir = $PSScriptRoot,
    [int]$MinMajor = 12,
    [int]$DaysBefore = 30,
    [int]$DaysAfter = 3,
    [switch]$Download
)
if (-not $Dir) { $Dir = "$env:USERPROFILE\Downloads\Veeam" }

# Label | Build | Release date (KB2680) | known ISO date (if known, tried first)
$releases = @(
  ,@('13.2',            '13.2.0.193',  '2026-12-01', '20261126')
  ,@('13.1.2',          '13.1.2.57',   '2026-10-27', '20261023')
  ,@('13.1.1',          '13.1.1.18',   '2026-08-13', '')
  ,@('13.1',            '13.1.0.411',  '2026-07-29', '20260723')
  ,@('13.0.3',          '13.0.3.63',   '2026-08-25', '')
  ,@('13.0.2',          '13.0.2.29',   '2026-05-27', '20260522')
  ,@('13.0.1 P2',       '13.0.1.2067', '2026-03-12', '')
  ,@('13.0.1 P1',       '13.0.1.1071', '2026-01-06', '')
  ,@('13.0.1',          '13.0.1.180',  '2025-11-19', '')
  ,@('13 Appliance',    '13.0.0.4967', '2025-09-03', '')
  ,@('12.3.2 P4',       '12.3.2.4934', '2026-09-29', '')
  ,@('12.3.2 P3',       '12.3.2.4854', '2026-06-09', '')
  ,@('12.3.2 P2',       '12.3.2.4465', '2026-03-12', '')
  ,@('12.3.2 P1',       '12.3.2.4165', '2025-10-14', '')
  ,@('12.3.2',          '12.3.2.3617', '2025-06-17', '')
  ,@('12.3.1',          '12.3.1.1139', '2025-03-19', '20250315')
  ,@('12.3',            '12.3.0.310',  '2024-12-03', '')
  ,@('12.2',            '12.2.0.334',  '2024-08-28', '')
  ,@('12.1.2',          '12.1.2.172',  '2024-05-21', '')
  ,@('12.1.1',          '12.1.1.56',   '2024-01-17', '')
  ,@('12.1',            '12.1.0.2131', '2023-12-05', '')
  ,@('12 P20230718',    '12.0.0.1420', '2023-07-20', '20230718')
  ,@('12 P20230412',    '12.0.0.1420', '2023-04-14', '20230412')
  ,@('12 P20230223',    '12.0.0.1420', '2023-03-07', '20230223')
  ,@('12 GA',           '12.0.0.1420', '2023-02-14', '')
  ,@('11a P20240304',   '11.0.1.1261', '2024-03-07', '20240304')
  ,@('11a P20230227',   '11.0.1.1261', '2023-03-07', '20230227')
  ,@('11a P20220302',   '11.0.1.1261', '2022-03-12', '20220302')
  ,@('11a P20211211',   '11.0.1.1261', '2021-12-22', '20211211')
  ,@('11a P20211123',   '11.0.1.1261', '2021-11-26', '20211123')
  ,@('11a GA',          '11.0.1.1261', '2021-10-07', '')
  ,@('11 P20210525',    '11.0.0.837',  '2021-06-05', '20210525')
  ,@('11 P20210507',    '11.0.0.837',  '2021-05-12', '20210507')
  ,@('11 P20210401',    '11.0.0.837',  '2021-04-01', '20210401')
  ,@('11 P20210324',    '11.0.0.837',  '2021-03-24', '20210324')
  ,@('11 P20210319',    '11.0.0.837',  '2021-03-23', '20210319')
  ,@('11 GA',           '11.0.0.837',  '2021-02-24', '')
  ,@('10a P20220304',   '10.0.1.4854', '2022-03-12', '20220304')
  ,@('10a CU20210609',  '10.0.1.4854', '2021-06-10', '20210609')
  ,@('10a CU20201202',  '10.0.1.4854', '2020-12-02', '20201202')
  ,@('10a GA',          '10.0.1.4854', '2020-07-30', '')
  ,@('10 GA',           '10.0.0.4461', '2020-02-18', '')
  ,@('9.5 U4b',         '9.5.4.2866',  '2019-07-15', '')
  ,@('9.5 U4a',         '9.5.4.2753',  '2019-03-26', '')
  ,@('9.5 U4',          '9.5.4.2615',  '2019-01-22', '')
)

$UA   = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'
$Base = 'https://download2.veeam.com/VBR'
$csv  = Join-Path $Dir 'VBR-found.csv'
New-Item -ItemType Directory -Force -Path $Dir | Out-Null

function Get-Head($u) {
    try {
        $r = Invoke-WebRequest $u -Method Head -UseBasicParsing -UserAgent $UA -TimeoutSec 15 -ErrorAction Stop
        if ($r.StatusCode -eq 200) { return [int64]"$($r.Headers['Content-Length'])" }
    } catch { }
    return $null
}

function Get-Candidates($label, $b, $rel, $known) {
    $v     = [version]$b
    $major = $v.Major
    $names = @('VeeamBackup&Replication')
    if ($major -eq 13) { $names += 'VeeamSoftwareAppliance' }

    # dates: known ISO date first, then release date going backwards, then a few days after
    $dates = [System.Collections.Generic.List[string]]::new()
    if ($known) { $dates.Add($known) }
    $r = [datetime]$rel
    foreach ($i in 0..$DaysBefore)  { $dates.Add($r.AddDays(-$i).ToString('yyyyMMdd')) }
    foreach ($i in 1..$DaysAfter)   { $dates.Add($r.AddDays($i).ToString('yyyyMMdd')) }
    $dates = $dates | Select-Object -Unique

    foreach ($n in $names) {
        foreach ($d in $dates) {
            "$Base/v$major/${n}_${b}_$d.iso"
            if ($label -match 'P\d{8}|CU\d{8}') { "$Base/v$major/${n}_${b}_P$d.iso" }
        }
    }
    # 9.5 used update names instead of dates
    if ($major -eq 9) {
        $upd = ($label -replace '^9\.5 U', 'Update')
        "$Base/v9/VeeamBackup&Replication_${b}.$upd.iso"
        "https://download2.veeam.com/VeeamBackup&Replication_${b}.$upd.iso"
    }
}

$found = foreach ($rel in $releases) {
    $label, $b, $date, $known = $rel
    if (([version]$b).Major -lt $MinMajor) { continue }

    $hit = $null
    foreach ($u in (Get-Candidates $label $b $date $known)) {
        $len = Get-Head $u
        if ($len) { $hit = [pscustomobject]@{ Version = $label; Build = $b; Date = $date; GB = [math]::Round($len/1GB,2); Bytes = $len; Url = $u }; break }
    }
    if ($hit) { Write-Host ("{0,-16} {1,-13} OK  {2,5} GB  {3}" -f $label, $b, $hit.GB, $hit.Url) -ForegroundColor Green; $hit }
    else      { Write-Host ("{0,-16} {1,-13} --  not found" -f $label, $b) -ForegroundColor DarkGray }
}

$found = @($found | Sort-Object Url -Unique)
$found | Export-Csv $csv -NoTypeInformation -Encoding UTF8
"`n$($found.Count) ISO(s) found -> $csv"

if ($Download) {
    foreach ($f in $found) {
        $dest = Join-Path $Dir ([uri]::UnescapeDataString(($f.Url -split '/')[-1]))
        if ((Test-Path $dest) -and (Get-Item $dest).Length -eq $f.Bytes) { "$($f.Version): already downloaded"; continue }
        "$($f.Version): downloading $($f.GB) GB"
        curl.exe -L -C - --fail -o "$dest" "$($f.Url)"
    }
}
