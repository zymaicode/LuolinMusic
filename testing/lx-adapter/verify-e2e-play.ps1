param([Parameter(Mandatory=$true)][string]$Url, [int]$Seconds = 3, [string]$OutFile = '', [int]$VolumePercent = 10)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

if (-not $OutFile) { $OutFile = Join-Path $env:TEMP 'luolin-e2e.mp3' }

# 1) download
$sw = [System.Diagnostics.Stopwatch]::StartNew()
Invoke-WebRequest -Uri $Url -Headers @{ 'User-Agent' = 'Mozilla/5.0' } -OutFile $OutFile -TimeoutSec 40
$dlMs = $sw.ElapsedMilliseconds
$size = (Get-Item $OutFile).Length
Write-Output ('download: ' + $size + ' bytes in ' + $dlMs + 'ms')

# 2) play via MCI
$sig = 'using System; using System.Text; using System.Runtime.InteropServices; public static class Mci2 { [DllImport("winmm.dll", CharSet = CharSet.Auto)] public static extern int mciSendString(string c, StringBuilder r, int l, IntPtr h); }'
Add-Type -TypeDefinition $sig
$buf = New-Object System.Text.StringBuilder 512
function Cmd([string]$c) { $null = $buf.Clear(); $rc = [Mci2]::mciSendString($c, $buf, $buf.Capacity, [IntPtr]::Zero); return @{ rc = $rc; out = $buf.ToString() } }
$a = 'lltest'
Cmd "close $a" | Out-Null
$o = Cmd ('open "' + $OutFile + '" type mpegvideo alias ' + $a)
if ($o.rc -ne 0) { Write-Output ('MCI open FAILED rc=' + $o.rc); exit 2 }
$len = [int64](Cmd "status $a length").out
Write-Output ('source length: ' + $len + 'ms (' + [math]::Round($len/1000,1) + 's)')
Cmd "set $a time format milliseconds" | Out-Null
Cmd "play $a" | Out-Null
Start-Sleep -Milliseconds 400
$p1 = [int64](Cmd "status $a position").out
Start-Sleep -Seconds $Seconds
$p2 = [int64](Cmd "status $a position").out
$mode = (Cmd "status $a mode").out
Cmd "stop $a" | Out-Null; Cmd "close $a" | Out-Null
$adv = $p2 - $p1
Write-Output ('position: ' + $p1 + ' -> ' + $p2 + ' ms (advanced ' + $adv + ' ms), mode=' + $mode)
if ($adv -gt ($Seconds * 600)) { Write-Output 'RESULT: PASS - real playback confirmed (MCI position advanced)' }
else { Write-Output 'RESULT: FAIL - position did not advance' }