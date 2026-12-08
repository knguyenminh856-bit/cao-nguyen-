@echo off
setlocal EnableExtensions
chcp 65001 >nul
cd /d "d:\cao nguyen"

echo ====================================================================
echo   CAO NGUYEN HD-2D - TAT CHAY NGAM ^& GIAI PHONG RAM
echo ====================================================================

powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$ErrorActionPreference = 'SilentlyContinue';" ^
  "$stopped = @();" ^
  "function Stop-Target([int]$procId, [string]$label) {" ^
  "  if ($procId -le 0 -or $procId -eq $PID) { return }" ^
  "  $p = Get-Process -Id $procId;" ^
  "  if ($null -eq $p) { return }" ^
  "  $mb = [math]::Round($p.WorkingSet64 / 1MB, 1);" ^
  "  Stop-Process -Id $procId -Force;" ^
  "  $script:stopped += [PSCustomObject]@{ Label = $label; PID = $procId; Name = $p.ProcessName; RAM_MB = $mb };" ^
  "}" ^
  "Get-Process -Name 'cloudflared' | ForEach-Object { Stop-Target $_.Id 'Cloudflared Tunnel' };" ^
  "$ports = @(8420, 4000);" ^
  "foreach ($port in $ports) {" ^
  "  $tag = if ($port -eq 8420) { 'Web Inspector (Port 8420)' } else { 'LLM Proxy (Port 4000)' };" ^
  "  $conns = Get-NetTCPConnection -LocalPort $port -State Listen;" ^
  "  if ($conns) {" ^
  "    $conns | Select-Object -ExpandProperty OwningProcess -Unique | ForEach-Object { Stop-Target $_ $tag };" ^
  "  } else {" ^
  "    netstat -ano -p TCP | Select-String (\":\" + $port + \"\\s+.*LISTENING\\s+(\\d+)\") | ForEach-Object {" ^
  "      $m = [regex]::Match($_.Line, 'LISTENING\\s+(\\d+)$');" ^
  "      if ($m.Success) { Stop-Target ([int]$m.Groups[1].Value) $tag }" ^
  "    };" ^
  "  }" ^
  "}" ^
  "Get-CimInstance Win32_Process | Where-Object { $_.Name -match '^python' -and $_.CommandLine -match 'inspector[\\\\/]server\\.py|run_with_tunnel\\.py' } | ForEach-Object {" ^
  "  Stop-Target ([int]$_.ProcessId) 'Python Inspector Server';" ^
  "};" ^
  "if ($stopped.Count -eq 0) {" ^
  "  Write-Host '  [OK] Khong co tien trinh chay ngam nao (8420 / 4000 / cloudflared).' -ForegroundColor Green;" ^
  "} else {" ^
  "  $totalMb = [math]::Round(($stopped | Measure-Object -Property RAM_MB -Sum).Sum, 1);" ^
  "  Write-Host ('  [DA TAT] ' + $stopped.Count + ' tien trinh · Giai phong ~' + $totalMb + ' MB RAM:') -ForegroundColor Cyan;" ^
  "  $stopped | ForEach-Object {" ^
  "    Write-Host ('    - ' + $_.Label + ' | PID ' + $_.PID + ' (' + $_.Name + ') · ' + $_.RAM_MB + ' MB');" ^
  "  };" ^
  "}"

echo ====================================================================
echo   Hoan tat don dep tien trinh chay ngam.
echo ====================================================================
endlocal
