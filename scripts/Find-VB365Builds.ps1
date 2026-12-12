<#
  Find-VB365Builds.ps1
  Probes the Veeam CDN for older VB365 / VBO365 builds (list from KB4106) under several
  known file-name patterns, writes every URL that answers 200 to VB365-found.csv.

  Usage:
    .\Find-VB365Builds.ps1                     # probe all builds (8.7.2.7 .. 1.0)
    .\Find-VB365Builds.ps1 -MinMajor 7         # only v7 and v8
    .\Find-VB365Builds.ps1 -Download           # probe + download what was found (curl, resumable)
#>
param(
    [string]$Dir = "$env:USERPROFILE\Downloads\Veeam",
    [int]$MinMajor = 1,
    [switch]$Download
)

# All console builds from KB4106 (Build | Release date)
$builds = @(
  ,@('8.7.2.7',     '2026-12-01')
  ,@('8.6.0.5021',  '2026-11-18')
  ,@('8.6.0.5011',  '2026-10-27')
  ,@('8.6.0.1102',  '2026-09-14')
  ,@('8.5.0.1014',  '2026-06-29')
  ,@('8.4.0.1457',  '2026-04-16')
  ,@('8.3.0.2201',  '2025-12-18')
  ,@('8.2.0.2202',  '2025-11-06')
  ,@('8.2.0.2008',  '2025-10-23')
  ,@('8.1.2.3301',  '2025-10-24')
  ,@('8.1.2.180',   '2025-07-01')
  ,@('8.1.1.159',   '2025-04-02')
  ,@('8.1.0.3503',  '2025-02-27')
  ,@('8.1.0.331',   '2025-02-11')
  ,@('8.1.0.305',   '2025-01-23')
  ,@('8.0.5.20',    '2024-11-14')
  ,@('8.0.4.29',    '2024-10-30')
  ,@('8.0.3.1073',  '2024-10-16')
  ,@('8.0.3.1044',  '2024-10-08')
  ,@('8.0.2.200',   '2024-09-11')
  ,@('8.0.2.159',   '2024-09-03')
  ,@('7.1.0.2031',  '2024-04-24')
  ,@('7.1.0.1502',  '2024-04-15')
  ,@('7.1.0.1501',  '2024-01-25')
  ,@('7.1.0.1401',  '2023-12-26')
  ,@('7.1.0.1301',  '2023-12-05')
  ,@('7.0.0.4901',  '2024-01-25')
  ,@('7.0.0.4551',  '2023-12-25')
  ,@('7.0.0.4388',  '2023-10-15')
  ,@('7.0.0.4385',  '2023-10-12')
  ,@('7.0.0.3968',  '2023-07-13')
  ,@('7.0.0.3604',  '2023-05-24')
  ,@('7.0.0.3007',  '2023-04-25')
  ,@('7.0.0.2914',  '2023-03-09')
  ,@('7.0.0.2911',  '2023-02-28')
  ,@('6.1.0.1015',  '2023-03-28')
  ,@('6.1.0.438',   '2022-12-20')
  ,@('6.1.0.423',   '2022-10-06')
  ,@('6.1.0.254',   '2022-08-25')
  ,@('6.1.0.222',   '2022-08-10')
  ,@('6.0.0.400',   '2022-07-27')
  ,@('6.0.0.385',   '2022-05-31')
  ,@('6.0.0.379',   '2022-05-05')
  ,@('6.0.0.367',   '2022-03-09')
  ,@('5.0.3.1063',  '2022-02-08')
  ,@('5.0.3.1060',  '2022-01-10')
  ,@('5.0.3.1051',  '2021-12-16')
  ,@('5.0.3.1035',  '2021-10-22')
  ,@('5.0.3.1033',  '2021-09-22')
  ,@('5.0.2.42',    '2021-09-01')
  ,@('5.0.2.22',    '2021-06-28')
  ,@('5.0.1.252',   '2021-05-31')
  ,@('5.0.1.225',   '2021-04-12')
  ,@('5.0.1.207',   '2021-03-12')
  ,@('5.0.1.179',   '2021-02-08')
  ,@('5.0.0.1070',  '2020-12-14')
  ,@('5.0.0.1063',  '2020-12-04')
  ,@('5.0.0.1061',  '2020-12-03')
  ,@('4.0.1.625',   '2021-02-16')
  ,@('4.0.1.612',   '2020-12-24')
  ,@('4.0.1.545',   '2020-07-09')
  ,@('4.0.1.531',   '2020-06-16')
  ,@('4.0.0.2549',  '2020-03-31')
  ,@('4.0.0.2516',  '2020-01-31')
  ,@('4.0.0.1580',  '2020-03-10')
  ,@('4.0.0.1553',  '2020-01-21')
  ,@('4.0.0.1345',  '2019-11-26')
  ,@('3.0.0.422',   '2019-04-02')
  ,@('2.0.0.814',   '2018-12-28')
  ,@('2.0.0.594',   '2018-09-26')
  ,@('2.0.0.567',   '2018-07-24')
  ,@('1.5.0.1099',  '2017-10-03')
  ,@('1.0.0.912',   '2017-01-20')
  ,@('1.0.0.860',   '2016-11-29')
)

$UA    = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'
$hosts = 'download5.veeam.com','download2.veeam.com'
$names = 'VeeamBackupMicrosoft365','VeeamBackupOffice365','VeeamBackupforMicrosoftOffice365','VeeamBackupForMicrosoft365'
$exts  = 'iso','zip'
$csv   = Join-Path $Dir 'VB365-found.csv'
New-Item -ItemType Directory -Force -Path $Dir | Out-Null

function Get-Head($u) {
    try {
        $r = Invoke-WebRequest $u -Method Head -UseBasicParsing -UserAgent $UA -TimeoutSec 15 -ErrorAction Stop
        if ($r.StatusCode -eq 200) { return [int64]"$($r.Headers['Content-Length'])" }
    } catch { }
    return $null
}

$found = foreach ($rel in $builds) {
    $b, $date = $rel
    $major = ([version]$b).Major
    if ($major -lt $MinMajor) { continue }
    $hit = $null
    :probe foreach ($h in $hosts) { foreach ($n in $names) { foreach ($e in $exts) {
        $u = "https://$h/VBO/v$major/${n}_$b.$e"
        $len = Get-Head $u
        if ($len) { $hit = [pscustomobject]@{ Build = $b; Date = $date; GB = [math]::Round($len/1GB,2); Bytes = $len; Url = $u }; break probe }
    } } }
    if ($hit) { Write-Host ("{0,-12} OK   {1,5} GB  {2}" -f $b, $hit.GB, $hit.Url) -ForegroundColor Green; $hit }
    else      { Write-Host ("{0,-12} --   not found" -f $b) -ForegroundColor DarkGray }
}

$found = @($found)
$found | Export-Csv $csv -NoTypeInformation -Encoding UTF8
"`n$($found.Count) of $($builds.Count) builds found -> $csv"

if ($Download) {
    foreach ($f in $found) {
        $dest = Join-Path $Dir ($f.Url -split '/')[-1]
        if ((Test-Path $dest) -and (Get-Item $dest).Length -eq $f.Bytes) { "$($f.Build): already downloaded"; continue }
        "$($f.Build): downloading $($f.GB) GB"
        curl.exe -L -C - --fail -o "$dest" "$($f.Url)"
    }
}
