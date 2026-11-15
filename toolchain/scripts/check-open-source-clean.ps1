<#
.SYNOPSIS
  校验 open-source/ 参考仓是否被污染（只读铁律的自动化门禁）。

.DESCRIPTION
  对 open-source/ 下每个 git 仓执行 git status --porcelain：
    非空 -> FAIL（有未提交改动 = 违反铁律 2）
  另检查 .git 是否存在、统计只读文件比例（提示，不影响退出码）。

.EXITCODE
  0 = 全部洁净；1 = 存在被修改的仓或缺失 .git
#>
[CmdletBinding()]
param(
    [string]$Root = (Join-Path $PSScriptRoot '..\..\open-source'),
    [switch]$Quiet
)

$ErrorActionPreference = 'Stop'
if (-not (Test-Path $Root)) {
    Write-Error "open-source 目录不存在: $Root"
    exit 2
}

$repos = Get-ChildItem -Path $Root -Directory -ErrorAction SilentlyContinue
if (-not $repos) {
    Write-Output "open-source 下未发现仓库目录"
    exit 0
}

$fail = 0
$rows = @()

foreach ($repo in $repos) {
    $path = $repo.FullName
    $hasGit = Test-Path (Join-Path $path '.git')
    $branch = '-'; $head = '-'; $dirty = '-'

    if ($hasGit) {
        $branch = (& git -C $path rev-parse --abbrev-ref HEAD 2>$null)
        $head = (& git -C $path rev-parse --short HEAD 2>$null)
        $porcelain = @(& git -C $path status --porcelain 2>$null)
        $dirty = ($porcelain | Where-Object { $_ -ne '' }).Count
        if ($dirty -gt 0) { $fail = 1 }
        if ([string]::IsNullOrWhiteSpace($branch)) { $branch = '?' }
        if ([string]::IsNullOrWhiteSpace($head)) { $head = '?' }
    } else {
        $fail = 1
    }

    $roCount = 0; $fileCount = 0
    Get-ChildItem -Path $path -Recurse -File -Force -ErrorAction SilentlyContinue | ForEach-Object {
        $fileCount++
        if ($_.IsReadOnly) { $roCount++ }
    }
    $roPct = if ($fileCount -gt 0) { [math]::Round(100 * $roCount / $fileCount, 1) } else { 0 }

    $rows += [pscustomobject]@{
        Repo     = $repo.Name
        HasGit   = $(if ($hasGit) { 'yes' } else { 'NO' })
        Branch   = $branch
        HEAD     = $head
        Dirty    = $dirty
        Files    = $fileCount
        ReadOnly = "$roPct%"
        Verdict  = $(if ($hasGit -and $dirty -eq 0) { 'OK' } else { 'FAIL' })
    }
}

if (-not $Quiet) {
    $rows | Format-Table -AutoSize | Out-String -Width 160 | Write-Output
}

$failed = @($rows | Where-Object { $_.Verdict -ne 'OK' })
if ($failed.Count -gt 0) {
    Write-Output ("FAIL: {0} 个仓不洁净 -> {1}" -f $failed.Count, (($failed | ForEach-Object { $_.Repo }) -join ', '))
    exit 1
}

Write-Output ("OK: {0} 个仓全部洁净（git status 为空）" -f $rows.Count)
exit 0
