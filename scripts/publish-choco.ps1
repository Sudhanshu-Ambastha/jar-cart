param(
    [Parameter(Mandatory=$true)]
    [string]$Version,
    [Parameter(Mandatory=$true)]
    [string]$ApiKey
)

$packageName = "jar-cart"
$pkgDir = "./jcr"
$cleanVersion = $Version.TrimStart('v')

Write-Host "Checking if version $cleanVersion already exists or is in review on Chocolatey..."
$checkUrl = "https://community.chocolatey.org/api/v2/Packages(`$id='$packageName',`$version='$cleanVersion')"
$skipPush = $false

try {
    $response = Invoke-WebRequest -Uri $checkUrl -Method Get -UseBasicParsing -ErrorAction Stop
    if ($response.StatusCode -eq 200) {
        Write-Host "::notice::Version $cleanVersion already exists on Chocolatey. Skipping push."
        $skipPush = $true
    }
} catch {
    Write-Host "Version $cleanVersion not found on live feed. Proceeding..."
}

if (-Not $skipPush) {
    Write-Host "Cleaning up old .nupkg files..."
    if (Test-Path $pkgDir) {
        Get-ChildItem -Path $pkgDir -Filter "*.nupkg" -ErrorAction SilentlyContinue | Remove-Item -Force
    }
    Get-ChildItem -Filter "*.nupkg" -ErrorAction SilentlyContinue | Remove-Item -Force

    Write-Host "Building new .nupkg package..."
    Push-Location $pkgDir
    try {
        choco pack

        $nupkgName = "$packageName.$cleanVersion.nupkg"
        if (-Not (Test-Path $nupkgName)) {
            throw "Expected package $nupkgName was not found after running choco pack."
        }

        Write-Host "Registering API key and pushing to Chocolatey..."
        choco apikey --key "$ApiKey" --source "https://push.chocolatey.org/"
        choco push "./$nupkgName" --source "https://push.chocolatey.org/"
    } catch {
        Write-Warning "Chocolatey push failed (possibly due to 403 or pending moderation queue). Metadata changes are already safely committed to GitHub."
        Write-Warning $_.Exception.Message
    } finally {
        Pop-Location
    }
}