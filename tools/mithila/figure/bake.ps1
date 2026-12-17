# Re-import the re-sculpted desktop models, then derive the browser
# expressions and matching skinned sun silhouettes from those imports.
param(
    [ValidateSet('rama','lakshmana','sita','janaka','dasharatha','vishvamitra','ketu','malini')]
    [string[]]$Roles = @('rama','lakshmana','sita'),
    [switch]$BodyOnly
)
$ErrorActionPreference='Stop'
$tools=(Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
. (Join-Path $tools 'common.ps1')
. (Join-Path $tools 'mithila_project.ps1')
$engine=Resolve-Godot
$cache=Join-Path $tools 'cache/mithila-portraits'
$project=Initialize-MithilaProject $engine -Cache $cache
$art=Join-Path $script:RepoRoot 'ramayana/mithila/space/art'
$flags=@('--headless','--audio-driver','Dummy','--path',$project,'--script')
if (!$BodyOnly) {
    $pack=Join-Path $tools 'mithila/cast/bake_shapes.gd'
    Invoke-Godot $engine ($flags+@($pack,'--',$art)+$Roles) (Join-Path $tools 'logs/figure-shapes.log')
    Get-Content -LiteralPath (Join-Path $tools 'logs/figure-shapes.log') | Select-String 'vertices,'
}
foreach($role in $Roles) {
    $shadow=Join-Path $tools 'mithila/bake_silhouettes.gd'
    $log=Join-Path $tools "logs/figure-shadows-$role.log"
    Invoke-Godot $engine ($flags+@($shadow,'--',"--role=$role")) $log
    $costumes=if ($role -eq 'sita') {@('videha','bride')} else {@($role)}
    foreach($costume in $costumes) {
        $name="shadow-promise-$costume.res"
        $path=Join-Path $project "mithila/space/art/$name"
        if (!((Get-Content -LiteralPath $log) -match $name)) { throw "No shadow for $name" }
        Copy-Item -LiteralPath $path -Destination (Join-Path $art $name) -Force
    }
}
