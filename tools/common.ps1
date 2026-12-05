$ErrorActionPreference = 'Stop'
$script:RepoRoot = Split-Path -Parent $PSScriptRoot
$script:EnginePin = Get-Content -LiteralPath (Join-Path $script:RepoRoot 'engine-version.json') -Raw | ConvertFrom-Json

function Assert-BuildPython {
    if (-not (Get-Command python -ErrorAction SilentlyContinue)) {
        throw 'Python 3.11 or newer is required for build tools. Install it, reopen PowerShell, and check python --version.'
    }
    try {
        $pythonVersion = & python -c 'import sys; print(sys.version.split()[0]); sys.exit(0 if sys.version_info >= (3, 11) else 1)' 2>&1
        $pythonExit = $LASTEXITCODE
    } catch {
        throw 'Could not run Python. Activate Python 3.11 or newer in this PowerShell session and check python --version.'
    }
    if ($pythonExit -ne 0) {
        throw "Python 3.11 or newer is required for build tools (active result: $pythonVersion). Activate a supported Python and check python --version before retrying."
    }
}

function Resolve-Godot([string]$GodotPath) {
    if ($GodotPath -and -not (Test-Path -LiteralPath $GodotPath -PathType Leaf)) { throw "Explicit Godot executable does not exist: '$GodotPath'. Pass its actual full path." }
    $candidates = @($GodotPath, $env:GODOT_EXE, (Join-Path $PSScriptRoot "engine\Godot_v$($script:EnginePin.version)-stable_win64_console.exe"))
    foreach ($name in @('godot','godot4')) {
        $found = Get-Command $name -ErrorAction SilentlyContinue
        if ($found) { $candidates += $found.Source }
    }
    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate -PathType Leaf)) {
            $resolved = (Resolve-Path -LiteralPath $candidate).Path
            $actual = & $resolved --version
            if ($LASTEXITCODE -ne 0 -or $actual -notmatch "^$([regex]::Escape($script:EnginePin.version))\.stable\.") {
                throw "Wrong Godot version at '$resolved': $actual. Install standard $($script:EnginePin.version) stable or pass -GodotPath."
            }
            if ($actual -match 'mono') { throw 'Use the standard GDScript build, not .NET.' }
            return $resolved
        }
    }
    throw 'Godot was not found. Run tools\setup.ps1, set GODOT_EXE, or pass -GodotPath with the exact executable path.'
}

function Invoke-Godot([string]$Exe, [string[]]$Arguments, [string]$LogPath) {
    if (-not $LogPath) { $LogPath = Join-Path $script:RepoRoot 'tools\logs\last-engine.log' }
    New-Item -ItemType Directory -Path (Split-Path -Parent $LogPath) -Force | Out-Null
    if ($Arguments -contains '--import') { Write-Output 'Importing project assets; the first texture import can take several minutes.' }
    if ($Arguments -contains '--export-release') { Write-Output 'Exporting the native game and embedded assets.' }
    $previous = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try { $output = & $Exe @Arguments 2>&1; $code = $LASTEXITCODE } finally { $ErrorActionPreference = $previous }
    $output | ForEach-Object { $_.ToString() } | Set-Content -Encoding UTF8 -LiteralPath $LogPath
    if ($code -ne 0 -or (($output | Out-String) -match '(?m)(SCRIPT ERROR:|ERROR:|FAIL:)')) {
        Get-Content -LiteralPath $LogPath -Tail 24 | Write-Output
        throw "Godot check failed (exit $code). Read '$LogPath'."
    }
    Write-Output "Passed: $LogPath"
}

function Get-MatchingTemplates([string]$TemplateDirectory) {
    if (-not $TemplateDirectory) { $TemplateDirectory = Join-Path $PSScriptRoot "export_templates\$($script:EnginePin.export_templates)" }
    foreach ($entry in $script:EnginePin.template_sha256.PSObject.Properties) {
        if ($entry.Name -notlike 'windows_*') { continue }
        $path = Join-Path $TemplateDirectory $entry.Name
        if (-not (Test-Path -LiteralPath $path)) { throw "Missing '$path'. Run tools\setup.ps1 -Templates or pass -TemplateDirectory pointing to matching standard templates." }
        if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant() -ne $entry.Value) { throw "Template integrity/version mismatch: $path. Re-fetch the pinned official templates." }
    }
    return (Resolve-Path -LiteralPath $TemplateDirectory).Path
}

function Import-RamayanaProject([string]$engine, [string]$project = (Join-Path $script:RepoRoot 'ramayana'), [string]$logStem = 'ramayana') {
    $importArguments = @('--headless','--audio-driver','Dummy','--path',$project,'--editor','--import','--quit')
    $importLog = Join-Path $script:RepoRoot "tools/logs/$logStem-import.log"
    try {
        Invoke-Godot $engine $importArguments $importLog
    } catch {
        # Godot can request a shared GLB texture checksum during its first import pass.
        $log = Get-Content -LiteralPath $importLog -Raw
        $errors = @($log -split "\r?\n" | Where-Object { $_ -match 'SCRIPT ERROR:|ERROR:|FAIL:' })
        if (!$errors.Count -or $log -notmatch 'at: get_multiple_md5' -or
            @($errors | Where-Object { $_ -notmatch 'ERROR: Condition "f\.is_null\(\)" is true\. Continuing\.' }).Count) { throw }
        Invoke-Godot $engine $importArguments (Join-Path $script:RepoRoot "tools/logs/$logStem-import-retry.log")
    }
}
