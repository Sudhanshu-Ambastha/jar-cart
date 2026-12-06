$packageName = 'jar-cart'
$url = 'https://github.com/Sudhanshu-Ambastha/jar-cart/releases/download/v0.6.1/jar-cart-x86_64-windows.zip'
$checksum = 'e4ab2b7eadd3b9e53530a7d8608b062bd849c1f3719456243c31ad94ea019076'
$toolsDir = "$(Split-Path -parent $MyInvocation.MyCommand.Definition)"

Install-ChocolateyZipPackage -PackageName $packageName `
                            -Url $url `
                            -UnzipLocation $toolsDir `
                            -Checksum $checksum `
                            -ChecksumType 'sha256'

Install-BinFile -Name 'jar-cart' -Path (Join-Path $toolsDir 'jar-cart.exe')
Install-BinFile -Name 'jc' -Path (Join-Path $toolsDir 'jar-cart.exe')