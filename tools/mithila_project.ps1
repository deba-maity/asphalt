# Build a source-faithful cache containing the Chapter I assets and their normal game entry points.
function Initialize-MithilaProject([string]$Engine) {
    $source = (Resolve-Path -LiteralPath (Join-Path $script:RepoRoot 'ramayana')).Path
    $cache = Join-Path $PSScriptRoot 'cache/mithila-player'
    $project = [IO.Path]::GetFullPath((Join-Path $cache 'project'))
    [IO.Directory]::CreateDirectory($project) | Out-Null
    $lockPath = Join-Path $cache 'prepare.lock'
    $lock = $null
    for ($attempt=0; $attempt -lt 180 -and !$lock; $attempt++) {
        try { $lock = [IO.File]::Open($lockPath,'OpenOrCreate','ReadWrite','None') }
        catch [IO.IOException] { Start-Sleep -Seconds 1 }
    }
    if (!$lock) { throw 'Another Mithila import is still running.' }
    try {
        $files = @(
            foreach ($folder in 'mithila','credits') {
                Get-ChildItem -LiteralPath (Join-Path $source $folder) -File -Recurse
            }
            foreach ($name in 'project.godot','main.tscn','lift.tscn','art/Cinzel.ttf','art/bow-and-bough.svg',
                'sets/film-depth.gdshader','scripts/director.gd','scripts/hud.gd','scripts/story.gd',
                'scripts/profile.gd','scripts/soundtrack.gd','scripts/display_budget.gd','scripts/chapter_frame_clock.gd',
                'scripts/resource_queue.gd','scripts/stage_manifest.gd','scripts/sight.gd','qa/input_state.gd',
                'qa/journey.gd','qa/forest_profile.gd','qa/chapter_power_profile.gd') {
                $path = Join-Path $source $name
                Get-Item -LiteralPath $path
                foreach ($suffix in '.import','.uid') {
                    if (Test-Path -LiteralPath ($path+$suffix)) { Get-Item -LiteralPath ($path+$suffix) }
                }
            }
            Get-ChildItem -LiteralPath (Join-Path $source 'voices') -File |
                Where-Object { $_.Name -match '^(road-|janaka-|thunder-|wedding-|performances\.json$)' }
            Get-ChildItem -LiteralPath (Join-Path $source 'audio') -File |
                Where-Object { $_.Name -match '^(river-road|stone-step|leaf-step|bow-creak|bow-thunder|gold-between-trees)\.' }
        )
        $manifest = Join-Path $cache 'import.json'
        $prior = @{}
        if (Test-Path -LiteralPath $manifest) {
            $old = Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json
            if ($old.engine -eq $script:EnginePin.version) {
                foreach ($item in $old.files.PSObject.Properties) { $prior[$item.Name]=$item.Value }
            }
        }
        $current = [ordered]@{}
        $changed = !(Test-Path -LiteralPath (Join-Path $project '.godot/imported'))
        foreach ($file in $files) {
            $relative = $file.FullName.Substring($source.Length+1)
            $target = Join-Path $project $relative
            $digest = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
            $current[$relative]=$digest
            if ($prior[$relative] -eq $digest -and (Test-Path -LiteralPath $target -PathType Leaf)) { continue }
            [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target)) | Out-Null
            [IO.File]::Copy($file.FullName,$target,$true)
            $changed=$true
        }
        foreach ($name in $prior.Keys) {
            if ($current.Contains($name)) { continue }
            $oldFile=[IO.Path]::GetFullPath((Join-Path $project $name))
            if (!$oldFile.StartsWith($project+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)) {
                throw 'Invalid path in the Mithila cache manifest.'
            }
            if (Test-Path -LiteralPath $oldFile -PathType Leaf) { Remove-Item -LiteralPath $oldFile }
            $changed=$true
        }
        if ($changed) {
            Invoke-Godot $Engine @('--headless','--audio-driver','Dummy','--path',$project,'--editor','--import','--quit') (Join-Path $PSScriptRoot 'logs/mithila-player-import.log') | Out-Host
            $stamp = @{engine=$script:EnginePin.version;files=$current} | ConvertTo-Json -Depth 3
            [IO.File]::WriteAllText(($manifest+'.new'),$stamp)
            if ([IO.File]::Exists($manifest)) { [IO.File]::Replace(($manifest+'.new'),$manifest,($manifest+'.bak')) }
            else { [IO.File]::Move(($manifest+'.new'),$manifest) }
        }
        return $project
    } finally { $lock.Dispose() }
}
