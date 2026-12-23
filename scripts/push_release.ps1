param(
    [Parameter(Mandatory = $true)]
    [string]$Version,

    [string]$Title = "",
    [string]$Notes = "",
    [string]$NotesFile = "",

    [switch]$Draft,
    [switch]$SkipAndroid,
    [switch]$SkipWindows
)

$ErrorActionPreference = "Stop"
$Version = $Version.TrimStart('v', 'V')
if (-not $Title) { $Title = "NeuroTrack v$Version" }

$RepoRoot = (Resolve-Path "$PSScriptRoot\..").Path
$AssetsDir = Join-Path $RepoRoot "build\release-assets\v$Version"
$UploadAssets = @()

# ---------------------------------------------------------------------------
# 1. Pre-flight Checks (gh CLI, pubspec version, keystore, Inno Setup)
# ---------------------------------------------------------------------------
$GhCmd = Get-Command gh -ErrorAction SilentlyContinue
$GhExe = if ($GhCmd) {
    $GhCmd.Source
} elseif (Test-Path "$env:ProgramFiles\GitHub CLI\gh.exe") {
    "$env:ProgramFiles\GitHub CLI\gh.exe"
} else {
    throw "GitHub CLI (gh) not found. Install via: winget install --id GitHub.cli -e"
}

& $GhExe auth status | Out-Null
if ($LASTEXITCODE -ne 0) {
    throw "GitHub CLI is not authenticated. Run 'gh auth login' first."
}

