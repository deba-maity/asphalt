# Drive Dandaka from the shipped resource pack with an isolated save.
# Choose -East for the ledge and stream route. Use the default 30 Hz
# step for timing. -Quick advances seven coarse ticks per engine frame.
param(
    [switch]$East,
    [switch]$Quick,
    [switch]$Reload,
    [switch]$Defeat,
    [switch]$Revisit,
    [switch]$Journal,
    [switch]$Cadence,
    [switch]$Voices,
    [string]$Pack,
    [string]$GodotPath
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '../../common.ps1')
$engine = Resolve-Godot $GodotPath
if (!$Pack) { $Pack = Join-Path $script:RepoRoot 'exports/Mithila/Mithila.exe' }
$packPath = (Resolve-Path -LiteralPath $Pack).Path
$program = Join-Path $PSScriptRoot 'check.gd'
$label = if ($East) { 'dandaka-verify-east' } else { 'dandaka-verify-west' }
if ($Quick) { $label += '-quick' }
$log = Join-Path $script:RepoRoot "tools/logs/$label.log"
$options = @(
    '--headless','--single-threaded-scene','--audio-driver','Dummy',
    '--fixed-fps','30','--main-pack',$packPath,'--script',$program,
    '--','--mithila-preview',"--label=$label",'--manual','--maps'
)
if ($East) { $options += '--east' }
if ($Quick) { $options += '--warp' }
if ($Reload) { $options += '--reload' }
if ($Defeat) { $options += '--defeat' }
if ($Revisit) { $options += '--revisit' }
if ($Journal) { $options += '--journal' }
if ($Cadence) { $options += '--cadence' }
if ($Voices) { $options += '--voices' }
Invoke-Godot $engine $options $log
$result = Get-Content -LiteralPath $log
if (!($result -match '^PASS objectives=')) { throw "Run ended before Dandaka was complete. See $log" }
if ($Revisit -and !($result -match '^REVISIT PASS ')) { throw "Incomplete revisit check. See $log" }
$result | Select-String '^PASS |^REVISIT PASS |^LIVE |^CARTS |^OTHER ROUTES '
