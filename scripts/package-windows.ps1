param(
    [Parameter(Mandatory = $true)]
    [string]$BinaryName,

    [Parameter(Mandatory = $true)]
    [string]$AssetName,

    [string]$CertBase64,
    [string]$CertPassword
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $BinaryName)) {
    throw "Binary '$BinaryName' not found."
}

if ($CertBase64 -and $CertPassword) {
    $pfxPath = Join-Path (Get-Location) "developer.pfx"
    try {
        [System.IO.File]::WriteAllBytes($pfxPath, [System.Convert]::FromBase64String($CertBase64))
        $securePassword = ConvertTo-SecureString $CertPassword -AsPlainText -Force
        $certObject = New-Object System.Security.Cryptography.X509Certificates.X509Certificate2($pfxPath, $securePassword)
        Set-AuthenticodeSignature -FilePath $BinaryName -Certificate $certObject -HashAlgorithm "SHA256" | Out-Null
    } finally {
        if (Test-Path -LiteralPath $pfxPath) {
            Remove-Item -LiteralPath $pfxPath -Force
        }
    }
}

Compress-Archive -Path $BinaryName -DestinationPath $AssetName -Force