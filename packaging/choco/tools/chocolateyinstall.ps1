$ErrorActionPreference = 'Stop'
$url = 'https://github.com/peter14l/ludo-3d/releases/download/v0.1.0/ludo-windows-x86_64.zip'
$toolsDir = "$(Split-Path -parent $MyInvocation.MyCommand.Definition)"
Install-ChocolateyZipPackage -PackageName 'ludo-3d' -Url64bit $url -UnzipLocation $toolsDir
