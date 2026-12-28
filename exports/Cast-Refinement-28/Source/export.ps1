param([ValidateSet("Web","Windows","Import")][string]$Target="Web",[string]$Cache="tools/cache/cast-review28")
$ErrorActionPreference="Stop"
. ./tools/common.ps1
$g=Resolve-Godot
$here=(Resolve-Path -LiteralPath ".").Path
$work=[IO.Path]::GetFullPath((Join-Path $here $Cache))
$project="$work/Stage"
$src="$PSScriptRoot/Stage"
foreach($path in @($work,$project,"$work/user","$work/web","$work/user/Godot/export_templates/4.7.2.stable")){
 [IO.Directory]::CreateDirectory($path)|Out-Null
}
$tpl=(Resolve-Path tools/export_templates).Path.Replace("\","/")
$webtemplate="Godot/export_templates/4.7.2.stable/web_nothreads_release.zip"
$websrc=@("$here/tools/cache/release25/data/$webtemplate","$env:APPDATA/$webtemplate","$tpl/4.7.2.stable/web_nothreads_release.zip")|Where-Object {Test-Path -LiteralPath $_}|Select-Object -First 1
if ($websrc -and !(Test-Path -LiteralPath "$work/user/$webtemplate")){Copy-Item -LiteralPath $websrc -Destination "$work/user/$webtemplate"}
Copy-Item -Path "$src/*" -Destination $project -Recurse -Force
$settings=[IO.File]::ReadAllText("$project/export_presets.cfg").Replace("res://../../../../tools/export_templates",$tpl)
[IO.File]::WriteAllText("$project/export_presets.cfg",$settings)
$before=$env:APPDATA
$env:APPDATA="$work/user"
$ErrorActionPreference="Continue"
try {
 & $g --headless --audio-driver Dummy --path $project --editor --import --quit 2>&1 | ForEach-Object { $_.ToString() } |Set-Content "$work/import.log" -Encoding UTF8
 $rc=$LASTEXITCODE
 $errors=Get-Content "$work/import.log"|Select-String 'Parse Error|SCRIPT ERROR|SHADER ERROR|ERROR:' -Context 0,1
 if ($rc -ne 0 -or $errors){$errors|Select-Object -First 8;throw "Import failed"}
 if($Target -ne "Import"){
  $out=if ($Target -eq "Web"){"$work/web/index.html"}else{"$work/Cast.exe"}
  & $g --headless --audio-driver Dummy --path $project --export-release "Mithila $Target" $out 2>&1|ForEach-Object { $_.ToString() }|Set-Content "$work/export-$Target.log" -Encoding UTF8
  $rc=$LASTEXITCODE
  $errors=Get-Content "$work/export-$Target.log"|Select-String 'Parse Error|SCRIPT ERROR|SHADER ERROR|ERROR:' -Context 0,1
  if ($rc -ne 0 -or $errors){$errors|Select-Object -First 8;throw "Export failed"}
  Get-Item -LiteralPath $out|Select-Object Name,Length,LastWriteTime
 }
}finally{$env:APPDATA=$before}
