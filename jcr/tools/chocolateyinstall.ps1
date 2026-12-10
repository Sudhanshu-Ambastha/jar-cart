$packageName = 'jar-cart'
$url = 'https://github.com/Sudhanshu-Ambastha/jar-cart/releases/download/v0.6.2/jar-cart-x86_64-windows.zip'
$checksum = 'd9cdbda59e461b5700c1c7c21a18aba418289d2e0d47268c89053d4b621aba58'
$toolsDir = "$(Split-Path -parent $MyInvocation.MyCommand.Definition)"

Install-ChocolateyZipPackage -PackageName $packageName `
                            -Url $url `
                            -UnzipLocation $toolsDir `
                            -Checksum $checksum `
                            -ChecksumType 'sha256'

Install-BinFile -Name 'jar-cart' -Path (Join-Path $toolsDir 'jar-cart.exe')
Install-BinFile -Name 'jcr' -Path (Join-Path $toolsDir 'jar-cart.exe')