$ErrorActionPreference = 'Continue'
# BT-Proxy Tunnel Watchdog: раз в минуту проверяет SOCKS-тоннель И PAC-сервер,
# при сбое перезапускает соответствующую задачу.
# PAC-проверка добавлена 16.11.2026 (кейс F7P29UB): PAC умирал, а watchdog писал CHECK_OK.
$log = 'C:\BT-Proxy\watchdog.log'
function Log($m) { Add-Content -LiteralPath $log -Value ("[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $m) }

# --- 1) SOCKS-тоннель ---
$socksOk = $false
try {
  $null = & curl.exe -s -o NUL -m 12 --socks5-hostname 127.0.0.1:1080 https://web.telegram.org/ 2>&1
  $socksOk = ($LASTEXITCODE -eq 0)
} catch { $socksOk = $false }
if (-not $socksOk) {
  Log 'SOCKS_FAIL - restarting tunnel task'
  try {
    Stop-ScheduledTask -TaskName 'BT-Proxy Telegram Tunnel' -ErrorAction SilentlyContinue
    Get-Process plink -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 3
    Start-ScheduledTask -TaskName 'BT-Proxy Telegram Tunnel'
    Start-Sleep -Seconds 10
    $null = & curl.exe -s -o NUL -m 12 --socks5-hostname 127.0.0.1:1080 https://web.telegram.org/ 2>&1
    if ($LASTEXITCODE -eq 0) { Log 'SOCKS_RESTART_OK' } else { Log 'SOCKS_RESTART_STILL_FAIL' }
  } catch { Log ('SOCKS_RESTART_ERROR: ' + $_.Exception.Message) }
}

# --- 2) PAC-сервер ---
$pacOk = $false
try {
  $null = & curl.exe -s -o NUL -m 8 http://127.0.0.1:8081/proxy.pac 2>&1
  $pacOk = ($LASTEXITCODE -eq 0)
} catch { $pacOk = $false }
if (-not $pacOk) {
  Log 'PAC_FAIL - restarting PAC task'
  try {
    Stop-ScheduledTask -TaskName 'BT-Proxy PAC Server' -ErrorAction SilentlyContinue
    Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
      Where-Object { $_.CommandLine -match 'pac-server\.ps1' } |
      ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    Start-Sleep -Seconds 3
    Start-ScheduledTask -TaskName 'BT-Proxy PAC Server'
    Start-Sleep -Seconds 8
    $null = & curl.exe -s -o NUL -m 8 http://127.0.0.1:8081/proxy.pac 2>&1
    if ($LASTEXITCODE -eq 0) { Log 'PAC_RESTART_OK' } else { Log 'PAC_RESTART_STILL_FAIL' }
  } catch { Log ('PAC_RESTART_ERROR: ' + $_.Exception.Message) }
}

if ($socksOk -and $pacOk) { Log 'CHECK_OK' }
