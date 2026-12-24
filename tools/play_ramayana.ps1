param([switch]$PrepareOnly, [string]$GodotPath)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')
$setupArguments = @{ EngineOnly=$true }
if ($GodotPath) { $setupArguments.GodotPath=$GodotPath }
& (Join-Path $PSScriptRoot 'setup.ps1') @setupArguments
$engine = Resolve-Godot $GodotPath
. (Join-Path $PSScriptRoot 'mithila_project.ps1')
$project = Initialize-MithilaProject $engine
if ($PrepareOnly) { Write-Output "Chapters I through X are prepared at $project"; return }
& $engine --path $project -- --mithila-preview
exit $LASTEXITCODE
