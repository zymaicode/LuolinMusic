# Luolin Music - acceptance gate check (AGENT section 14)
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File toolchain/scripts/gate-check.ps1
#   ... -Fast      # 跳过全量测试（热循环用，约 40s；不用于提交前）
# Requires flutter on PATH or FLUTTER_HOME env var. Any gate failure -> exit 1.
#
# 门禁构成（2026-12-05 起）：
#   Gate 1  flutter analyze 0 error
#   Gate 2  洛林内核 4 个单测
#   Gate 3  红线 R-1（Lin 不得写酷狗云端）
#   Gate 4  文档版本 v3
#   Gate 5  全量测试（约 3 分钟，5400+ 用例）
#
# 为什么 Gate 5 进来了：之前门禁只看 4 项，导致 56 个测试长期红着没人知道。
# 全量连续两次 CLEAN（2026-12-05，189s / 195s）后才并入；再出现红就是真问题。
# 已知失败清单（gate-known-failures.txt）当前为空；留给将来确属外因的条目，
# 并有专门的 gate-full.ps1 做比对与 -Strict 复跑。

param([switch]$Fast)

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
$allOk = $true

Write-Host '=== Gate 1: flutter analyze (0 error) ===' -ForegroundColor Cyan
Push-Location $app
$out = & $flutter analyze lib/ 2>&1 | Out-String
Pop-Location
$errs = ($out -split "?
") | Where-Object { $_ -match '^s*error' }
if ($errs) { $errs | ForEach-Object { Write-Host $_ -ForegroundColor Red }; $allOk = $false; Write-Host 'FAIL: analyze' -ForegroundColor Red }
else { Write-Host 'PASS: analyze' -ForegroundColor Green }

Write-Host '=== Gate 2: Luolin module unit tests ===' -ForegroundColor Cyan
Push-Location $app
foreach ($t in @('lin_alive_state_machine_test.dart','candidate_pool_test.dart','lin_url_probe_test.dart','lin_disc_artwork_test.dart')) {
  $out = & $flutter test "test/services/$t" 2>&1 | Out-String
  if ($LASTEXITCODE -ne 0 -or $out -match 'Some tests failed') {
    Write-Host "FAIL: $t" -ForegroundColor Red; $allOk = $false
  } else { Write-Host "PASS: $t" -ForegroundColor Green }
}
Pop-Location

Write-Host '=== Gate 3: Red line R-1 (Lin must not write Kugou cloud) ===' -ForegroundColor Cyan
$linDir = Join-Path $app 'lib/services/lin'
$bad = Select-String -Path "$linDir*.dart" -Pattern 'addPlaylistTracks|deletePlaylistTracks' -ErrorAction SilentlyContinue
if ($bad) { $bad | ForEach-Object { Write-Host "$($_.Filename):$($_.LineNumber)" -ForegroundColor Red }; $allOk = $false; Write-Host 'FAIL: R-1' -ForegroundColor Red }
else { Write-Host 'PASS: R-1' -ForegroundColor Green }

Write-Host '=== Gate 4: Doc version v3 ===' -ForegroundColor Cyan
$verOk = $true
foreach ($d in @('PRD.md','TRD.md')) {
  $head = Get-Content (Join-Path $root $d) -TotalCount 5 | Out-String
  if ($head -notmatch 'v3') { Write-Host "$d not v3" -ForegroundColor Red; $verOk = $false }
}
if ($verOk) { Write-Host 'PASS: doc version' -ForegroundColor Green } else { $allOk = $false }

if ($Fast) {
  Write-Host '=== Gate 5: full test suite SKIPPED (-Fast) ===' -ForegroundColor Yellow
} else {
  Write-Host '=== Gate 5: full test suite ===' -ForegroundColor Cyan
  $rawLog = Join-Path (Join-Path $root 'tmp') 'gate-check-full.log'
  New-Item -ItemType Directory -Force -Path (Split-Path $rawLog) | Out-Null
  Push-Location $app
  $sw = [Diagnostics.Stopwatch]::StartNew()
  & $flutter test --reporter compact --concurrency=8 *> $rawLog
  $sw.Stop()
  Pop-Location
  # 结论只看日志文本：带 *> 重定向时 $LASTEXITCODE 不可靠（踩过坑）。
  $lines = @(Get-Content $rawLog)
  $failed = @($lines | Where-Object { $_.Contains('[E]') })
  if (@($lines | Where-Object { $_ -match 'Some tests failed' }).Count -gt 0 -or $failed.Count -gt 0) {
    Write-Host ("FAIL: full suite ({0} failing)" -f $failed.Count) -ForegroundColor Red
    $failed | Select-Object -First 15 | ForEach-Object { Write-Host ('  ' + $_.Trim()) -ForegroundColor Red }
    Write-Host ("  raw log: " + $rawLog) -ForegroundColor Red
    $allOk = $false
  } else {
    Write-Host ("PASS: full suite ({0:N0}s, raw log: {1})" -f $sw.Elapsed.TotalSeconds, $rawLog) -ForegroundColor Green
  }
}

Write-Host '========================='
if ($allOk) { Write-Host 'ALL GATES PASSED' -ForegroundColor Green; exit 0 }
else { Write-Host 'SOME GATES FAILED' -ForegroundColor Red; exit 1 }
