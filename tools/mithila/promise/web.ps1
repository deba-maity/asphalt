# Dedicated browser staging and export. Keep the Windows cache and the
# standard Web output available for visual A/B comparisons.
param([string]$GodotPath)
$ErrorActionPreference='Stop'
$tools = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
. (Join-Path $tools 'common.ps1')
. (Join-Path $tools 'mithila_project.ps1')
$engine = Resolve-Godot $GodotPath
$project = Initialize-MithilaProject $engine -Cache (Join-Path $tools 'cache/mithila-stream') -StreamTextures
$presets = Get-Content -LiteralPath (Join-Path $script:RepoRoot 'ramayana/export_presets.cfg') -Raw
$templates = (Join-Path $tools 'export_templates').Replace('\','/')
$presets = $presets.Replace('res://../tools/export_templates', $templates)
[IO.File]::WriteAllText((Join-Path $project 'export_presets.cfg'), $presets)
$out = Join-Path $script:RepoRoot 'exports/ramayana-stream'
[IO.Directory]::CreateDirectory($out) | Out-Null
Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',$project,'--export-release','Mithila Web',(Join-Path $out 'index.html')) (Join-Path $tools 'logs/mithila-stream.log')
