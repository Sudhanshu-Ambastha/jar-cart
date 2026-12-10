param([string]$Version = "")
$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$arch = "x86_64"

if ([string]::IsNullOrEmpty($Version)) {
    Write-Host "🔍 Fetching latest version from GitHub..." -ForegroundColor Cyan
    try {
        $info = Invoke-RestMethod -Uri "https://api.github.com/repos/Sudhanshu-Ambastha/jar-cart/releases/latest" -Headers @{"Accept"="application/vnd.github+json"}
        $Version = $info.tag_name
    } catch {
        Write-Error "❌ Failed to fetch latest version."
        exit 1
    }
}

$baseUrl = "https://github.com/Sudhanshu-Ambastha/jar-cart/releases/download/$Version"
$zipName = "jar-cart-$arch-windows.zip"
$zipUrl = "$baseUrl/$zipName"
$hashUrl = "$zipUrl.sha256"

$tempDir = Join-Path ([System.IO.Path]::GetTempPath()) "jar-cart-install-$PID"
$unpackDir = Join-Path $tempDir "unpack"
New-Item -ItemType Directory -Path $unpackDir -Force | Out-Null

$zipPath = Join-Path $tempDir $zipName
$hashPath = Join-Path $tempDir "$zipName.sha256"

try {
    Write-Host "⚡ Downloading $Version ($arch)..." -ForegroundColor Cyan
    try {
        Invoke-WebRequest -Uri $zipUrl -OutFile $zipPath -MaximumRedirection 5
        Invoke-WebRequest -Uri $hashUrl -OutFile $hashPath -MaximumRedirection 5
    } catch {
        Write-Error "❌ Failed to download files. Check your internet connection or URL."
        exit 1
    }

    Write-Host "🛡️ Verifying integrity..." -ForegroundColor Cyan
    if (-not (Test-Path $hashPath)) {
        Write-Error "❌ Hash file not found. Download may have failed."
        exit 1
    }

    $expectedHash = (Get-Content $hashPath -Raw).Trim()
    $actualHash = (Get-FileHash -Path $zipPath -Algorithm SHA256).Hash

    if ($actualHash -ne $expectedHash) {
        Write-Error "❌ Hash mismatch! Expected $expectedHash, got $actualHash. Install aborted."
        exit 1
    }
    Write-Host "✅ Integrity verified." -ForegroundColor Green

    $installDir = Join-Path ([Environment]::GetFolderPath("UserProfile")) ".jar-cart\bin"
    if (-not (Test-Path $installDir)) { New-Item -ItemType Directory -Path $installDir -Force | Out-Null }

    Write-Host "📦 Unpacking to $installDir..." -ForegroundColor Cyan
    Expand-Archive -Path $zipPath -DestinationPath $unpackDir -Force

    $candidates = @(
        (Get-ChildItem -Path $unpackDir -Directory -ErrorAction SilentlyContinue | ForEach-Object { Join-Path $_.FullName "bin\jar-cart.exe" }),
        (Join-Path $unpackDir "bin\jar-cart.exe"),
        (Join-Path $unpackDir "jar-cart.exe")
    ) | ForEach-Object { $_ }

    $foundExe = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1

    if (-not $foundExe) {
        $foundItem = Get-ChildItem -Path $unpackDir -Recurse -Filter "jar-cart.exe" -File | Select-Object -First 1
        if ($foundItem) { $foundExe = $foundItem.FullName }
    }

    if (-not $foundExe -or -not (Test-Path $foundExe)) {
        Write-Error "❌ Could not find jar-cart.exe inside extracted archive."
        exit 1
    }

    $exePath = Join-Path $installDir "jar-cart.exe"
    $jcrPath = Join-Path $installDir "jcr.exe"
    $legacyJcPath = Join-Path $installDir "jc.exe"

    try {
        if (Test-Path $legacyJcPath) {
            $isOurJc = $false
            if (Test-Path $exePath) {
                $jcHash = (Get-FileHash -Path $legacyJcPath -Algorithm SHA256).Hash
                $exeHash = (Get-FileHash -Path $exePath -Algorithm SHA256).Hash
                if ($jcHash -eq $exeHash) { $isOurJc = $true }
            }
            if (-not $isOurJc) {
                $verOut = (& $legacyJcPath --version 2>$null) -join " "
                if ($verOut -match "jar-cart") { $isOurJc = $true }
            }
            if ($isOurJc) {
                Remove-Item -Path $legacyJcPath -Force -ErrorAction SilentlyContinue
            }
        }

        if (Test-Path $exePath) { Remove-Item $exePath -Force }
        if (Test-Path $jcrPath) { Remove-Item $jcrPath -Force }

        Copy-Item -Path $foundExe -Destination $exePath -Force
        Copy-Item -Path $foundExe -Destination $jcrPath -Force
    } catch {
        Write-Warning "⚠️ Binary is locked by the OS. Please close all running 'jar-cart' or 'jcr' processes and try again."
        exit 1
    }

    Write-Host "✨ Done! jar-cart $Version is successfully installed with 'jcr' alias support." -ForegroundColor Green
} finally {
    Remove-Item $tempDir -Recurse -Force -ErrorAction SilentlyContinue
}