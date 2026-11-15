<#
.SYNOPSIS
  检查洛林音乐开发/构建所需工具链，输出缺口清单。

.DESCRIPTION
  逐个探测命令版本；统计仓库所在盘符剩余空间。
  仅当核心工具（node / git）缺失时返回非 0，其余为提示。

.EXITCODE
  0 = 核心工具齐备；1 = 核心工具缺失
#>
[CmdletBinding()]
param(
    [int]$MinFreeGB = 10
)

$ErrorActionPreference = 'Continue'

$specs = @(
    @{ Name = 'node';    Args = '--version'; Core = $true;  Why = '适配层/治理层运行时' },
    @{ Name = 'npm';     Args = '--version'; Core = $false; Why = '依赖安装' },
    @{ Name = 'pnpm';    Args = '--version'; Core = $false; Why = 'Windows 端(Electron)' },
    @{ Name = 'git';     Args = '--version'; Core = $true;  Why = '版本控制/门禁脚本' },
    @{ Name = 'java';    Args = '-version';  Core = $false; Why = 'Android 构建' },
    @{ Name = 'python';  Args = '--version'; Core = $false; Why = '脚本工具' },
    @{ Name = 'rustc';   Args = '--version'; Core = $false; Why = '内嵌服务(Rust)' },
    @{ Name = 'cargo';   Args = '--version'; Core = $false; Why = 'Rust 构建' },
    @{ Name = 'flutter'; Args = '--version'; Core = $false; Why = 'Android 端(Flutter)' },
    @{ Name = 'dart';    Args = '--version'; Core = $false; Why = 'Dart 工具链' }
)

$rows = @()
$missingCore = @()
$missingOther = @()

foreach ($s in $specs) {
    $cmd = Get-Command $s.Name -ErrorAction SilentlyContinue
    if (-not $cmd) {
        $rows += [pscustomobject]@{ Tool = $s.Name; Status = 'MISSING'; Version = '-'; Note = $s.Why }
        if ($s.Core) { $missingCore += $s.Name } else { $missingOther += $s.Name }
        continue
    }
    $ver = (& $s.Name $s.Args.Split(' ') 2>&1 | Select-Object -First 1)
    if ($null -eq $ver) { $ver = '-' }
    $ver = ($ver -as [string]).Trim()
    if ($ver.Length -gt 60) { $ver = $ver.Substring(0, 60) }
    $rows += [pscustomobject]@{ Tool = $s.Name; Status = 'OK'; Version = $ver; Note = $s.Why }
}

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$drive = (Split-Path -Qualifier $repoRoot).TrimEnd(':')
$disk = Get-PSDrive -Name $drive -ErrorAction SilentlyContinue
$freeGB = if ($disk) { [math]::Round($disk.Free / 1GB, 1) } else { -1 }

$rows | Format-Table -AutoSize | Out-String -Width 160 | Write-Output
Write-Output ("仓库: {0}" -f $repoRoot)
Write-Output ("剩余空间: {0} GB (阈值 {1} GB) {2}" -f $freeGB, $MinFreeGB, $(if ($freeGB -lt $MinFreeGB) { '<-- 偏低' } else { '' }))

if ($missingCore.Count -gt 0) {
    Write-Output ("FAIL 核心工具缺失: {0}" -f ($missingCore -join ', '))
    exit 1
}
if ($missingOther.Count -gt 0) {
    Write-Output ("WARN 可选工具缺失: {0}" -f ($missingOther -join ', '))
}
Write-Output 'OK 核心工具齐备'
exit 0
