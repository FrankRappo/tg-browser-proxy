$ErrorActionPreference = 'Stop'
$base = 'C:\chrome proxy'
$launcher = Join-Path $base 'chrome-proxy-launch.ps1'
if (-not (Test-Path -LiteralPath $launcher)) { throw 'Copy chrome-proxy-launch.ps1 to C:\chrome proxy first.' }
$identity = [Security.Principal.WindowsIdentity]::GetCurrent().Name
& icacls.exe (Join-Path $base 'id_ed25519') /inheritance:r /grant:r "${identity}:(R)" | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Cannot restrict SSH key permissions.' }
$chrome = @(
    'C:\Program Files\Google\Chrome\Application\chrome.exe',
    'C:\Program Files (x86)\Google\Chrome\Application\chrome.exe',
    (Join-Path $env:LOCALAPPDATA 'Google\Chrome\Application\chrome.exe')
) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $chrome) { throw 'Chrome is not installed.' }
$shell = New-Object -ComObject WScript.Shell
$path = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Chrome Proxy.lnk'
$shortcut = $shell.CreateShortcut($path)
$shortcut.TargetPath = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
$shortcut.Arguments = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $launcher + '"'
$shortcut.WorkingDirectory = $base
$shortcut.IconLocation = $chrome + ',0'
$shortcut.Description = 'Chrome via SSH SOCKS5 proxy 149.28.45.80 (separate profile)'
$shortcut.WindowStyle = 7
$shortcut.Save()
Write-Output ('CREATED=' + $path)
