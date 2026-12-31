# Run a focused set of campaign checks without writing the player's save.
[CmdletBinding()]
param(
    [string]$GodotPath,
    [ValidateSet('scripts','trail','brothers','ride','khara','echo','beams','roads','companies','herald','tremor','reveal','giant','axle','bankduel','wheelhunt','chase','flight','arrow','scores','moments','practice','retry','bookmarks','walking','completed')]
    [string[]]$Case = @('scripts','trail','brothers','ride','khara','echo','beams','roads','herald','companies','tremor','reveal','giant','axle','bankduel','wheelhunt','chase','flight','arrow','scores','moments','practice','retry','bookmarks','walking'),
    [switch]$UseStagedProject,
    [string]$CompletedJourney
)
$ErrorActionPreference = 'Stop'
if ($Case -contains 'completed') {
    if (!$CompletedJourney -or !(Test-Path -LiteralPath $CompletedJourney -PathType Leaf)) {
        throw 'Use -Case completed -CompletedJourney path/to/journey.json with a finished test journey.'
    }
    $CompletedJourney = (Resolve-Path -LiteralPath $CompletedJourney).Path
}
$tools = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
. (Join-Path $tools 'common.ps1')
$engine = Resolve-Godot $GodotPath
$cache = Join-Path $tools 'cache/dec24/campaign'
$project = Join-Path $cache 'project'
if (!$UseStagedProject) {
    & (Join-Path $PSScriptRoot 'build.ps1') -StageOnly -GodotPath $engine
}
if (!(Test-Path -LiteralPath (Join-Path $project 'project.godot') -PathType Leaf)) {
    throw "No staged campaign in $project"
}
$previousData = $env:APPDATA
try {
    foreach ($name in $Case) {
        $env:APPDATA = Join-Path $cache "test-profiles/$name"
        [IO.Directory]::CreateDirectory($env:APPDATA) | Out-Null
        $checkName = if ($name -eq 'practice') { 'moments' } else { $name }
        $script = Join-Path $PSScriptRoot "check_$checkName.gd"
        $log = Join-Path $cache "checks/$name.log"
        $parameters = @('--headless','--audio-driver','Dummy','--path',$project,
            '--single-threaded-scene','--fixed-fps','30','--script',$script,
            '--','--external-input','--mithila-preview')
        if ($name -eq 'practice') { $parameters += '--practice' }
        if ($name -eq 'completed') { $parameters += @('--label=completed','--journey',$CompletedJourney) }
        Invoke-Godot $engine $parameters $log
        $pass = Get-Content -LiteralPath $log | Where-Object { $_ -like 'PASS *' }
        if (!$pass) { throw "No success marker in $log" }
        Write-Output "$name  $pass"
    }
} finally {
    $env:APPDATA = $previousData
}
