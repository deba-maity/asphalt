param([switch]$Web, [switch]$Android, [switch]$SkipImport)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')
$engine = Resolve-Godot ''
$project = Join-Path $script:RepoRoot 'ramayana'
$out = Join-Path $script:RepoRoot 'exports/Ramayana'
[IO.Directory]::CreateDirectory($out) | Out-Null
if (!$SkipImport) {
    Import-RamayanaProject $engine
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
