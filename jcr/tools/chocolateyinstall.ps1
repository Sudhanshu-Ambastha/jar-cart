$packageName = 'jar-cart'
$url = 'https://github.com/Sudhanshu-Ambastha/jar-cart/releases/download/v0.6.3/jar-cart-x86_64-windows.zip'
$checksum = '190fbd14cef06295bbf81b2ee98a0700dabe0afed48011983780b01935bef1bc'
$toolsDir = "$(Split-Path -parent $MyInvocation.MyCommand.Definition)"

Install-ChocolateyZipPackage -PackageName $packageName `
                            -Url $url `
                            -UnzipLocation $toolsDir `
                            -Checksum $checksum `
                            -ChecksumType 'sha256'

Install-BinFile -Name 'jar-cart' -Path (Join-Path $toolsDir 'jar-cart.exe')
Install-BinFile -Name 'jcr' -Path (Join-Path $toolsDir 'jar-cart.exe')