$ErrorActionPreference = 'Continue'
# BT-Proxy: локальный HTTP-сервер PAC-файла (127.0.0.1:8081 -> C:\BT-Proxy\proxy.pac)
# TcpListener вместо HttpListener: не зависит от http.sys.
# Причина замены (кейс DESKTOP-F7P29UB, 16.11.2026): HttpListener.Start() в SYSTEM-контексте
# задачи планировщика зависал навсегда после сбоя сети, при этом в пользовательском контексте
# работал. Прямой сокет одинаково работает в обоих контекстах.
$pacBytes = [IO.File]::ReadAllBytes('C:\BT-Proxy\proxy.pac')
$header = [Text.Encoding]::ASCII.GetBytes(("HTTP/1.1 200 OK`r`nContent-Type: application/x-ns-proxy-autoconfig`r`nContent-Length: " + $pacBytes.Length + "`r`nConnection: close`r`n`r`n"))
$listener = New-Object System.Net.Sockets.TcpListener([Net.IPAddress]::Loopback, 8081)
try { $listener.Start() } catch { Write-Output ("START_FAIL: " + $_.Exception.Message); exit 1 }
Write-Output "PAC_SERVER_LISTENING_127.0.0.1:8081"
while ($true) {
  $client = $null
  try {
    $client = $listener.AcceptTcpClient()
    $stream = $client.GetStream()
    $stream.ReadTimeout = 3000
    $stream.WriteTimeout = 3000
    $buf = New-Object byte[] 4096
    try { $null = $stream.Read($buf, 0, $buf.Length) } catch {}
    try {
      $stream.Write($header, 0, $header.Length)
      $stream.Write($pacBytes, 0, $pacBytes.Length)
    } catch {}
  } catch { Start-Sleep -Milliseconds 200 }
  finally {
    if ($null -ne $client) { try { $client.Close() } catch {} }
  }
}
