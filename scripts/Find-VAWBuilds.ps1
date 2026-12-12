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
# Label | Build
$releases = @(
  ,@('13.2',       '13.2.0.151')
  ,@('13.1.2',     '13.1.2.812')
  ,@('13.1.1',     '13.1.1.700')
  ,@('13.1',       '13.1.0.544')
  ,@('13.0.4',     '13.0.4.1341')
  ,@('13.0.3',     '13.0.3.1220')
  ,@('13.0.2',     '13.0.2.1102')
  ,@('13.0.1 P1',  '13.0.1.1009')
  ,@('13.0.1',     '13.0.1.120')
  ,@('13',         '13.0.0.835')
  ,@('6.3.4',      '6.3.4.207')
  ,@('6.3.3',      '6.3.3.38')
  ,@('6.3.2.1302', '6.3.2.1302')
  ,@('6.3.2',      '6.3.2.1205')
  ,@('6.3.1',      '6.3.1.1074')
  ,@('6.3',        '6.3.0.177')
  ,@('6.2',        '6.2.0.121')
  ,@('6.1.2',      '6.1.2.134')
  ,@('6.1',        '6.1.0.349')
  ,@('6.0.2',      '6.0.2.1090')
  ,@('6 GA',       '6.0.0.960')
  ,@('6 RTM',      '6.0.0.959')
  ,@('5.0.3.5029', '5.0.3.5029')
  ,@('5.0.3',      '5.0.3.4708')
  ,@('5.0.2',      '5.0.2.4680')
  ,@('5.0.1 GA',   '5.0.1.4584')
  ,@('5 GA',       '5.0.0.4301')
  ,@('5 RTM',      '5.0.0.4300')
  ,@('4.0.2',      '4.0.2.2208')
  ,@('4.0.1',      '4.0.1.2169')
  ,@('4',          '4.0.0.1811')
  ,@('3.0.2',      '3.0.2.1170')
  ,@('3.0.1',      '3.0.1.1039')
  ,@('3',          '3.0.0.748')
  ,@('2.2',        '2.2.0.589')
  ,@('2.1',        '2.1.0.423')
  ,@('2.0',        '2.0.0.700')
  ,@('1.5',        '1.5.0.306')
  ,@('1.1',        '1.1.1.212')
  ,@('1.0',        '1.0.0.1954')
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
    $label, $b = $rel
    if (([version]$b).Major -lt $MinMajor) { continue }
    $hit = $null
    foreach ($u in (Get-Candidates $b)) {
        $len = Get-Head $u
        if ($len) {
            $hit = [pscustomobject]@{
                Version = $label
                Build   = $b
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
