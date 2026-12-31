# Dedicated browser staging and export. Keep the Windows cache and the
# standard Web output available for visual A/B comparisons.
param([string]$GodotPath, [switch]$Campaign, [string]$LocalStage)
$ErrorActionPreference='Stop'
$tools = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
. (Join-Path $tools 'common.ps1')
. (Join-Path $tools 'mithila_project.ps1')
$engine = Resolve-Godot $GodotPath
$cache = Join-Path $tools 'cache/mithila-stream'
$out = Join-Path $script:RepoRoot 'exports/ramayana-stream'
if ($Campaign) {
    if (!(Test-Path -LiteralPath (Join-Path $tools 'qa/node_modules/fflate/umd/index.js'))) {
        throw 'Install the pinned browser dependencies from the repository root with npm ci --prefix tools/qa.'
    }
    Assert-BuildPython
    & python (Join-Path $tools 'mithila/borrowed/assemble.py')
    if ($LASTEXITCODE -ne 0) { throw 'Unable to assemble the campaign.' }
    $cache = Join-Path $tools 'cache/dec24/stream'
    $out = Join-Path $cache 'export'
}
if ($LocalStage) {
    if (!$Campaign) { throw 'Use -LocalStage with -Campaign.' }
    $base = [IO.Path]::GetFullPath((Join-Path $tools 'cache'))
    $cache = [IO.Path]::GetFullPath((Join-Path $base $LocalStage))
    if (!$cache.StartsWith($base+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)) {
        throw 'LocalStage must name a directory under tools/cache.'
    }
    $out = Join-Path $cache 'web'
}
$project = Initialize-MithilaProject $engine -Cache $cache -StreamTextures -SeparateCast:$Campaign
$presets = Get-Content -LiteralPath (Join-Path $script:RepoRoot 'ramayana/export_presets.cfg') -Raw
$templates = (Join-Path $tools 'export_templates').Replace('\','/')
$presets = $presets.Replace('res://../tools/export_templates', $templates)
[IO.File]::WriteAllText((Join-Path $project 'export_presets.cfg'), $presets)
if ($Campaign) {
    Install-MithilaCompany $engine $project -Browser
    $textures = Join-Path $project 'mithila/space/company/texture-index.json'
    Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',$project,'--script',(Join-Path $tools 'mithila/company/texture_keys.gd'),'--',(Join-Path $tools 'cache/campaign-cast'),$textures) (Join-Path $tools 'logs/mithila-textures.log')
}
[IO.Directory]::CreateDirectory($out) | Out-Null
Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',$project,'--export-release','Mithila Web',(Join-Path $out 'index.html')) (Join-Path $tools 'logs/mithila-stream.log')
# Use the exact imported meshes that went into the standard export.
$saver = Join-Path $cache 'saver'
[IO.Directory]::CreateDirectory($saver) | Out-Null
if (!$Campaign) {
    Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',$project,'--quit-after','5','--script',(Join-Path $PSScriptRoot 'saver.gd'),'--',$saver) (Join-Path $tools 'logs/mithila-saver.log')
}
Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',$project,'--quit-after','5','--script',(Join-Path $PSScriptRoot 'craft.gd'),'--',$saver,(Join-Path $out 'index.pck')) (Join-Path $tools 'logs/mithila-craft.log')
Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',$project,'--quit-after','5','--script',(Join-Path $PSScriptRoot 'locks.gd'),'--',$saver,(Join-Path $out 'index.pck')) (Join-Path $tools 'logs/mithila-locks.log')
Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',$project,'--quit-after','5','--script',(Join-Path $PSScriptRoot 'inspect_packs.gd'),'--',(Join-Path $saver 'needs.json')) (Join-Path $tools 'logs/mithila-routes.log')
if ($Campaign) {
    $stageArgs = @()
    if ($LocalStage) { $stageArgs = @('--local-stage', $cache) }
    $graphics = @()
    if ((Get-Command node -ErrorAction SilentlyContinue) -and (Test-Path -LiteralPath (Join-Path $tools 'qa/node_modules/playwright'))) {
        $graphics = @('--prepare-graphics')
    } else {
        Write-Warning 'Playwright unavailable. The browser will compile uncached shaders on demand.'
    }
    & python (Join-Path $PSScriptRoot 'delivery.py') --compact --campaign @stageArgs @graphics
    if ($LASTEXITCODE -ne 0) { throw 'Campaign Web packaging failed.' }
    & python (Join-Path $tools 'mithila/cast/check_packages.py') --campaign @stageArgs
    if ($LASTEXITCODE -ne 0) { throw 'Campaign Web verification failed.' }
}
