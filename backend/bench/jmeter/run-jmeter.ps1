param(
    [string]$TargetHost = "127.0.0.1",
    [int]$Port = 8090,
    [int]$Threads = 32,
    [int]$Loops = 188,
    [string]$Label = "cache-on"
)

$ErrorActionPreference = "Stop"
$Dir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ResultsDir = Join-Path $Dir "results\$Label"
$ReportDir  = Join-Path $Dir "report\$Label"

if (Test-Path $ResultsDir) { Remove-Item -Recurse -Force $ResultsDir }
if (Test-Path $ReportDir)  { Remove-Item -Recurse -Force $ReportDir }
New-Item -ItemType Directory -Force $ResultsDir | Out-Null

Write-Host "[1/2] Warm-up run (discarded to avoid JVM JIT cold-start skew)..."
jmeter -n -t "$Dir\campus-club-loadtest.jmx" `
  "-Jhost=$TargetHost" "-Jport=$Port" "-Jthreads=16" "-Jrampup=1" "-Jloops=80" `
  -l "$ResultsDir\warmup.jtl" | Out-Null

Write-Host "[2/2] Formal run ($Threads threads x $Loops loops) + HTML Dashboard..."
jmeter -n -t "$Dir\campus-club-loadtest.jmx" `
  "-Jhost=$TargetHost" "-Jport=$Port" "-Jthreads=$Threads" "-Jrampup=2" "-Jloops=$Loops" `
  -l "$ResultsDir\result.jtl" `
  -e -o "$ReportDir"

Write-Host "Done! Open report: $ReportDir\index.html"
