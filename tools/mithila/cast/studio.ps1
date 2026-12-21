# Isolated cast study. Import the same sources and run the same performer as the chapter.
param([Parameter(Mandatory=$true)][string]$Label,[string]$Role='rama',[string]$Scene='road',[string]$Views='all')
$ErrorActionPreference='Stop'
$tools=(Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
. (Join-Path $tools 'common.ps1')
. (Join-Path $tools 'mithila_project.ps1')
$engine=Resolve-Godot
$work=Join-Path $tools 'cache/mithila-portraits'
$project=Initialize-MithilaProject $engine -Cache $work
$templates=(Join-Path $tools 'export_templates').Replace('\','/')
$cfg=[IO.File]::ReadAllText((Join-Path $script:RepoRoot 'ramayana/export_presets.cfg'))
[IO.File]::WriteAllText((Join-Path $project 'export_presets.cfg'),$cfg.Replace('res://../tools/export_templates',$templates))
# Do not replace the player's scene in any project used for a release export.
$sceneScript=if ($Role -eq 'probes') {'probes.gd'} elseif ($Role -eq 'cast') {'../figure/cast_stage.gd'} else {'studio.gd'}
Copy-Item -LiteralPath (Join-Path $PSScriptRoot $sceneScript) -Destination (Join-Path $project 'studio.gd') -Force
$sceneText=@'
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://studio.gd" id="1"]

[node name="Portraits" type="Node3D"]
script = ExtResource("1")
'@
[IO.File]::WriteAllText((Join-Path $project 'main.tscn'),$sceneText)
$out=Join-Path $work 'web'
[IO.Directory]::CreateDirectory($out) | Out-Null
Invoke-Godot $engine @('--headless','--audio-driver','Dummy','--path',$project,'--export-release','Mithila Web',(Join-Path $out 'index.html')) (Join-Path $tools 'logs/mithila-portraits.log')
node (Join-Path $PSScriptRoot 'studio.cjs') $Label $Role $Scene $Views
if ($LASTEXITCODE -ne 0) {throw 'WebGL cast study failed'}
