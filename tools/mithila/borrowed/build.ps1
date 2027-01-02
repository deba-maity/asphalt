# Build into a private staging tree. Existing Mithila builds and player
# profiles are independent of the new chapter data.
param([string]$GodotPath,[switch]$StageOnly,[switch]$Web,[switch]$Android,[switch]$AndroidCompact)
$ErrorActionPreference = 'Stop'
$tools = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
. (Join-Path $tools 'common.ps1')
. (Join-Path $tools 'mithila_project.ps1')
Assert-BuildPython
$cache = Join-Path $tools 'cache/dec24/campaign'
$target = Join-Path $script:RepoRoot 'exports/Dec24/Campaign'
$oldData = $env:APPDATA
try {
    $env:APPDATA = Join-Path $cache 'isolated'
    [IO.Directory]::CreateDirectory($env:APPDATA) | Out-Null
    $engine = Resolve-Godot $GodotPath
    $sources = Join-Path $PSScriptRoot 'assemble.py'
    if ($StageOnly) { & python $sources --partial } else { & python $sources }
    if ($LASTEXITCODE) { throw 'Unable to assemble the campaign.' }
    $project = Initialize-MithilaProject $engine -Cache $cache
    $entryCheck = Join-Path $PSScriptRoot 'check_scripts.gd'
    Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',$project,'--script',$entryCheck) (Join-Path $cache 'check-entrypoints.log')
    $base = [IO.File]::ReadAllText((Join-Path $script:RepoRoot 'ramayana/export_presets.cfg'))
    $templates = (Join-Path $tools 'export_templates').Replace('\','/')
    [IO.File]::WriteAllText((Join-Path $project 'export_presets.cfg'),$base.Replace('res://../tools/export_templates',$templates))
    if ($StageOnly) {
        Write-Output "Staged $project"
        return
    }
    [IO.Directory]::CreateDirectory($target) | Out-Null
    $file = Join-Path $target 'Ramayana.exe'
    $parameters = @('--headless','--audio-driver','Dummy','--path',$project,'--export-release')
    Invoke-Godot $engine ($parameters+@('Mithila Windows',$file)) (Join-Path $cache 'export-windows.log')
    if (!(Test-Path -LiteralPath $file -PathType Leaf)) { throw 'Windows export is missing.' }
    Get-FileHash -LiteralPath $file -Algorithm SHA256 | Format-List Path,Hash
    if ($Android) {
        & python (Join-Path $tools 'package_ramayana_android.py') --engine $engine --campaign
        if ($LASTEXITCODE) { throw 'Unable to package the Android campaign preview.' }
    }
    if ($AndroidCompact) {
        $mobileCache = Join-Path $tools 'cache/dec24/mobile'
        $mobile = Initialize-MithilaProject $engine -Cache $mobileCache -StreamTextures
        $cfg = $base.Replace('res://../tools/export_templates',$templates)
        $cfg = $cfg -replace '(name="Mithila Android"\s+custom_features="mithila_preview)"', '$1,packed_expressions"'
        if (!$cfg.Contains('mithila_preview,packed_expressions')) {
            throw 'Missing packed expression feature for the compact Android preset.'
        }
        [IO.File]::WriteAllText((Join-Path $mobile 'export_presets.cfg'),$cfg)
        & python (Join-Path $tools 'package_ramayana_android.py') --engine $engine --campaign --compact
        if ($LASTEXITCODE) { throw 'Unable to package the compact Android campaign preview.' }
    }
    if ($Web) {
        $webFile = 'Godot/export_templates/4.7.2.stable/web_nothreads_release.zip'
        $webTemplate = Join-Path $oldData $webFile
        $webPrivate = Join-Path $env:APPDATA $webFile
        if (Test-Path -LiteralPath $webTemplate -PathType Leaf) {
            [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($webPrivate)) | Out-Null
            Copy-Item -LiteralPath $webTemplate -Destination $webPrivate -Force
        }
        # One monolithic Web pack can no longer fit the campaign. Keep the
        # desktop build independent and use the streamed Web entry point.
        & (Join-Path $tools 'mithila/promise/web.ps1') -GodotPath $engine -Campaign
        Write-Output "Browser campaign at $target/Stream/index.html"
    }
} finally {
    $env:APPDATA = $oldData
}
