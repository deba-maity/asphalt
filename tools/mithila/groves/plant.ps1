param([string]$Atlas='sprays')
$ErrorActionPreference='Stop'
$tools=(Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
. (Join-Path $tools 'common.ps1')
$engine=Resolve-Godot
$work=Join-Path $tools 'cache/grove19'
$art=Join-Path $script:RepoRoot 'ramayana/mithila/space/art'
$texture=Get-Item -LiteralPath (Join-Path $work "$Atlas.webp")
python (Join-Path $PSScriptRoot 'branches3d.py')
if($LASTEXITCODE){throw 'Tree geometry failed'}
$source=Join-Path $work 'branches.bin'
$target=Join-Path $art 'groves.res'
Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',(Join-Path $tools 'cache/mithila-player/project'),'--script',(Join-Path $PSScriptRoot 'pack.gd'),'--',$source,$target) (Join-Path $tools 'logs/grove-meshes.log')
Copy-Item -LiteralPath $texture.FullName -Destination (Join-Path $art 'road-sprays.webp') -Force
Get-Item -LiteralPath $target|Select-Object Name,Length
