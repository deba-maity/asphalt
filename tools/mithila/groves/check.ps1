param([string]$Pack,[string]$GodotPath)
$ErrorActionPreference='Stop'
. (Join-Path $PSScriptRoot '../../common.ps1')
$engine=Resolve-Godot $GodotPath
if (!$Pack) { $Pack=Join-Path $script:RepoRoot 'exports/Mithila/Mithila.exe' }
$path=(Resolve-Path -LiteralPath $Pack).Path
$audit=Join-Path $PSScriptRoot 'check.gd'
$log=Join-Path $script:RepoRoot 'tools/logs/grove-check.log'
Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--main-pack',$path,'--script',$audit) $log
$result=Get-Content -LiteralPath $log
if (!($result -match '^GROVES [0-9]+ checks, 0 failures,')) {throw 'No completed scenery audit'}
$result | Select-String '^GROVES | trees='
