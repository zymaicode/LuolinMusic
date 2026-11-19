<#
.SYNOPSIS
  编译 libkugou_server.so（Android，默认仅 arm64-v8a）。
.DESCRIPTION
  移植自 kugou_api_server/rust/build_android.sh，仅保留 Windows/PowerShell 路径。
  NDK 从 ANDROID_NDK_HOME / ANDROID_NDK / <ANDROID_HOME>\ndk 自动查找。
.PARAMETER Abi
  arm64-v8a（默认）| armeabi-v7a | x86 | x86_64 | all
.PARAMETER NoCopy
  只编译不复制到 jniLibs。
#>
[CmdletBinding()]
param(
    [string]$Abi = 'arm64-v8a',
    [switch]$NoCopy,
    [string]$HostDir = ''
)

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
if (-not $HostDir) { $HostDir = Join-Path $repoRoot 'testing\android-host\md3Music' }
$rustDir = Join-Path $HostDir 'kugou_api_server\rust'
$jniRoot = Join-Path $HostDir 'android\app\src\main\jniLibs'

if (-not (Test-Path $rustDir)) { throw "Rust 工程不存在: $rustDir" }

# NDK 查找
$ndk = $null
foreach ($cand in @($env:ANDROID_NDK_HOME, $env:ANDROID_NDK)) {
    if ($cand -and (Test-Path $cand)) { $ndk = $cand; break }
}
if (-not $ndk) {
    $ndkRoot = '<ANDROID_HOME>\ndk'
    if (Test-Path $ndkRoot) {
        $ndk = (Get-ChildItem $ndkRoot -Directory | Sort-Object Name -Descending | Select-Object -First 1).FullName
    }
}
if (-not $ndk) { throw '找不到 Android NDK：请设置 ANDROID_NDK_HOME' }
Write-Host "NDK: $ndk"

$bin = Join-Path $ndk 'toolchains\llvm\prebuilt\windows-x86_64\bin'
if (-not (Test-Path $bin)) { throw "NDK 缺少 Windows LLVM 工具链: $bin" }

# Windows 上 NDK 的 clang 是 .cmd 包装脚本（.exe 只是转发器，直接调用会 os error 193）
$targets = @{
    'arm64-v8a'   = @{ Target='aarch64-linux-android';   Lar='CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER';              Aar='CARGO_TARGET_AARCH64_LINUX_ANDROID_AR';   Cc='aarch64-linux-android24-clang.cmd'; Dir='aarch64-linux-android' }
    'armeabi-v7a' = @{ Target='armv7-linux-androideabi'; Lar='CARGO_TARGET_ARMV7_LINUX_ANDROIDEABI_LINKER';           Aar='CARGO_TARGET_ARMV7_LINUX_ANDROIDEABI_AR'; Cc='armv7a-linux-androideabi24-clang.cmd'; Dir='armv7-linux-androideabi' }
    'x86_64'      = @{ Target='x86_64-linux-android';    Lar='CARGO_TARGET_X86_64_LINUX_ANDROID_LINKER';              Aar='CARGO_TARGET_X86_64_LINUX_ANDROID_AR';    Cc='x86_64-linux-android24-clang.cmd'; Dir='x86_64-linux-android' }
    'x86'         = @{ Target='i686-linux-android';      Lar='CARGO_TARGET_I686_LINUX_ANDROID_LINKER';                Aar='CARGO_TARGET_I686_LINUX_ANDROID_AR';      Cc='i686-linux-android24-clang.cmd'; Dir='i686-linux-android' }
}
$llvmAr = Join-Path $bin 'llvm-ar.exe'
if (-not (Test-Path $llvmAr)) { throw "找不到 llvm-ar: $llvmAr" }

$list = if ($Abi -eq 'all') { $targets.Keys } else { @($Abi) }

Push-Location $rustDir
try {
    foreach ($a in $list) {
        $t = $targets[$a]
        if (-not $t) { throw "未知 ABI: $a" }
        $cc = Join-Path $bin $t.Cc
        if (-not (Test-Path $cc)) { Write-Warning "找不到编译器 $cc，跳过 $a"; continue }

        Write-Host "=== 编译 $a ($($t.Target)) ==="
        $env:CC = $cc
        $env:AR = $llvmAr
        Set-Item -Path "Env:$($t.Lar)" -Value $cc
        Set-Item -Path "Env:$($t.Aar)" -Value $llvmAr

        & cargo build --release --target $t.Target
        if ($LASTEXITCODE -ne 0) { throw "cargo build 失败（$a）" }

        $so = Join-Path $rustDir "target\$($t.Dir)\release\libkugou_server.so"
        if (-not (Test-Path $so)) { throw "产物不存在: $so" }
        $mb = [math]::Round((Get-Item $so).Length / 1MB, 2)
        Write-Host "产物: $so ($mb MB)"

        if (-not $NoCopy) {
            $dstDir = Join-Path $jniRoot $a
            New-Item -ItemType Directory -Force -Path $dstDir | Out-Null
            Copy-Item -Force $so (Join-Path $dstDir 'libkugou_server.so')
            Write-Host "已复制到: $dstDir"
        }
    }
} finally {
    Pop-Location
    foreach ($n in 'CC','AR') { Remove-Item "Env:$n" -ErrorAction SilentlyContinue }
    Get-ChildItem Env: | Where-Object { $_.Name -like 'CARGO_TARGET_*' } | ForEach-Object { Remove-Item "Env:$($_.Name)" -ErrorAction SilentlyContinue }
}