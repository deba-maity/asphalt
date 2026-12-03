param([switch]$Web, [switch]$Android, [switch]$SkipImport)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')
$engine = Resolve-Godot ''
$project = Join-Path $script:RepoRoot 'ramayana'
$out = Join-Path $script:RepoRoot 'exports/Ramayana'
[IO.Directory]::CreateDirectory($out) | Out-Null
if (!$SkipImport) {
    $importArguments = @('--headless','--audio-driver','Dummy','--path',$project,'--editor','--import','--quit')
    $importLog = Join-Path $script:RepoRoot 'tools/logs/ramayana-import.log'
    try {
        Invoke-Godot $engine $importArguments $importLog
    } catch {
        # Godot can request a shared GLB texture checksum during its first import pass.
        $log = Get-Content -LiteralPath $importLog -Raw
        $errors = @($log -split "\r?\n" | Where-Object { $_ -match 'SCRIPT ERROR:|ERROR:|FAIL:' })
        if (!$errors.Count -or $log -notmatch 'at: get_multiple_md5' -or
            @($errors | Where-Object { $_ -notmatch 'ERROR: Condition "f\.is_null\(\)" is true\. Continuing\.' }).Count) { throw }
        Invoke-Godot $engine $importArguments (Join-Path $script:RepoRoot 'tools/logs/ramayana-import-retry.log')
    }
}
Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',$project,'--export-release','Windows',(Join-Path $out 'Ramayana.exe')) (Join-Path $script:RepoRoot 'tools/logs/ramayana-windows.log')
if ($Web) {
    $webOut = Join-Path $script:RepoRoot 'exports/ramayana-web'
    [IO.Directory]::CreateDirectory($webOut) | Out-Null
    Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',$project,'--export-release','Web',(Join-Path $webOut 'index.html')) (Join-Path $script:RepoRoot 'tools/logs/ramayana-web.log')
}
if ($Android) {
    & python (Join-Path $PSScriptRoot 'package_ramayana_android.py') --engine $engine
    if ($LASTEXITCODE -ne 0) { throw 'Android packaging failed.' }
}
