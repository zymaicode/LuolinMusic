<#
.SYNOPSIS
  构建洛林音乐 Android 端（md3 宿主 + lite flavor）。
.DESCRIPTION
  封装了环境变量、全局 gradle init 临时禁用、java daemon 清理等已知坑。
  详见 memory/errors/20261115-android-build-environment.md
.PARAMETER Mode
  debug（默认）或 release。
.EXAMPLE
  pwsh -File toolchain/scripts/build-android.ps1
#>
[CmdletBinding()]
param(
    [ValidateSet('debug','release')][string]$Mode = 'debug',
    [string]$FlutterRoot = '<FLUTTER_HOME>',
    [string]$AndroidSdk  = '<ANDROID_HOME>',
    [string]$HostDir     = ''
)

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
if (-not $HostDir) { $HostDir = Join-Path $repoRoot 'testing\android-host\md3Music' }

function Check-Path($p, $what) {
    if (-not (Test-Path $p)) { throw "$what 不存在: $p" }
}

Check-Path $FlutterRoot 'Flutter SDK'
Check-Path $AndroidSdk 'Android SDK'
Check-Path $HostDir 'md3 宿主目录'

$flutter = Join-Path $FlutterRoot 'bin\flutter.bat'
Check-Path $flutter 'flutter.bat'

# NDK 版本校验：md3 需要 28.2.13676358（缺失时 Flutter 构建会失败）
$ndk = Join-Path $AndroidSdk 'ndk\28.2.13676358'
if (-not (Test-Path (Join-Path $ndk 'source.properties'))) {
    Write-Warning "NDK 28.2.13676358 缺失或不完整：$ndk"
    Write-Warning "安装：`$env:JAVA_HOME='C:\Program Files\Java\latest\jdk-21'; & '<sdk>\cmdline-tools\latest\bin\sdkmanager.bat' --sdk_root=$AndroidSdk --install 'ndk;28.2.13676358'"
}

# 全局 gradle init 会与 Flutter 的仓库模式冲突，构建期间临时禁用
$init = Join-Path $env:USERPROFILE '.gradle\init.gradle'
$bak  = "$init.luolin-disabled"
$restoreInit = $false
if (Test-Path $init) {
    Move-Item -Force $init $bak
    $restoreInit = $true
    Write-Host '已临时禁用全局 gradle init.gradle'
}

try {
    Get-Process java -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2

    $env:FLUTTER_STORAGE_BASE_URL = 'https://storage.flutter-io.cn'
    $env:PUB_HOSTED_URL          = 'https://pub.flutter-io.cn'
    $env:ANDROID_HOME            = $AndroidSdk
    $env:ANDROID_SDK_ROOT        = $AndroidSdk

    Push-Location $HostDir
    try {
        Write-Host "开始构建：$Mode / lite"
        $args = @('build', 'apk', "--$Mode", '--flavor', 'lite')
        & $flutter @args
        if ($LASTEXITCODE -ne 0) { throw "flutter build 失败（退出码 $LASTEXITCODE）" }
        $apk = Join-Path $HostDir "build\app\outputs\flutter-apk\app-lite-$Mode.apk"
        if (Test-Path $apk) {
            $mb = [math]::Round((Get-Item $apk).Length / 1MB, 2)
            Write-Host "APK: $apk ($mb MB)"
        } else {
            Write-Warning "未找到预期 APK：$apk"
        }
    } finally { Pop-Location }
} finally {
    if ($restoreInit -and (Test-Path $bak)) {
        Move-Item -Force $bak $init
        Write-Host '已恢复全局 gradle init.gradle'
    }
}