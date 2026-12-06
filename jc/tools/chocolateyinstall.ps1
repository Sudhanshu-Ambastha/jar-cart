$packageName = 'jar-cart'
$url = 'https://github.com/Sudhanshu-Ambastha/jar-cart/releases/download/v0.6.1/jar-cart-x86_64-windows.zip'
$checksum = 'c125c300dc724ae22e614dd9fa68c5ca7af7b18215269463073c50ff092acb4c'
$toolsDir = "$(Split-Path -parent $MyInvocation.MyCommand.Definition)"

Install-ChocolateyZipPackage -PackageName $packageName `
                            -Url $url `
                            -UnzipLocation $toolsDir `
                            -Checksum $checksum `
                            -ChecksumType 'sha256'

Install-BinFile -Name 'jar-cart' -Path (Join-Path $toolsDir 'jar-cart.exe')
Install-BinFile -Name 'jc' -Path (Join-Path $toolsDir 'jar-cart.exe')