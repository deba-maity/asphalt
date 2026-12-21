[CmdletBinding(DefaultParameterSetName='Render')]
param(
    [Parameter(ParameterSetName='Quick')][switch]$Preview,
    [Parameter(ParameterSetName='Render')][switch]$Check,
    [Parameter(ParameterSetName='Render')][switch]$VerifyOnly,
    [switch]$Daylight,
    [string]$BlenderPath
)

# Start Blender without a visible window. Keep the scene in exports and all
# logs, quick renders and test packages under the ignored studio cache.
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '../../../..')).Path
$source = $PSScriptRoot.Substring($root.Length + 1)
$stage = 'tools/cache/sita23/studio'
$cache = Join-Path $root $stage
$null = New-Item -ItemType Directory -Force -Path $cache
if (!$BlenderPath) {
    $BlenderPath = Join-Path $root 'tools/cache/blender/blender-4.5.16-windows-x64/blender.exe'
}
if (!(Test-Path -LiteralPath $BlenderPath -PathType Leaf)) {
    throw 'Pass the path of Blender 4.5 LTS with -BlenderPath.'
}
$blender = (Resolve-Path -LiteralPath $BlenderPath).Path
$common = @('--background', '--factory-startup', '--threads', '4', '--python-exit-code', '1')

function Invoke-SitaBlenderStage {
    param([string]$Script, [string[]]$Options)
    $stdout = Join-Path $cache "studio-build-$Script.log"
    $stderr = Join-Path $cache "studio-build-$Script.err"
    if ($Daylight -and $Script -eq 'hero') { $Options += '--daylight' }
    $parameters = $common + @('--python', "$source/$Script.py", '--') + $Options
    $result = Start-Process -FilePath $blender -WorkingDirectory $root -ArgumentList $parameters -Wait -PassThru -WindowStyle Hidden -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    if ($result.ExitCode -ne 0) {
        Get-Content -LiteralPath $stdout -Tail 12
        Get-Content -LiteralPath $stderr -Tail 12
        throw "Blender stage $Script exited with $($result.ExitCode)."
    }
    Get-Content -LiteralPath $stdout | Select-String '^inspect'
}

if ($Preview) {
    Invoke-SitaBlenderStage -Script 'hero' -Options @('--name', 'proof', '--width', '576', '--samples', '48')
    Write-Output (Join-Path $cache 'proof.png')
    return
}

$mode = if ($Check) { '--check' } else { '--final' }
$filename = if ($Daylight) { 'Sita-Daylight.blend' } else { 'Sita.blend' }
$scene = if ($Check) { "$stage/package-test/$filename" } else { "exports/Portraits/Studio/$filename" }
if (!$VerifyOnly) {
    Invoke-SitaBlenderStage -Script 'hero' -Options @($mode, '--width', '1280', '--samples', '320')
}
Invoke-SitaBlenderStage -Script 'verify' -Options @($scene)
Write-Output (Join-Path $root $scene)
