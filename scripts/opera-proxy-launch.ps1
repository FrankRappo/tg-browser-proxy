$ErrorActionPreference = 'Stop'
$base = 'C:\opera proxy'
$port = 1088
$ssh = Join-Path $env:WINDIR 'System32\OpenSSH\ssh.exe'
$opera = @(
    (Join-Path $env:LOCALAPPDATA 'Programs\Opera\opera.exe'),
    'C:\Program Files\Opera\opera.exe',
    'C:\Program Files (x86)\Opera\opera.exe'
) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1

function Test-Tunnel {
    $ErrorActionPreference = 'SilentlyContinue'
    $result = & curl.exe --silent --show-error --fail --max-time 8 --socks5-hostname "127.0.0.1:$port" https://api.ipify.org 2>$null
    return ($LASTEXITCODE -eq 0 -and ($result -join '').Trim() -eq '217.144.184.51')
}

try {
    if (-not $opera) { throw 'Opera is not installed.' }
    if (-not (Test-Tunnel)) {
        if (Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue) {
            throw "Port $port is busy or the SSH tunnel is unavailable. See $base\ssh.log."
        }
        $sshArgs = '-F NUL -N -T -D 127.0.0.1:{0} -p 22 -i id_ed25519 -o UserKnownHostsFile=known_hosts -o StrictHostKeyChecking=yes -o BatchMode=yes -o ExitOnForwardFailure=yes -o ConnectTimeout=12 -o ServerAliveInterval=15 -o ServerAliveCountMax=3 -E ssh.log opera_proxy_user@217.144.184.51' -f $port
        $tunnel = Start-Process -FilePath $ssh -ArgumentList $sshArgs -WorkingDirectory $base -WindowStyle Hidden -PassThru
        $ready = $false
        for ($i = 0; $i -lt 15; $i++) {
            Start-Sleep -Milliseconds 500
            if ($tunnel.HasExited) { throw "SSH exited. See $base\ssh.log." }
            if (Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue) {
                $ready = Test-Tunnel
                if ($ready) { break }
            }
        }
        if (-not $ready) { throw "Cannot verify proxy connection. See $base\ssh.log." }
    }
    $browserArgs = '--user-data-dir="{0}\Profile" --proxy-server="socks5://127.0.0.1:{1}" --host-resolver-rules="MAP * ~NOTFOUND, EXCLUDE 127.0.0.1" --disable-quic --force-webrtc-ip-handling-policy=disable_non_proxied_udp --no-first-run --no-default-browser-check https://api.ipify.org' -f $base, $port
    Start-Process -FilePath $opera -ArgumentList $browserArgs | Out-Null
} catch {
    Add-Type -AssemblyName System.Windows.Forms
    [System.Windows.Forms.MessageBox]::Show($_.Exception.Message, 'Opera Proxy') | Out-Null
    exit 1
}
