param([switch]$Web, [switch]$SkipImport, [string]$GodotPath)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')
$engine = Resolve-Godot $GodotPath
. (Join-Path $PSScriptRoot 'mithila_project.ps1')
$project = Initialize-MithilaProject $engine -SkipImport:$SkipImport
$presets = Get-Content -LiteralPath (Join-Path $script:RepoRoot 'ramayana/export_presets.cfg') -Raw
$templates = (Join-Path $PSScriptRoot 'export_templates').Replace('\','/')
$presets = $presets.Replace('res://../tools/export_templates', $templates)
[IO.File]::WriteAllText((Join-Path $project 'export_presets.cfg'), $presets)
$out = Join-Path $script:RepoRoot 'exports/Mithila'
[IO.Directory]::CreateDirectory($out) | Out-Null
Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',$project,'--export-release','Mithila Windows',(Join-Path $out 'Mithila.exe')) (Join-Path $PSScriptRoot 'logs/mithila-windows.log')
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'mithila/How to play.txt') -Destination (Join-Path $out 'How to play.txt')
if ($Web) {
    $webOut = Join-Path $script:RepoRoot 'exports/ramayana-web-mithila'
    [IO.Directory]::CreateDirectory($webOut) | Out-Null
    Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',$project,'--export-release','Mithila Web',(Join-Path $webOut 'index.html')) (Join-Path $PSScriptRoot 'logs/mithila-web.log')
}
