param([string]$Name='canopy',[int]$Size=4096,[int]$Samples=4,[int]$Workers=2,[switch]$CloudDepth)
$ErrorActionPreference='Stop'
$tools=(Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
. (Join-Path $tools 'common.ps1')
$engine=Resolve-Godot
$work=Join-Path $tools 'cache/grove19'
[IO.Directory]::CreateDirectory($work)|Out-Null
$cs=@((Join-Path $PSScriptRoot 'Skylight.cs'))
if($CloudDepth){
    if(-not $PSBoundParameters.ContainsKey('Name')){$Name='cloud-depth'}
    if(-not $PSBoundParameters.ContainsKey('Size')){$Size=2048}
    $cs+=Join-Path $PSScriptRoot 'CloudDepth.cs'
}
if($PSVersionTable.PSVersion.Major -lt 6){
    $opts=[System.CodeDom.Compiler.CompilerParameters]::new()
    [void]$opts.ReferencedAssemblies.Add("System.dll")
    [void]$opts.ReferencedAssemblies.Add("System.Core.dll")
    $opts.GenerateInMemory=$true
    $opts.CompilerOptions='/optimize'
    Add-Type -Path $cs -CompilerParameters $opts
} else {Add-Type -Path $cs -CompilerOptions '/optimize'}
$source=Join-Path $work "$Name.bin"
$target=Join-Path $work "$Name.webp"
$options=@('--headless','--audio-driver','Dummy','--path',(Join-Path $tools 'cache/mithila-player/project'),'--script',(Join-Path $PSScriptRoot 'encode.gd'),'--',$source,$target,[string]$Size)
if($CloudDepth){
    # A .962 radian patch above the horizon. No terrain, and equal angular
    # sampling horizontally and vertically to within two percent.
    $rows=[int][Math]::Round(.15625*$Size)
    [MithilaGrove.Skylight]::Depth($source,$Size,$rows,$Samples,$Workers)
    $options+=[string]$rows
}else{
    [MithilaGrove.Skylight]::Bake($source,$Size,$Samples,$Workers)
}
Invoke-Godot $engine $options (Join-Path $tools "logs/grove-$Name.log")
Get-Item -LiteralPath $target|Select-Object Name,Length
