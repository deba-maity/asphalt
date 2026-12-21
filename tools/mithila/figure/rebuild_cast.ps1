# Rebuild the fitted cast using the game's Godot, capture rigs and Python tools.
# A normal game export reads the finished assets directly and skips this step.
param([switch]$UseFitCache, [switch]$VerifyOnly)
$ErrorActionPreference = 'Stop'
$tools = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
. (Join-Path $tools 'common.ps1')
. (Join-Path $tools 'mithila_project.ps1')
$engine = Resolve-Godot
$portraits = Join-Path $tools 'cache/mithila-portraits'
$project = Initialize-MithilaProject $engine -Cache $portraits
$work = Join-Path $tools 'cache/cast16'
[IO.Directory]::CreateDirectory($work) | Out-Null
$art = Join-Path $script:RepoRoot 'ramayana/mithila/space/art'
$flags = @('--headless','--audio-driver','Dummy','--path',$project,'--script')
$motion = Join-Path $tools 'mithila/cast/movement.gd'
$scenes = [ordered]@{
    rama='road,janaka,wedding'
    lakshmana='road,janaka,wedding'
    sita='janaka,wedding'
    ketu='road,janaka'
    malini='road,janaka'
    janaka='janaka,wedding'
    dasharatha='janaka,wedding'
    vishvamitra='road,janaka,wedding'
}
$costumes = @('rama','lakshmana','videha','bride','ketu','malini','janaka','dasharatha','vishvamitra')
function Invoke-CastTool([string]$File,[string[]]$Options=@()) {
    python (Join-Path $tools "mithila/$File") @Options
    if ($LASTEXITCODE -ne 0) { throw "Failed to run $File" }
}
foreach ($role in $scenes.Keys) {
    $label = if ($VerifyOnly) { "check19-$role" } else { "live19-$role" }
    $take = (Join-Path $work $label).Replace('\','/')
    $log = Join-Path $tools "logs/$label.log"
    Invoke-Godot $engine ($flags+@($motion,'--',$role,$take,'30,60',$scenes[$role])) $log
    Get-Content -LiteralPath $log | Select-String 'TEST FINISHED'
}
if ($VerifyOnly) { return }
foreach ($role in @('malini','lakshmana')) {
    $take = (Join-Path $work "company-$role").Replace('\','/')
    Invoke-Godot $engine ($flags+@($motion,'--',$role,$take,'30','janaka','company')) (Join-Path $tools "logs/company-$role.log")
}
Invoke-CastTool 'figure/drape_balance.py' (@('--preview')+$costumes)
$options = @('--preview')
if ($UseFitCache) { $options += '--cached' }
Invoke-CastTool 'figure/fit_cast.py' ($options+$costumes)
Invoke-CastTool 'figure/finish_cast.py'
Invoke-CastTool 'figure/lotus_portrait.py'
Invoke-CastTool 'cast/visitors.py'
Invoke-CastTool 'cast/visitor_shadows.py'
$guests = Join-Path $tools 'mithila/cast/bake_guests.gd'
Invoke-Godot $engine ($flags+@($guests,'--',($work.Replace('\','/')+'/'),($art.Replace('\','/')+'/'))) (Join-Path $tools 'logs/guest-forms.log')
Invoke-CastTool 'kosala/workshop.py'
$props = Join-Path $tools 'mithila/kosala/bake.gd'
$raw = (Join-Path $tools 'cache/kosala/craft.bin').Replace('\','/')
$pack = (Join-Path $art 'kosala-craft.res').Replace('\','/')
Invoke-Godot $engine ($flags+@($props,'--',$raw,$pack)) (Join-Path $tools 'logs/cast-workshop.log')
& (Join-Path $PSScriptRoot 'bake.ps1') -BodyOnly -Roles @('rama','lakshmana','ketu','janaka','dasharatha','vishvamitra')
& (Join-Path $PSScriptRoot 'bake.ps1') -Roles @('sita','malini')
