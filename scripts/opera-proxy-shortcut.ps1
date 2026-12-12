$ErrorActionPreference = 'Stop'
$base = 'C:\opera proxy'
$launcher = Join-Path $base 'opera-proxy-launch.ps1'
if (-not (Test-Path -LiteralPath $launcher)) { throw 'Copy opera-proxy-launch.ps1 to C:\opera proxy first.' }
$identity = [Security.Principal.WindowsIdentity]::GetCurrent().Name
& icacls.exe (Join-Path $base 'id_ed25519') /inheritance:r /grant:r "${identity}:(R)" | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'Cannot restrict SSH key permissions.' }
$opera = Join-Path $env:LOCALAPPDATA 'Programs\Opera\opera.exe'
$shell = New-Object -ComObject WScript.Shell
$path = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Opera Proxy.lnk'
$shortcut = $shell.CreateShortcut($path)
$shortcut.TargetPath = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
$shortcut.Arguments = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $launcher + '"'
$shortcut.WorkingDirectory = $base
$shortcut.IconLocation = $opera + ',0'
$shortcut.Description = 'Opera via SSH SOCKS5 proxy 217.144.184.51 (separate profile)'
$shortcut.WindowStyle = 7
$shortcut.Save()
Write-Output ('CREATED=' + $path)
