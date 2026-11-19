# Luolin Music - acceptance gate check (AGENT section 14)
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File toolchain/scripts/gate-check.ps1
# Requires flutter on PATH or FLUTTER_HOME env var. Any gate failure -> exit 1.

$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$app = Join-Path $root 'testing/android-host/md3Music'
$flutterCmd = Get-Command flutter -ErrorAction SilentlyContinue
if ($flutterCmd) { $flutter = $flutterCmd.Source }
elseif ($env:FLUTTER_HOME) { $flutter = Join-Path $env:FLUTTER_HOME 'bin\flutter.bat' }
else { Write-Host 'FAIL: flutter not found (need PATH or FLUTTER_HOME)' -ForegroundColor Red; exit 1 }
$env:FLUTTER_STORAGE_BASE_URL = 'https://storage.flutter-io.cn'
$env:PUB_HOSTED_URL = 'https://pub.flutter-io.cn'
if (-not $env:LOCALAPPDATA) { $env:LOCALAPPDATA = Join-Path $env:USERPROFILE 'AppData\Local' }
if (-not $env:PUB_CACHE) { $env:PUB_CACHE = Join-Path $env:LOCALAPPDATA 'Pub\Cache' }
if (-not $env:PROGRAMFILES) { $env:PROGRAMFILES = 'C:\Program Files' }
if (-not ${env:PROGRAMFILES(X86)}) { ${env:PROGRAMFILES(X86)} = 'C:\Program Files (x86)' }
$allOk = $true

Write-Host '=== Gate 1: flutter analyze (0 error) ===' -ForegroundColor Cyan
Push-Location $app
$out = & $flutter analyze lib/ 2>&1 | Out-String
Pop-Location
$errs = ($out -split "`n") | Where-Object { $_ -match '^\s*error\b' }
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
$bad = Select-String -Path "$linDir\*.dart" -Pattern 'addPlaylistTracks|deletePlaylistTracks' -ErrorAction SilentlyContinue
if ($bad) { $bad | ForEach-Object { Write-Host "$($_.Filename):$($_.LineNumber)" -ForegroundColor Red }; $allOk = $false; Write-Host 'FAIL: R-1' -ForegroundColor Red }
else { Write-Host 'PASS: R-1' -ForegroundColor Green }

Write-Host '=== Gate 4: Doc version v3 ===' -ForegroundColor Cyan
$verOk = $true
foreach ($d in @('PRD.md','TRD.md')) {
  $head = Get-Content (Join-Path $root $d) -TotalCount 5 | Out-String
  if ($head -notmatch 'v3') { Write-Host "$d not v3" -ForegroundColor Red; $verOk = $false }
}
if ($verOk) { Write-Host 'PASS: doc version' -ForegroundColor Green } else { $allOk = $false }

Write-Host '========================='
if ($allOk) { Write-Host 'ALL GATES PASSED' -ForegroundColor Green; exit 0 }
else { Write-Host 'SOME GATES FAILED' -ForegroundColor Red; exit 1 }