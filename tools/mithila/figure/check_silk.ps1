# Optional lighting and expression checks for the two fitted female rigs.
# The game only needs the finished textures and meshes. Recreate after
# rebuilding the cast or when changing the facial rig or bridal jewellery.
param([switch]$BakeLight, [switch]$SkipMotion, [switch]$SitaOnly)
$ErrorActionPreference = 'Stop'
$tools = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
. (Join-Path $tools 'common.ps1')
. (Join-Path $tools 'mithila_project.ps1')
$engine = Resolve-Godot
$project = Initialize-MithilaProject $engine -Cache (Join-Path $tools 'cache/mithila-portraits')
$work = Join-Path $tools 'cache/cast16'
[IO.Directory]::CreateDirectory($work) | Out-Null
$flags = @('--headless','--audio-driver','Dummy','--path',$project,'--script')
function Invoke-FigureStudy([string]$Tool, [string[]]$Arguments) {
    python (Join-Path $tools "mithila/$Tool") @Arguments
    if ($LASTEXITCODE -ne 0) { throw "Failed to run $Tool" }
}

if (!$SkipMotion) {
    $layout = Join-Path $PSScriptRoot 'vaidehi/verify_bake.gd'
    $report = Join-Path $tools 'logs/vaidehi-verify.log'
    Invoke-Godot $engine ($flags + @($layout)) $report
    Get-Content -LiteralPath $report | Select-String 'Vaidehi'
    $labels = @()
    foreach ($case in @('listen','speech','interrupt')) {
        $label = "lilyface-$case"
        $labels += $label
        $take = (Join-Path $work $label).Replace('\','/')
        $argsList = @((Join-Path $PSScriptRoot 'sita_portrait.gd'),'--','sita',$take,'20,24,30,45,60,90')
        if ($case -eq 'listen') { $argsList += 'janaka,wedding' }
        elseif ($case -eq 'speech') { $argsList += @('janaka','delivery') }
        else { $argsList += @('janaka','interrupt') }
        Invoke-Godot $engine ($flags + $argsList) (Join-Path $tools "logs/$label.log")
    }
    Invoke-FigureStudy 'figure/portrait_motion.py' $labels
}
if ($BakeLight) {
    # Stage the results away from the game while ray tracing. Body contact
    # writes intermediate frames, only the full set should reach the player.
    $stage = Join-Path $work 'silk'
    [IO.Directory]::CreateDirectory($stage) | Out-Null
    $art = Join-Path $script:RepoRoot 'ramayana/mithila/space/art'
    $capture = Join-Path $tools 'mithila/cast/contact_poses.gd'
    foreach ($role in @('sita','malini')) {
        if ($SitaOnly -and $role -ne 'sita') { continue }
        $poses = (Join-Path $work "$role-poses.json").Replace('\','/')
        if ($role -eq 'sita') {
            $scenes = 'janaka,wedding'
            $source = 'promise-videha.glb'
            $face = @('--size','1536','--rays','4096')
            $skin = @('--size','1280','--rays','512')
        } else {
            $scenes = 'road,janaka'
            $source = 'promise-malini.glb'
            $face = @('--size','1280','--rays','3072')
            $skin = @('--size','1152','--rays','384')
        }
        Invoke-Godot $engine ($flags + @($capture,'--',$role,$scenes,$poses)) (Join-Path $tools "logs/$role-contact.log")
        $head = "$role-portrait.glb"
        $scatter = Join-Path $stage "$role-scatter.webp"
        $contact = Join-Path $stage "$role-contact.webp"
        Invoke-FigureStudy 'cast/face_light.py' ($face + @('--head',$head,'--body',$source,'--output',$scatter))
        Invoke-FigureStudy 'cast/body_light.py' ($skin + @('--role',$role,'--head',$head,'--source',$source,'--output',$contact))
        Copy-Item -LiteralPath $scatter,$contact -Destination $art -Force
    }
}
