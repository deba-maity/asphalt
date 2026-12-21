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
    $base = @('--quit-after','32000','--single-threaded-scene','--fixed-fps','30','--script',
              (Join-Path $PSScriptRoot 'check.gd'),'--','--mithila-preview','--label=tataka')
    Invoke-TatakaVerification 'guided' ($base + @('--keys'))
    if ($Suite) {
        Invoke-TatakaVerification 'touch' ($base + @('--touch','--tactics'))
        Invoke-TatakaVerification 'resume' ($base + @('--mouse','--reload','--legacy','--wide','--hd'))
        Invoke-TatakaVerification 'slow' ($base + @('--slow'))
        Invoke-TatakaVerification 'skip' ($base + @('--skip','--touch'))
    }
} finally {
    $env:APPDATA = $previousAppData
}
