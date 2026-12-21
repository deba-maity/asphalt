param([string]$Name='canopy',[int]$Size=4096,[int]$Samples=4,[int]$Workers=2)
$ErrorActionPreference='Stop'
$tools=(Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
. (Join-Path $tools 'common.ps1')
$engine=Resolve-Godot
$work=Join-Path $tools 'cache/grove19'
[IO.Directory]::CreateDirectory($work)|Out-Null
$cs=Join-Path $PSScriptRoot 'Skylight.cs'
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
[MithilaGrove.Skylight]::Bake($source,$Size,$Samples,$Workers)
Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',(Join-Path $tools 'cache/mithila-player/project'),'--script',(Join-Path $PSScriptRoot 'encode.gd'),'--',$source,$target,[string]$Size) (Join-Path $tools "logs/grove-$Name.log")
Get-Item -LiteralPath $target|Select-Object Name,Length
