param([switch]$UseBake)
$ErrorActionPreference='Stop'
$tools=(Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
. (Join-Path $tools 'common.ps1')
$engine=Resolve-Godot
$work=Join-Path $tools 'cache/grove19'
$art=Join-Path $script:RepoRoot 'ramayana/mithila/space/art'
if(!$UseBake){
    python -u (Join-Path $PSScriptRoot 'masonry.py')
    if($LASTEXITCODE){throw 'Sun study failed'}
}
$project=Join-Path $tools 'cache/mithila-player/project'
$geometry=Join-Path $work 'stonework.bin'
$models=Join-Path $art 'promise-stonework.res'
$visibility=Join-Path $work 'foreshade.bin'
$light=Join-Path $art 'promise-foreshade.webp'
Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',$project,'--script',(Join-Path $PSScriptRoot 'pack.gd'),'--',$geometry,$models,'uv2') (Join-Path $tools 'logs/grove-masonry.log')
Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',$project,'--script',(Join-Path $PSScriptRoot 'encode.gd'),'--',$visibility,$light) (Join-Path $tools 'logs/grove-foreshade.log')
Get-Item -LiteralPath $light,$models|Select-Object Name,Length
