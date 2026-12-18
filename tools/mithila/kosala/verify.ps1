# Run the complete chapter from the embedded Windows resource pack.
# The external test script and its private save are never shipped to players.
param(
    [switch]$East,
    [switch]$Quick,
    [switch]$SkipScenes,
    [switch]$Revisit,
    [switch]$Sweep,
    [ValidatePattern('^[01]{5}$')][string]$Branches,
    [string]$Pack,
    [string]$GodotPath
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '../../common.ps1')
$engine = Resolve-Godot $GodotPath
if (!$Pack) { $Pack = Join-Path $script:RepoRoot 'exports/Mithila/Mithila.exe' }
$packPath = (Resolve-Path -LiteralPath $Pack).Path
$scriptPath = Join-Path $PSScriptRoot 'check.gd'
if ($Sweep) {
    if ($Revisit -or $East -or $SkipScenes -or $Quick) {
        throw 'Use -Sweep by itself or with a single -Branches pattern.'
    }
    # All 32 combinations use the same test driver. Skip film time here.
    # The separate full runs cover dialogue delivery and recovery from disk.
    $cases = if ($Branches) { @($Branches) } else {
        0..31 | ForEach-Object { [Convert]::ToString($_, 2).PadLeft(5, '0') }
    }
    foreach ($bits in $cases) {
        $tag = "kosala-routes-$bits"
        $log = Join-Path $script:RepoRoot "tools/logs/$tag.log"
        $params = @(
            '--headless','--single-threaded-scene','--audio-driver','Dummy',
            '--fixed-fps','30','--main-pack',$packPath,'--script',$scriptPath,
            '--','--mithila-preview',"--label=$tag",'--recover','--warp','--reach',
            '--skip',"--branches=$bits"
        )
        Invoke-Godot $engine $params $log
        $lines = Get-Content -LiteralPath $log
        $total = $lines | Select-String '^OK time=' | Select-Object -Last 1 -ExpandProperty Line
        if (!$total -or !($lines -contains 'ROAD totals 17 conversations, 36 lines') -or
            ($lines -match '^(WARNING|ERROR|SCRIPT ERROR)')) { throw "Invalid result at $bits" }
        # OFF records measurements over 12 mm for review. Each contact
        # has its own acceptance test in check.gd, including the roof.
        $lines | Select-String '^OFF '
        Write-Output "$bits $total"
    }
    return
}
$route = if ($East) { 'east' } else { 'west' }
if ($Branches) {
    if ($East) { throw 'Choose either -East or -Branches.' }
    $route = 'paths-' + $Branches
}
if ($Quick) { $route += '-quick' }
if ($SkipScenes) { $route += '-skip' }
$label = 'kosala-verify-' + $route
$log = Join-Path $script:RepoRoot "tools/logs/$label.log"
$points = @(
    'ayodhya-3','farewell-1','sarayu-1','tamasa-2','ganga-7','vatsa-2',
    'prayaga-4','hermitage-3','hermitage-7','monsoon-3','bereft-2',
    'ingudi-1','chitrakuta-1','brothers-1','paduka-1','nandigrama-1',
    'nandigrama-2','nandigrama-5'
)
$options = @(
    '--headless','--single-threaded-scene','--audio-driver','Dummy',
    '--fixed-fps','30','--main-pack',$packPath,'--script',$scriptPath,
    '--','--mithila-preview',"--label=$label",'--recover','--reach',
    ('--reopen=' + ($points -join ','))
)
if ($Branches) { $options += "--branches=$Branches" }
if ($East) { $options += '--east' }
if ($Quick) { $options += '--warp' }
if ($SkipScenes) { $options += '--skip' }
if ($Revisit) { $options += '--visits' }
Write-Output "Testing $packPath ($route)"
Invoke-Godot $engine $options $log
$result = Get-Content -LiteralPath $log -Encoding UTF8
if (!($result -match '^OK time=')) { throw 'The run stopped before the regency' }
foreach ($point in $points) {
    if (!($result -contains "  REOPEN verified $point")) { throw "Missing checkpoint $point" }
}
if ($Revisit -and !($result -match '^OK revisits=16 ')) { throw 'Incomplete replay check' }
$result | Select-String '^OK time=|^REACH maximum|^OFF |^OK revisits=|^ROAD totals'