Push-Location $RepoRoot
try {
    $pubspecMatch = Select-String -Path ".\pubspec.yaml" -Pattern "^version:\s*([^\s+#]+)" | Select-Object -First 1
    if (-not $pubspecMatch) {
        throw "Could not find 'version:' in pubspec.yaml."
    }
    $pubspecVer = $pubspecMatch.Matches[0].Groups[1].Value.Trim()
    if ($pubspecVer -ne $Version) {
        throw "Version mismatch: pubspec.yaml has '$pubspecVer', but -Version is '$Version'. Update pubspec.yaml first so the in-app updater doesn't loop."
    }

    if (-not $SkipAndroid -and -not (Test-Path ".\android\key.properties")) {
        throw "Missing android\key.properties. Configure permanent signing before building release APKs."
    }

    $Iscc = $null
    if (-not $SkipWindows) {
        if (-not (Test-Path ".\installer\neurotrack.iss")) {
            throw "Missing installer\neurotrack.iss. Create the Inno Setup script first."
        }
        $Iscc = @(
            "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
            "$env:ProgramFiles\Inno Setup 6\ISCC.exe",
            "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe"
        ) | Where-Object { Test-Path $_ } | Select-Object -First 1

        if (-not $Iscc) {
            throw "Inno Setup 6 (ISCC.exe) not found. Install via: winget install --id JRSoftware.InnoSetup -e"
        }
    }

    if ($SkipAndroid -and $SkipWindows) {
        throw "Both -SkipAndroid and -SkipWindows were specified; nothing to build."
    }

    # Prepare clean staging folder for real release filenames
    if (Test-Path $AssetsDir) { Remove-Item -Recurse -Force $AssetsDir }
    New-Item -ItemType Directory -Force -Path $AssetsDir | Out-Null

    # -----------------------------------------------------------------------
    # 2. Android Split-ABI Release Build (no flutter clean)
    # -----------------------------------------------------------------------
    if (-not $SkipAndroid) {
        Write-Host "`n[1/3] Building NeuroTrack v$Version Android split APKs..." -ForegroundColor Cyan
        flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/debug-info
        if ($LASTEXITCODE -ne 0) { throw "Flutter Android release build failed." }

        $arm64Src = ".\build\app\outputs\flutter-apk\app-arm64-v8a-release.apk"
        $arm32Src = ".\build\app\outputs\flutter-apk\app-armeabi-v7a-release.apk"

        $arm64SizeMB = [math]::Round((Get-Item $arm64Src).Length / 1MB, 2)
        if ($arm64SizeMB -gt 32) {
            throw "arm64 APK is $arm64SizeMB MB, which exceeds your 32 MB size budget!"
        }
        Write-Host "Verified arm64-v8a APK size: $arm64SizeMB MB" -ForegroundColor Green

        $arm64Out = Join-Path $AssetsDir "NeuroTrack-v$Version-arm64-v8a.apk"
        $arm32Out = Join-Path $AssetsDir "NeuroTrack-v$Version-armeabi-v7a.apk"
        Copy-Item $arm64Src $arm64Out -Force
        Copy-Item $arm32Src $arm32Out -Force

        $UploadAssets += $arm64Out
        $UploadAssets += $arm32Out
    }

    # -----------------------------------------------------------------------
    # 3. Windows Release + Inno Setup Installer Build
    # -----------------------------------------------------------------------
    if (-not $SkipWindows) {
        Write-Host "`n[2/3] Building NeuroTrack v$Version Windows release & Inno Setup installer..." -ForegroundColor Cyan
        flutter build windows --release
        if ($LASTEXITCODE -ne 0) { throw "Flutter Windows release build failed." }

        $exeFile = Get-ChildItem ".\build\windows\x64\runner\Release\*.exe" | Select-Object -First 1
        if (-not $exeFile) {
            throw "No compiled .exe found in build\windows\x64\runner\Release\."
        }

        Write-Host "Compiling Inno Setup installer using $($exeFile.Name)..." -ForegroundColor Cyan
        & $Iscc "/DMyAppVersion=$Version" "/DMyAppExeName=$($exeFile.Name)" ".\installer\neurotrack.iss"
        if ($LASTEXITCODE -ne 0) { throw "Inno Setup compilation failed." }

        $winSetupSrc = ".\build\installer\NeuroTrack-Setup-v$Version.exe"
        if (-not (Test-Path $winSetupSrc)) {
            throw "Expected installer not found at $winSetupSrc."
        }

        $winSetupOut = Join-Path $AssetsDir "NeuroTrack-Setup-v$Version.exe"
        Copy-Item $winSetupSrc $winSetupOut -Force
        $winSizeMB = [math]::Round((Get-Item $winSetupOut).Length / 1MB, 2)
        Write-Host "Verified Windows installer size: $winSizeMB MB" -ForegroundColor Green

        $UploadAssets += $winSetupOut
    }

    # -----------------------------------------------------------------------
    # 4. Publish Unified GitHub Release
    # -----------------------------------------------------------------------
    Write-Host "`n[3/3] Uploading $($UploadAssets.Count) assets to GitHub Release v$Version..." -ForegroundColor Cyan

    $ghArgs = @("release", "create", "v$Version") + $UploadAssets + @("--title", $Title)

    if ($NotesFile) {
        if (-not (Test-Path $NotesFile)) { throw "Notes file not found: $NotesFile" }
        $ghArgs += @("--notes-file", $NotesFile)
    } elseif ($Notes) {
        $ghArgs += @("--notes", $Notes)
    } elseif (Test-Path ".\RELEASE_NOTES.md") {
        Write-Host "Using .\RELEASE_NOTES.md for release notes." -ForegroundColor DarkCyan
        $ghArgs += @("--notes-file", ".\RELEASE_NOTES.md")
    } else {
        $ghArgs += @("--notes", "NeuroTrack v$Version cross-platform release (Android + Windows).")
    }

    if ($Draft) {
        $ghArgs += "--draft"
    }

    & $GhExe @ghArgs
    if ($LASTEXITCODE -ne 0) { throw "GitHub release upload failed." }

    Write-Host "`nRelease v$Version uploaded successfully!" -ForegroundColor Green
    $UploadAssets | ForEach-Object {
        $item = Get-Item $_
        $mb = [math]::Round($item.Length / 1MB, 2)
        Write-Host "  - $($item.Name) ($mb MB)" -ForegroundColor Gray
    }

    if ($Draft) {
        Write-Host "`nStaged as DRAFT. Publish live when ready with:" -ForegroundColor Yellow
        Write-Host "  gh release edit v$Version --draft=false" -ForegroundColor White
    } else {
        Write-Host "`nLive on GitHub! Both Android & Windows updaters and your NeuroSuite site will pick up v$Version within 5 minutes." -ForegroundColor Green
    }
}
finally {
    Pop-Location
}