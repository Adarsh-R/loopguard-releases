# LoopGuard 1-line Windows PowerShell native binary installer (windows-amd64)
$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

function Fail-Install([string]$Message, [int]$Code = 1) {
    [Console]::Error.WriteLine("loopguard install.ps1: error: $Message")
    exit $Code
}

$RawVersion = if ($env:LOOPGUARD_VERSION) { $env:LOOPGUARD_VERSION } else { "v1.0.1" }
if ($RawVersion -notmatch '\Av?\d+\.\d+\.\d+(-[0-9A-Za-z]+(\.[0-9A-Za-z]+)*)?\z') {
    Fail-Install "Invalid LOOPGUARD_VERSION syntax: $RawVersion"
}
$CleanVersion = $RawVersion.TrimStart('v', 'V')
$TagVersion = "v$CleanVersion"

$PathScope = if ($env:LOOPGUARD_PATH_SCOPE) { $env:LOOPGUARD_PATH_SCOPE } else { "User" }
if ($PathScope -notin @("User", "Process")) {
    Fail-Install "Invalid LOOPGUARD_PATH_SCOPE (expected User or Process): $PathScope"
}

$RawArch = if ($env:LOOPGUARD_ARCH_OVERRIDE) {
    $env:LOOPGUARD_ARCH_OVERRIDE
} else {
    [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
}
if ($RawArch -notin @("X64", "x64", "AMD64", "amd64", "x86_64")) {
    Fail-Install "Unsupported CPU architecture for Windows prebuilt binary: $RawArch"
}

$Target = "windows-amd64"
$ArchiveName = "loopguard-$CleanVersion-$Target.zip"

$DefaultReleases = "https://github.com/Adarsh-R/loopguard-releases/releases/download"
$RawBaseUrl = if ($env:LOOPGUARD_RELEASE_BASE_URL) { $env:LOOPGUARD_RELEASE_BASE_URL } else { $DefaultReleases }
$BaseUrl = $RawBaseUrl.Trim().TrimEnd('/')
$AllowFile = ($env:LOOPGUARD_ALLOW_FILE_URL -eq "1")

if ($BaseUrl -match '\s') {
    Fail-Install "Release base URL must not contain whitespace."
}

try {
    $ParsedBase = [System.Uri]::new($BaseUrl)
} catch {
    Fail-Install "Malformed release base URL: $BaseUrl"
}

if (-not [string]::IsNullOrEmpty($ParsedBase.UserInfo) -or -not [string]::IsNullOrEmpty($ParsedBase.Query) -or -not [string]::IsNullOrEmpty($ParsedBase.Fragment)) {
    Fail-Install "Release base URL must not contain credentials, query strings, or fragments."
}

if ($ParsedBase.Scheme -eq "https") {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
} elseif ($ParsedBase.Scheme -eq "file" -and $AllowFile) {
    # Allowed explicitly for offline installer verification tests
} else {
    Fail-Install "Release base URL must use https://"
}

$AssetBaseUrl = if ($BaseUrl.EndsWith("/releases/download")) {
    "$BaseUrl/$TagVersion"
} else {
    $BaseUrl
}

$DefaultLocalApp = if ($env:LOCALAPPDATA) { $env:LOCALAPPDATA } else { Join-Path $HOME "AppData/Local" }
$InstallDir = if ($env:LOOPGUARD_INSTALL_DIR) { $env:LOOPGUARD_INSTALL_DIR } else { Join-Path $DefaultLocalApp "LoopGuard" }

if (Test-Path -LiteralPath $InstallDir) {
    $DirItem = Get-Item -LiteralPath $InstallDir -Force
    if ($DirItem.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
        Fail-Install "Refusing symlinked or junction install directory: $InstallDir"
    }
}

$DestExe = Join-Path $InstallDir "loopguard.exe"
if (Test-Path -LiteralPath $DestExe) {
    $ExeItem = Get-Item -LiteralPath $DestExe -Force
    if ($ExeItem.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
        Fail-Install "Refusing symlinked target executable: $DestExe"
    }
    if ($env:LOOPGUARD_SKIP_SELF_EXEC -ne "1") {
        & $DestExe check-upgrade --target-version $TagVersion *> $null
        if ($LASTEXITCODE -eq 3) {
            Fail-Install "solo_v1 1-year updates window expired; existing v1.x binary preserved." 3
        }
    }
}

function Fetch-ReleaseAsset([string]$AssetUrl, [string]$OutFile) {
    $AssetUri = [System.Uri]::new($AssetUrl)
    if ($AssetUri.Scheme -eq "file") {
        if (-not (Test-Path -LiteralPath $AssetUri.LocalPath)) {
            Fail-Install "Release file not found: $($AssetUri.LocalPath)"
        }
        Copy-Item -LiteralPath $AssetUri.LocalPath -Destination $OutFile -Force
    } else {
        Invoke-WebRequest -Uri $AssetUrl -OutFile $OutFile -UseBasicParsing
    }
}

$TempRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("loopguard-install-" + [System.Guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $TempRoot -Force | Out-Null

try {
    $SumsPath = Join-Path $TempRoot "SHA256SUMS.txt"
    $ArchivePath = Join-Path $TempRoot $ArchiveName

    Fetch-ReleaseAsset "$AssetBaseUrl/SHA256SUMS.txt" $SumsPath
    Fetch-ReleaseAsset "$AssetBaseUrl/$ArchiveName" $ArchivePath

    $MatchedHashes = @()
    foreach ($Line in (Get-Content -LiteralPath $SumsPath -Encoding UTF8)) {
        $Trimmed = $Line.Trim()
        if ([string]::IsNullOrEmpty($Trimmed)) { continue }
        if ($Trimmed -notmatch '\A([0-9a-fA-F]{64})\s+\*?(\S+)\z') {
            Fail-Install "Malformed line in SHA256SUMS.txt"
        }
        $EntryHash = $Matches[1].ToLowerInvariant()
        $EntryName = $Matches[2]
        if ($EntryName.Contains("..") -or $EntryName.Contains("/") -or $EntryName.Contains("\")) {
            Fail-Install "Unsafe filename in SHA256SUMS.txt: $EntryName"
        }
        if ($EntryName -eq $ArchiveName) {
            $MatchedHashes += $EntryHash
        }
    }

    if ($MatchedHashes.Count -ne 1) {
        Fail-Install "Expected exactly 1 SHA256SUMS.txt entry for $ArchiveName, found $($MatchedHashes.Count)"
    }

    $ExpectedHash = $MatchedHashes[0]
    $ActualHash = (Get-FileHash -LiteralPath $ArchivePath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($ActualHash -ne $ExpectedHash) {
        Fail-Install "SHA-256 checksum mismatch for $ArchiveName (expected $ExpectedHash, got $ActualHash)"
    }

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $Zip = [System.IO.Compression.ZipFile]::OpenRead($ArchivePath)
    try {
        $MatchedEntry = $null
        foreach ($Entry in $Zip.Entries) {
            $FullName = $Entry.FullName
            if ($FullName.StartsWith("/") -or $FullName.StartsWith("\") -or $FullName.Contains("..") -or $FullName.Contains(":")) {
                Fail-Install "Unsafe archive member path in release zip: $FullName"
            }
            $Leaf = [System.IO.Path]::GetFileName($FullName)
            if ($Leaf -eq "loopguard.exe") {
                $MatchedEntry = $Entry
            }
        }
        if ($null -eq $MatchedEntry) {
            Fail-Install "loopguard.exe missing from archive $ArchiveName"
        }

        New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
        $TmpExe = Join-Path $InstallDir (".loopguard.exe." + [System.Guid]::NewGuid().ToString("N") + ".tmp")
        $EntryStream = $MatchedEntry.Open()
        try {
            $FileStream = [System.IO.File]::Open(
                $TmpExe,
                [System.IO.FileMode]::Create,
                [System.IO.FileAccess]::Write,
                [System.IO.FileShare]::None
            )
            try {
                $EntryStream.CopyTo($FileStream)
            } finally {
                $FileStream.Dispose()
            }
        } finally {
            $EntryStream.Dispose()
        }
    } finally {
        $Zip.Dispose()
    }

    Move-Item -LiteralPath $TmpExe -Destination $DestExe -Force
    Write-Output "Installed LoopGuard $TagVersion ($Target) to $DestExe"

    $PathSep = [System.IO.Path]::PathSeparator
    $NormalizedInstall = $InstallDir.TrimEnd('\', '/')
    $UnsafePathChars = ($NormalizedInstall -match '[;"\r\n]')

    function Test-PathListContains([string]$PathList, [string]$Dir) {
        if ([string]::IsNullOrEmpty($PathList)) { return $false }
        foreach ($Entry in $PathList.Split($PathSep)) {
            if ([Environment]::ExpandEnvironmentVariables($Entry).TrimEnd('\', '/') -ieq $Dir) {
                return $true
            }
        }
        return $false
    }

    if (-not $UnsafePathChars -and -not (Test-PathListContains $env:PATH $NormalizedInstall)) {
        $env:PATH = "$NormalizedInstall$PathSep$env:PATH"
    }

    if ($env:LOOPGUARD_NO_MODIFY_PATH -eq "1" -or $UnsafePathChars) {
        Write-Output "Skipped persistent PATH registration. Add $NormalizedInstall to your user PATH manually."
    } elseif ($PathScope -eq "Process") {
        Write-Output "Added $NormalizedInstall to PATH for this session only (LOOPGUARD_PATH_SCOPE=Process)."
    } elseif ([System.Environment]::OSVersion.Platform -ne [System.PlatformID]::Win32NT) {
        Write-Output "Add $NormalizedInstall to your PATH in your shell profile to use 'loopguard' in new terminals."
    } else {
        $RegSubKey = if ($env:LOOPGUARD_REGISTRY_KEY_OVERRIDE) { $env:LOOPGUARD_REGISTRY_KEY_OVERRIDE } else { "Environment" }
        $EnvKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($RegSubKey, $true)
        if ($null -eq $EnvKey) {
            $EnvKey = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($RegSubKey)
        }
        try {
            $RawUserPath = [string]$EnvKey.GetValue("Path", "", [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
            if (Test-PathListContains $RawUserPath $NormalizedInstall) {
                Write-Output "$NormalizedInstall is already on your user PATH."
            } else {
                $NewUserPath = if ([string]::IsNullOrEmpty($RawUserPath)) {
                    $NormalizedInstall
                } else {
                    "$NormalizedInstall;" + $RawUserPath.TrimStart(';')
                }
                $EnvKey.SetValue("Path", $NewUserPath, [Microsoft.Win32.RegistryValueKind]::ExpandString)
                if (-not $env:LOOPGUARD_REGISTRY_KEY_OVERRIDE) {
                    [Environment]::SetEnvironmentVariable("LOOPGUARD_PATH_REFRESH", "1", "User")
                    [Environment]::SetEnvironmentVariable("LOOPGUARD_PATH_REFRESH", $null, "User")
                }
                Write-Output "Added $NormalizedInstall to your user PATH (open a new terminal to use 'loopguard')."
            }
        } finally {
            $EnvKey.Close()
        }
    }
} finally {
    if (Test-Path -LiteralPath $TempRoot) {
        Remove-Item -LiteralPath $TempRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}
