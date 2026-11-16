$ErrorActionPreference = 'Stop'

function Line($name, $value) {
  if ($value -is [bool]) { $value = $(if ($value) { 'true' } else { 'false' }) }
  Write-Output ($name + '=' + $value)
}

$url = 'https://dl.google.com/dl/chrome/install/googlechromestandaloneenterprise64.msi'
$msi = Join-Path $env:TEMP 'googlechromestandaloneenterprise64.msi'

try {
  $ProgressPreference = 'SilentlyContinue'
  Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $msi -TimeoutSec 600

  $item = Get-Item -LiteralPath $msi
  if ($item.Length -lt 100MB) {
    throw 'Chrome installer is unexpectedly small'
  }

  $signature = Get-AuthenticodeSignature -LiteralPath $msi
  Line 'installerBytes' $item.Length
  Line 'installerSha256' (Get-FileHash -LiteralPath $msi -Algorithm SHA256).Hash
  Line 'installerSignature' $signature.Status
  Line 'installerSigner' $signature.SignerCertificate.Subject
  if ($signature.Status -ne 'Valid') {
    throw ('Chrome installer signature is ' + $signature.Status)
  }
  if ($signature.SignerCertificate.Subject -notmatch 'Google LLC') {
    throw 'Chrome installer is not signed by Google LLC'
  }

  $install = Start-Process -FilePath 'msiexec.exe' -ArgumentList @(
    '/i',
    ('"' + $msi + '"'),
    '/qn',
    '/norestart'
  ) -Wait -PassThru
  Line 'installerExitCode' $install.ExitCode
  if ($install.ExitCode -notin @(0, 3010)) {
    throw ('Chrome installer exited with code ' + $install.ExitCode)
  }

  $chrome = 'C:\Program Files\Google\Chrome\Application\chrome.exe'
  Line 'chromeExe' (Test-Path -LiteralPath $chrome)
  if (-not (Test-Path -LiteralPath $chrome)) {
    throw 'Chrome executable not found after installation'
  }
  Line 'chromeVersion' ((Get-Item -LiteralPath $chrome).VersionInfo.ProductVersion)
  Line 'installed=1'
} finally {
  Remove-Item -LiteralPath $msi -Force -ErrorAction SilentlyContinue
}
