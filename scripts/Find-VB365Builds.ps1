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

# All console builds from KB4106 (8.7.2.7 down to 1.0)
$builds = @(
  '8.7.2.7','8.6.0.5021','8.6.0.5011','8.6.0.1102','8.5.0.1014','8.4.0.1457','8.3.0.2201',
  '8.2.0.2202','8.2.0.2008','8.1.2.3301','8.1.2.180','8.1.1.159','8.1.0.3503','8.1.0.331','8.1.0.305',
  '8.0.5.20','8.0.4.29','8.0.3.1073','8.0.3.1044','8.0.2.200','8.0.2.159',
  '7.1.0.2031','7.1.0.1502','7.1.0.1501','7.1.0.1401','7.1.0.1301',
  '7.0.0.4901','7.0.0.4551','7.0.0.4388','7.0.0.4385','7.0.0.3968','7.0.0.3604','7.0.0.3007','7.0.0.2914','7.0.0.2911',
  '6.1.0.1015','6.1.0.438','6.1.0.423','6.1.0.254','6.1.0.222',
  '6.0.0.400','6.0.0.385','6.0.0.379','6.0.0.367',
  '5.0.3.1063','5.0.3.1060','5.0.3.1051','5.0.3.1035','5.0.3.1033','5.0.2.42','5.0.2.22',
  '5.0.1.252','5.0.1.225','5.0.1.207','5.0.1.179','5.0.0.1070','5.0.0.1063','5.0.0.1061',
  '4.0.1.625','4.0.1.612','4.0.1.545','4.0.1.531','4.0.0.2549','4.0.0.2516','4.0.0.1580','4.0.0.1553','4.0.0.1345',
  '3.0.0.422','2.0.0.814','2.0.0.594','2.0.0.567','1.5.0.1099','1.0.0.912','1.0.0.860'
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

$found = foreach ($b in $builds) {
    $major = ([version]$b).Major
    if ($major -lt $MinMajor) { continue }
    $hit = $null
    :probe foreach ($h in $hosts) { foreach ($n in $names) { foreach ($e in $exts) {
        $u = "https://$h/VBO/v$major/${n}_$b.$e"
        $len = Get-Head $u
        if ($len) { $hit = [pscustomobject]@{ Build = $b; GB = [math]::Round($len/1GB,2); Bytes = $len; Url = $u }; break probe }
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
