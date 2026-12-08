param([switch]$NoBrowser)
$ErrorActionPreference = 'Stop'
$gameDir = Split-Path $PSScriptRoot -Parent
$gameUrl = 'http://127.0.0.1:5173/'
function Test-RaceServer {
    try {
        $response = Invoke-WebRequest -UseBasicParsing -Uri ($gameUrl + '__game') -TimeoutSec 2
        return $response.Content -eq 'lets-race-baby'
    } catch {
        return $false
    }
}
if (-not (Test-RaceServer)) {
    if (-not (Test-Path -LiteralPath (Join-Path $gameDir 'dist/index.html'))) {
        throw 'The game build is missing. Run npm run build in the nightshift folder.'
    }
    $env:PORT = '5173'
    $node = (Get-Command node.exe -ErrorAction Stop).Source
    $serverProcess = Start-Process -FilePath $node -ArgumentList 'scripts/play.mjs' -WorkingDirectory $gameDir -WindowStyle Hidden -PassThru
    $ready = $false
    for ($i = 0; $i -lt 25; $i++) {
        if (Test-RaceServer) { $ready = $true; break }
        if ($serverProcess.HasExited) { break }
        Start-Sleep -Milliseconds 200
    }
    if (-not $ready) { throw 'Could not start the game on port 5173. Check whether another local server is using that port.' }
}
if ($NoBrowser) { Write-Output $gameUrl } else { Start-Process $gameUrl }
