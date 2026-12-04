param([switch]$Web, [switch]$SkipImport, [string]$GodotPath)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')
$engine = Resolve-Godot $GodotPath
$project = Join-Path $script:RepoRoot 'ramayana'
if (!$SkipImport) { Import-RamayanaProject $engine }
$out = Join-Path $script:RepoRoot 'exports/Mithila'
[IO.Directory]::CreateDirectory($out) | Out-Null
Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',$project,'--export-release','Mithila Windows',(Join-Path $out 'Mithila.exe')) (Join-Path $PSScriptRoot 'logs/mithila-windows.log')
if ($Web) {
    $webOut = Join-Path $script:RepoRoot 'exports/ramayana-web-mithila'
    [IO.Directory]::CreateDirectory($webOut) | Out-Null
    Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',$project,'--export-release','Mithila Web',(Join-Path $webOut 'index.html')) (Join-Path $PSScriptRoot 'logs/mithila-web.log')
}
