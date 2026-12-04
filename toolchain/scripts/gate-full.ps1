# Luolin Music - full test-suite gate (companion to gate-check.ps1)
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File toolchain/scripts/gate-full.ps1
#   ... -Concurrency 1        # serial, most stable but slow
#   ... -Strict               # whole-file known failures are re-run alone and must be green
#
# Design intent (read this):
#   1. This script is NOT "green means pass". It compares against
#      toolchain/gate-known-failures.txt:
#        - failure NOT in list  -> RED    (new problem)
#        - only listed failures -> YELLOW (known, printed, gate lets it through)
#        - listed but absent    -> hint to remove the entry (progress was made)
#   2. Known failures are allowed because there are genuinely flaky tests today.
#      Writing them down is honest; a permanently red gate is useless.
#   3. The list may only shrink. Adding an entry requires a stated reason.

param(
  [int]$Concurrency = 8,
  [string]$KnownFailures = 'toolchain/gate-known-failures.txt',
  [switch]$Strict
)

$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$app = Join-Path $root 'main-code'
$flutterCmd = Get-Command flutter -ErrorAction SilentlyContinue
if ($flutterCmd) { $flutter = $flutterCmd.Source }
elseif ($env:FLUTTER_HOME) { $flutter = Join-Path $env:FLUTTER_HOME 'binlutter.bat' }
else { Write-Host 'FAIL: flutter not found (need PATH or FLUTTER_HOME)' -ForegroundColor Red; exit 1 }
$env:FLUTTER_STORAGE_BASE_URL = 'https://storage.flutter-io.cn'
$env:PUB_HOSTED_URL = 'https://pub.flutter-io.cn'
if (-not $env:LOCALAPPDATA) { $env:LOCALAPPDATA = Join-Path $env:USERPROFILE 'AppDataLocal' }
if (-not $env:PUB_CACHE) { $env:PUB_CACHE = Join-Path $env:LOCALAPPDATA 'PubCache' }
if (-not $env:PROGRAMFILES) { $env:PROGRAMFILES = 'C:Program Files' }

$knownFile = if ([System.IO.Path]::IsPathRooted($KnownFailures)) { $KnownFailures } else { Join-Path $root $KnownFailures }
$known = @()
if (Test-Path $knownFile) {
  $known = Get-Content $knownFile | ForEach-Object { $_.Trim() } | Where-Object { $_ -and -not $_.StartsWith('#') }
} else {
  Write-Host "WARN: known-failures list not found: $knownFile (treated as empty)" -ForegroundColor Yellow
}

function Find-Known([string]$entry) {
  foreach ($k in $known) {
    if ($k.Contains('::')) {
      $parts = $k -split '::', 2
      if ($entry -like ("*" + $parts[0].Trim() + "*") -and $entry -like ("*" + $parts[1].Trim() + "*")) { return $k }
    } elseif ($entry -like ("*" + $k + "*")) { return $k }
  }
  return $null
}

Write-Host "=== Full suite (concurrency=$Concurrency) ===" -ForegroundColor Cyan
$rawLog = Join-Path $root 'tmp\gate-full-raw.log'
New-Item -ItemType Directory -Force -Path (Split-Path $rawLog) | Out-Null
Push-Location $app
$sw = [Diagnostics.Stopwatch]::StartNew()
& $flutter test --reporter compact --concurrency=$Concurrency *> $rawLog
$sw.Stop()
Pop-Location
Write-Host ("duration: {0:N0}s  (raw log: {1})" -f $sw.Elapsed.TotalSeconds, $rawLog)

# 解析策略：不再对整段输出做字符串切分（曾因转义把正则劈成两行，误判上千条）。
# 改为读日志文件，只看末尾 "Failing tests:" 之后的行。
$failures = @()
$lines = @(Get-Content $rawLog)
# 逐行读文件后按 [E] 标记挑失败行：
#   - compact 报告器**不一定**打印 "Failing tests:" 段落（实测有的跑法没有），
#     所以不能只靠那一段；
#   - 也不能对整段输出做 -split（转义曾被模板/字符串处理劈坏，误判上千条）。
foreach ($line in $lines) {
  if (-not $line.Contains('[E]')) { continue }
  $t = $line.Trim()
  $idx = $t.IndexOf('test/')
  if ($idx -ge 0) { $failures += $t.Substring($idx) }
}
$failures = @($failures | Sort-Object -Unique)
# 退出码不能取 $LASTEXITCODE：带 *> 重定向时它不总是更新（曾导致「全绿」被判成已知失败）。
# 直接看日志里的结论行，最可靠。
$code = if ($failures.Count -gt 0 -or @($lines | Where-Object { $_ -match 'Some tests failed' }).Count -gt 0) { 1 } else { 0 }
Write-Host ("parsed failures: {0}  (exit-code view: {1})" -f $failures.Count, $code)
if ($code -eq 0 -and $failures.Count -eq 0) {
  Write-Host 'FULL SUITE CLEAN: all green' -ForegroundColor Green
  if ($known.Count -gt 0) {
    Write-Host ("NOTE: {0} known-failure entries never appeared; consider deleting them:" -f $known.Count) -ForegroundColor Yellow
    $known | ForEach-Object { Write-Host "  - $_" -ForegroundColor Yellow }
  }
  exit 0
}

$unexpected = @()
$hitKnown = @()
foreach ($f in $failures) {
  $k = Find-Known $f
  if ($k) { $hitKnown += ($f + "   <- known entry: " + $k) } else { $unexpected += $f }
}

Write-Host ''
Write-Host ("failures {0}: known {1}, unexpected {2}" -f $failures.Count, $hitKnown.Count, $unexpected.Count) -ForegroundColor Cyan

if ($hitKnown.Count -gt 0) {
  Write-Host '--- known failures (do not block) ---' -ForegroundColor Yellow
  $hitKnown | ForEach-Object { Write-Host "  $_" -ForegroundColor Yellow }
}

if ($unexpected.Count -gt 0) {
  Write-Host '--- NEW failures (block) ---' -ForegroundColor Red
  $unexpected | ForEach-Object { Write-Host "  $_" -ForegroundColor Red }
  Write-Host ''
  Write-Host 'FAIL: failures outside the known list. Fix them, or record why in the list first.' -ForegroundColor Red
  exit 1
}

$stale = @()
foreach ($k in $known) {
  $hit = $false
  foreach ($f in $failures) { if ((Find-Known $f) -eq $k) { $hit = $true } }
  if (-not $hit) { $stale += $k }
}
if ($stale.Count -gt 0) {
  Write-Host 'Hint: these known entries did not fail this run (the list may only shrink):' -ForegroundColor Yellow
  $stale | ForEach-Object { Write-Host "  - $_" -ForegroundColor Yellow }
}

if ($Strict) {
  Write-Host ''
  Write-Host '=== Strict: whole-file known failures must pass when run alone ===' -ForegroundColor Cyan
  $fileEntries = @($known | Where-Object { -not $_.Contains('::') })
  $strictOk = $true
  Push-Location $app
  foreach ($k in $fileEntries) {
    $o2 = & $flutter test $k 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0 -or $o2 -match 'Some tests failed') {
      Write-Host "FAIL: $k still fails alone (not contention; needs a real fix)" -ForegroundColor Red
      $strictOk = $false
    } else {
      Write-Host "PASS: $k green alone" -ForegroundColor Green
    }
  }
  Pop-Location
  if (-not $strictOk) { Write-Host 'FAIL: strict' -ForegroundColor Red; exit 1 }
}

Write-Host ''
Write-Host 'PASS (KNOWN): only known failures, gate lets it through' -ForegroundColor Yellow
exit 0



