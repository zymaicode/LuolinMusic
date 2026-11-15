param([Parameter(Mandatory=$true)][string]$Url, [int]$Seconds = 3, [double]$Volume = 0.15)
$ErrorActionPreference = 'Stop'
try {
  Add-Type -AssemblyName PresentationCore
  Add-Type -AssemblyName WindowsBase
} catch { Write-Output ('ADD-TYPE FAILED: ' + $_.Exception.Message); exit 2 }

$mp = New-Object System.Windows.Media.MediaPlayer
$script:opened = $false; $script:failed = $null; $script:openMs = 0
$sw = [System.Diagnostics.Stopwatch]::StartNew()
Register-ObjectEvent -InputObject $mp -EventName MediaOpened -Action { $script:opened = $true; $script:openMs = 'ok' } | Out-Null
Register-ObjectEvent -InputObject $mp -EventName MediaFailed -Action { $script:failed = 'MediaFailed' } | Out-Null

$mp.Open([Uri]$Url)
$frame = New-Object System.Windows.Threading.DispatcherFrame
$deadline = (Get-Date).AddSeconds(15)
while (-not $script:opened -and -not $script:failed -and (Get-Date) -lt $deadline) {
  [System.Windows.Threading.Dispatcher]::CurrentDispatcher.Invoke([System.Windows.Threading.DispatcherPriority]::Background, [action]{})
  Start-Sleep -Milliseconds 100
}
$openElapsed = $sw.ElapsedMilliseconds

if ($script:failed) { Write-Output ('OPEN FAILED: ' + $script:failed); exit 3 }
if (-not $script:opened) { Write-Output 'OPEN TIMEOUT (15s)'; exit 4 }

Write-Output ('opened: ' + $openElapsed + 'ms  naturalDuration=' + [math]::Round($mp.NaturalDuration.TimeSpan.TotalSeconds,1) + 's  hasAudio=' + $mp.HasAudio + '  hasVideo=' + $mp.HasVideo)

$mp.Volume = $Volume
$mp.Play()
Start-Sleep -Milliseconds 700
$p1 = $mp.Position.TotalMilliseconds
Start-Sleep -Seconds $Seconds
$p2 = $mp.Position.TotalMilliseconds
$mp.Stop(); $mp.Close()

$advanced = $p2 - $p1
Write-Output ('position: ' + [math]::Round($p1) + 'ms -> ' + [math]::Round($p2) + 'ms  advanced=' + [math]::Round($advanced) + 'ms')
if ($advanced -gt ($Seconds * 1000 * 0.6)) { Write-Output 'RESULT: OK 播放推进正常（确实在解码并输出）' } else { Write-Output 'RESULT: SUSPECT 播放位置几乎未推进' }