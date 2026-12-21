param([string]$Name='sprays',[int]$Size=512,[int]$Samples=24,[int]$Rays=12,[switch]$Resume,[switch]$Sun,[switch]$Soil)
$ErrorActionPreference='Stop'
$tools=(Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
. (Join-Path $tools 'common.ps1')
$engine=Resolve-Godot
$work=Join-Path $tools 'cache/grove19'
[IO.Directory]::CreateDirectory($work)|Out-Null
$argsList=@('--name',$Name,'--size',$Size,'--samples',$Samples,'--rays',$Rays)
if($Resume){$argsList+='--resume'}
if($Sun){python -u (Join-Path $PSScriptRoot 'sun.py') --size $Size --samples $Samples --name $Name}
elseif($Soil){python -u (Join-Path $PSScriptRoot 'soil.py') --name $Name --size $Size --samples $Samples --rays $Rays}
else {python -u (Join-Path $PSScriptRoot 'sky_bake.py') @argsList}
if($LASTEXITCODE){throw 'Rendering branch models failed'}
$source=Join-Path $work "$Name.bin"
$target=Join-Path $work "$Name.webp"
Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',(Join-Path $tools 'cache/mithila-player/project'),'--script',(Join-Path $PSScriptRoot 'encode.gd'),'--',$source,$target) (Join-Path $tools "logs/grove-$Name.log")
Get-Item -LiteralPath $target|Select-Object Name,Length
