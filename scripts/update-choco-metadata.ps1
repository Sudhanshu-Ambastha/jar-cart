param(
    [Parameter(Mandatory=$true)]
    [string]$Version,
    [Parameter(Mandatory=$true)]
    [string]$Sha256,
    [Parameter(Mandatory=$true)]
    [string]$TagRef
)

$cleanVersion = $Version.TrimStart('v')
$url = "https://github.com/Sudhanshu-Ambastha/jar-cart/releases/download/$TagRef/jar-cart-x86_64-windows.zip"
$nuspecPath = "./jcr/jcr.nuspec"
$installPath = "./jcr/tools/chocolateyinstall.ps1"

Write-Host "Updating local .nuspec and install script with version $cleanVersion..."
if (Test-Path $nuspecPath) {
    $content = Get-Content $nuspecPath -Raw
    $content = $content -replace '<version>.*?</version>', "<version>$cleanVersion</version>"
    Set-Content -Path $nuspecPath -Value $content -NoNewline
}

if (Test-Path $installPath) {
    $content = Get-Content $installPath -Raw
    $content = $content -replace "url\s*=\s*['`"][^'`"]*['`"]", "url = '$url'"
    $content = $content -replace "checksum\s*=\s*['`"][^'`"]*['`"]", "checksum = '$Sha256'"
    Set-Content -Path $installPath -Value $content -NoNewline
}