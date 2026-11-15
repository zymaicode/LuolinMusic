param([Parameter(Mandatory=$true)][string]$Url, [int]$Seconds = 3, [int]$VolumePercent = 12)
$ErrorActionPreference = 'Stop'
try { $wmp = New-Object -ComObject WMPlayer.OCX } catch { Write-Output ('WMP COM FAILED: ' + $_.Exception.Message); exit 2 }
$wmp.settings.volume = $VolumePercent
$wmp.settings.mute = $false

$sw = [System.Diagnostics.Stopwatch]::StartNew()
$wmp.URL = $Url
$wmp.controls.play()

$opened = $false
for ($i = 0; $i -lt 150; $i++) {
  try { if ($wmp.currentMedia -and $wmp.currentMedia.duration -gt 0) { $opened = $true; break } } catch {}
  Start-Sleep -Milliseconds 100
}
$openMs = $sw.ElapsedMilliseconds
if (-not $opened) { Write-Output 'MEDIA DID NOT OPEN (15s)'; exit 3 }
$dur = [math]::Round([double]$wmp.currentMedia.duration, 1)
Write-Output ('opened: ' + $openMs + 'ms  duration=' + $dur + 's  playState=' + $wmp.playState)

Start-Sleep -Milliseconds 500
$p1 = [double]$wmp.controls.currentPosition
Start-Sleep -Seconds $Seconds
$p2 = [double]$wmp.controls.currentPosition
$wmp.controls.stop()
$p3 = $p2 - $p1
Write-Output ('position: ' + [math]::Round($p1,2) + 's -> ' + [math]::Round($p2,2) + 's  advanced=' + [math]::Round($p3,2) + 's')
if ($p3 -gt ($Seconds * 0.6)) { Write-Output 'RESULT: OK 实际解码并播放（位置正常推进）' } else { Write-Output 'RESULT: SUSPECT 位置几乎未推进' }