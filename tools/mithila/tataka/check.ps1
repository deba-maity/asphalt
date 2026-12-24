# Run the forest prologue with the ordinary director and isolated saves.
[CmdletBinding()]
param([switch]$Suite, [string]$GodotPath='')

$ErrorActionPreference = 'Stop'
$tools = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../..')).Path
. (Join-Path $tools 'common.ps1')
. (Join-Path $tools 'mithila_project.ps1')
$engine = Resolve-Godot $GodotPath
$cache = Join-Path $tools 'cache/tataka'
[System.IO.Directory]::CreateDirectory($cache) | Out-Null
$previousAppData = $env:APPDATA
$env:APPDATA = Join-Path $cache 'isolated'
[System.IO.Directory]::CreateDirectory($env:APPDATA) | Out-Null

function Invoke-TatakaVerification([string]$Label, [string[]]$Parameters) {
    $log = Join-Path $cache "$Label.log"
    $ErrorActionPreference = 'Continue'
    & $engine --headless --audio-driver Dummy --path $project @Parameters *> $log
    $rc = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    $lines = Get-Content -LiteralPath $log
    $lines | Select-String '^(PASS|TIMING|CHECKPOINTS|LEGACY)'
    if ($rc -ne 0 -or $lines -match 'ERROR:|WARNING:|^FAIL' -or ($Label -ne 'import' -and !($lines -match '^PASS Tataka '))) {
        $lines | Select-String 'ERROR:|WARNING:|FAIL' | Select-Object -First 8
        throw "Tataka verification failed. Read $log."
    }
}

try {
    $project = Initialize-MithilaProject $engine $cache -SkipImport
    Invoke-TatakaVerification 'import' @('--editor','--import','--quit')
    # A full set of disk restores can exceed 32,000 scene frames while
    # waiting on background imports. Each area's wait remains bounded.
    $base = @('--quit-after','120000','--single-threaded-scene','--fixed-fps','30','--script',
              (Join-Path $PSScriptRoot 'check.gd'),'--','--mithila-preview','--label=tataka')
    Invoke-TatakaVerification 'guided' ($base + @('--keys'))
    if ($Suite) {
        Invoke-TatakaVerification 'touch' ($base + @('--touch','--tactics'))
        Invoke-TatakaVerification 'resume' ($base + @('--mouse','--reload','--legacy','--wide','--hd'))
        Invoke-TatakaVerification 'slow' ($base + @('--slow'))
        Invoke-TatakaVerification 'skip' ($base + @('--skip','--touch'))
        Invoke-TatakaVerification 'serving' ($base + @('--string','--keys','--sixty'))
        Invoke-TatakaVerification 'serving-slow' ($base + @('--string','--wide','--touch','--slow'))
        Invoke-TatakaVerification 'serving-walk' ($base + @('--string','--tactics','--touch'))
        Invoke-TatakaVerification 'serving-look' ($base + @('--string','--tactics','--mouse'))
        Invoke-TatakaVerification 'roots' ($base + @('--movement','--keys'))
        Invoke-TatakaVerification 'assist' ($base + @('--access','--touch'))
        Invoke-TatakaVerification 'phone' ($base + @('--phone','--touch'))
        Invoke-TatakaVerification 'contact-cues' ($base + @('--window','--keys'))
        Invoke-TatakaVerification 'contact-touch' ($base + @('--window','--touch'))
        Invoke-TatakaVerification 'aim-steps' ($base + @('--footing','--keys','--sixty'))
        Invoke-TatakaVerification 'aim-steps-slow' ($base + @('--footing','--keys','--slow'))
        Invoke-TatakaVerification 'rim' ($base + @('--rim','--touch','--sixty'))
        Invoke-TatakaVerification 'rim-slow' ($base + @('--rim','--mouse','--slow'))
        Invoke-TatakaVerification 'vessel' ($base + @('--hermitage','--mouse','--reload','--slow'))
        Invoke-TatakaVerification 'channel' ($base + @('--outlet','--touch','--tactics'))
        Invoke-TatakaVerification 'crossing' ($base + @('--journey','--mouse','--slow','--hd'))
        Invoke-TatakaVerification 'gate' ($base + @('--journey','--touch','--tactics','--wide'))
        Invoke-TatakaVerification 'entrances' ($base + @('--entrances','--keys','--slow'))
        Invoke-TatakaVerification 'entrances-run' ($base + @('--entrances','--keys','--tactics'))
        Invoke-TatakaVerification 'entrances-pad' ($base + @('--entrances','--touch','--tactics','--wide'))
        Invoke-TatakaVerification 'garden' ($base + @('--banner','--keys','--sixty'))
        Invoke-TatakaVerification 'garden-skip' ($base + @('--banner','--touch','--tactics'))
        Invoke-TatakaVerification 'thunder' ($base + @('--hall','--touch','--wide','--tactics','--slow'))
        Invoke-TatakaVerification 'bow' ($base + @('--hall','--mouse','--sixty','--hd'))
        Invoke-TatakaVerification 'lamps-main' ($base + @('--lights','--keys','--slow'))
        Invoke-TatakaVerification 'lamps-market' ($base + @('--lights','--touch','--tactics','--reload'))
        Invoke-TatakaVerification 'lamps-skip' ($base + @('--lights','--touch','--quick','--skip'))
        Invoke-TatakaVerification 'lamps-legacy' ($base + @('--lights','--mouse','--legacy'))
        Invoke-TatakaVerification 'lamps-guard' ($base + @('--lights','--keys','--quick','--pass-guard','--slow'))
        Invoke-TatakaVerification 'lamps-stalls' ($base + @('--lights','--touch','--quick','--pass-guard','--tactics'))
        Invoke-TatakaVerification 'stone-keys' ($base + @('--stone-check','--keys'))
        Invoke-TatakaVerification 'stone-touch' ($base + @('--stone-check','--touch'))
        Invoke-TatakaVerification 'goals' ($base + @('--goals','--touch','--slow'))
        Invoke-TatakaVerification 'warnings' ($base + @('--patient','--keys','--reload'))
        Invoke-TatakaVerification 'home' ($base + @('--homeward','--keys'))
        Invoke-TatakaVerification 'home-choice' ($base + @('--homeward','--touch','--tactics','--wide'))
        Invoke-TatakaVerification 'home-taps' ($base + @('--homeward','--touch','--taps'))
        Invoke-TatakaVerification 'home-buttons' ($base + @('--homeward','--touch','--taps','--tactics','--slow'))
        Invoke-TatakaVerification 'home-resume' ($base + @('--homeward','--mouse','--reload','--slow'))
    }
} finally {
    $env:APPDATA = $previousAppData
}
