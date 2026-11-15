param([Parameter(Mandatory=$true)][string]$File, [int]$Seconds = 3)
$ErrorActionPreference = 'Stop'

$sig = @'
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class Mci {
  [DllImport("winmm.dll", CharSet = CharSet.Auto)]
  public static extern int mciSendString(string cmd, StringBuilder ret, int retLen, IntPtr hwnd);
}
'@
Add-Type -TypeDefinition $sig

$buf = New-Object System.Text.StringBuilder 512
function Mci-Cmd([string]$cmd) {
  $null = $buf.Clear()
  $rc = [Mci]::mciSendString($cmd, $buf, $buf.Capacity, [IntPtr]::Zero)
  return @{ rc = $rc; out = $buf.ToString() }
}

$alias = 'luolintest'
Mci-Cmd "close $alias" | Out-Null
$open = Mci-Cmd ("open " + [char]34 + $File + [char]34 + " type mpegvideo alias $alias")
if ($open.rc -ne 0) {
  Write-Output ('MCI open FAILED rc=' + $open.rc)
  exit 2
}

$len = Mci-Cmd "status $alias length"
Write-Output ('opened: length=' + $len.out + 'ms')

Mci-Cmd "set $alias time format milliseconds" | Out-Null
$t0 = Get-Date
Mci-Cmd "play $alias" | Out-Null
Start-Sleep -Milliseconds 400
$p1 = [int](Mci-Cmd "status $alias position").out
Start-Sleep -Seconds $Seconds
$p2 = [int](Mci-Cmd "status $alias position").out
$mode = (Mci-Cmd "status $alias mode").out
Mci-Cmd "stop $alias" | Out-Null
Mci-Cmd "close $alias" | Out-Null

$adv = $p2 - $p1
Write-Output ('position: ' + $p1 + 'ms -> ' + $p2 + 'ms  advanced=' + $adv + 'ms  mode=' + $mode)
if ($adv -gt ($Seconds * 600)) { Write-Output 'RESULT: OK 真实播放（MCI 位置正常推进）' } else { Write-Output 'RESULT: SUSPECT 位置几乎未推进' }