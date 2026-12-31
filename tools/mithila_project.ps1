# A Hindi volume contains the archived walk as well as the current route.
# Select the same takes as the English Ogg filter, retaining the originals
# for authoring. Every retained take keeps its encoded bytes and mouth data.
function Write-MithilaRoadSpeech([string]$SourceDir, [string]$TargetDir, [hashtable]$Takes) {
    $rows = [IO.File]::ReadAllText((Join-Path $SourceDir 'road-hi.json')) | ConvertFrom-Json
    $data = [IO.File]::ReadAllBytes((Join-Path $SourceDir 'road-hi.voice'))
    $index = [ordered]@{}
    $bank = New-Object System.IO.MemoryStream
    try {
        foreach ($entry in $rows.PSObject.Properties) {
            $id = $entry.Name
            if ($id.StartsWith('promise') -and !$Takes.ContainsKey($id)) { continue }
            $row = $entry.Value
            $offset = $bank.Position
            $bank.Write($data, $row.offset, $row.length)
            $row.offset = $offset
            $index[$id] = $row
        }
        foreach ($id in $Takes.Keys) {
            if (!$index.Contains($id)) { throw "No Hindi take for $id" }
        }
        [IO.File]::WriteAllBytes((Join-Path $TargetDir 'road-hi.voice'), $bank.ToArray())
        [IO.File]::WriteAllText((Join-Path $TargetDir 'road-hi.json'), ($index | ConvertTo-Json -Depth 8 -Compress))
    } finally { $bank.Dispose() }
}

# Author the native scenes once per source revision. Export, verification
# and play caches share the same immutable generation through hard links.
function Install-MithilaCompany([string]$Engine, [string]$Project, [switch]$Browser) {
    $work = Join-Path $PSScriptRoot 'cache/campaign-cast'
    [IO.Directory]::CreateDirectory($work) | Out-Null
    $lock = $null
    while (!$lock) {
        try { $lock = [IO.File]::Open((Join-Path $work 'build.lock'),'OpenOrCreate','ReadWrite','None') }
        catch [IO.IOException] { Start-Sleep -Seconds 2 }
    }
    try {
        $python = Join-Path $work 'venv/Scripts/python.exe'
        if (!(Test-Path -LiteralPath $python)) {
            $python = Join-Path $PSScriptRoot 'cache/ramayana-voiceenv/Scripts/python.exe'
        }
        if (!(Test-Path -LiteralPath $python)) {
            Assert-BuildPython
            $python = (Get-Command python).Source
        }
        & $python -B -c 'import importlib.util, sys; sys.exit(0 if sys.version_info >= (3, 11) and importlib.util.find_spec(''numpy'') and __import__(''numpy'').__version__.startswith(''2.'') else 1)'
        if ($LASTEXITCODE) {
            Assert-BuildPython
            $envDir = Join-Path $work 'venv'
            & python -m venv $envDir
            if ($LASTEXITCODE) { throw 'Could not create the local character build environment.' }
            $python = Join-Path $envDir 'Scripts/python.exe'
            & $python -m pip install --only-binary=:all: 'numpy>=2,<3' | Out-Host
            if ($LASTEXITCODE) { throw 'The character generator requires NumPy 2.' }
        }
        if ($Browser) {
            # Python 3.14 has Zstandard built in. Earlier versions use the
            # wheel only inside the character build environment.
            & $python -B -c 'import importlib.util, sys; sys.exit(0 if sys.version_info >= (3,14) or importlib.util.find_spec(''zstandard'') else 1)'
            if ($LASTEXITCODE) {
                Assert-BuildPython
                $envDir = Join-Path $work 'venv'
                $python = Join-Path $envDir 'Scripts/python.exe'
                if (!(Test-Path -LiteralPath $python)) {
                    & python -m venv $envDir
                    if ($LASTEXITCODE) { throw 'Could not create the character build environment.' }
                }
                & $python -m pip install --only-binary=:all: 'numpy>=2,<3' 'zstandard>=0.23,<1' | Out-Host
                if ($LASTEXITCODE) { throw 'The browser packer requires Zstandard.' }
            }
            & $python -B (Join-Path $PSScriptRoot 'mithila/company/browser.py') --engine $Engine | Out-Host
        } else {
            & $python -B (Join-Path $PSScriptRoot 'mithila/company/prepare.py') --engine $Engine --project $Project | Out-Host
        }
        if ($LASTEXITCODE) { throw 'Character preparation did not complete. The next run will resume the build.' }
    } finally { $lock.Dispose() }
}

# Stage the campaign chapters with their normal game entry points.
function Initialize-MithilaProject([string]$Engine, [string]$Cache = (Join-Path $PSScriptRoot 'cache/mithila-player'), [switch]$SkipImport, [switch]$StreamTextures, [switch]$SeparateCast) {
    $source = (Resolve-Path -LiteralPath (Join-Path $script:RepoRoot 'ramayana')).Path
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
        # The offline motion tools still reference earlier takes. Ship only
        # the spoken lines used by the current walk and the wedding film.
        $dialogue = Get-Content -Encoding UTF8 -Raw -LiteralPath (Join-Path $source 'voices/procession.json') | ConvertFrom-Json
        $scriptLines = [ordered]@{}
        $takes = @{}
        foreach ($scene in 'gates','threshold','city','palace','pool','blue','assembly','return','evening','father','escort','household','vow') {
            $lines = $dialogue.$scene
            if ($scene -eq 'palace') { $lines = ,$lines[0] }
            $scriptLines[$scene]=$lines
            foreach ($line in $lines) { $takes[$line[2]]=$true }
        }
        $files = @(
            foreach ($folder in 'mithila/space','credits') {
                Get-ChildItem -LiteralPath (Join-Path $source $folder) -File -Recurse |
                    Where-Object { $_.Name -notmatch '^(?:shadow-)?(?:rama-(?:marriage|river|palace|mithila-head|painted-face|hair-pigment|ochre-dhoti|teal-wrap)|road-rama-body|sita-bridal|janaka-royal)\.' }
            }
            foreach ($name in (Get-Content -LiteralPath (Join-Path $PSScriptRoot 'mithila/preview-files.txt'))) {
                $path = Join-Path $source $name
                Get-Item -LiteralPath $path
                foreach ($suffix in '.import','.uid') {
                    if (Test-Path -LiteralPath ($path+$suffix)) { Get-Item -LiteralPath ($path+$suffix) }
                }
            }
            Get-ChildItem -LiteralPath (Join-Path $source 'voices') -File |
                Where-Object { $_.Name -match '^((?:kosala|dandaka|borrowed)[-.]|procession\.json$|quarters\.json$|road-|janaka-|thunder-|wedding-|performances\.json$)' -or $takes.ContainsKey(($_.Name -split '\.')[0]) }
            Get-ChildItem -LiteralPath (Join-Path $source 'audio') -File |
                Where-Object { $_.Name -match '^(empty-throne|kosala-[a-z-]+|promise-(?:arrival|breeze|chirp[0-3]|current|outflow|tumble|flight|peg|straw|timbers|fire|garden|lights|kindle)|river-road|stone-step|leaf-step|loose|bow-creak|bow-thunder|gold-between-trees)\.' }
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
        # Invalidate both members together on changes to audio, metadata or route.
        $roadStamp = 'speech1-' + (($takes.Keys | Sort-Object) -join ',')
        foreach ($name in 'road-hi.json','road-hi.voice') {
            $roadStamp += '-' + (Get-FileHash -LiteralPath (Join-Path $source "voices/$name") -Algorithm SHA256).Hash
        }
        $writeRoad = $false
        foreach ($file in $files) {
            $relative = $file.FullName.Substring($source.Length+1)
            # The streamed browser build reads the packed expression scenes directly.
            # Keep full native morphs in the Windows and comparison projects only.
            if ($StreamTextures -and $file.Name -match '^(?:road-rama(?:-v2)?-head|(?:lakshmana|sita(?:-v2)?|vishvamitra|janaka|dasharatha|bharata|kaikeyi|ketu|malini)-portrait)\.glb(?:\.import)?$') { continue }
            # Keep the original Rama source files available for offline checks.
            # Neither live build needs a second copy of his body or portrait.
            if ($file.Name -match '^(?:(?:shadow-)?promise-rama\.(?:glb|res)|road-rama-(?:head\.glb|face\.webp|expressions\.scn))(?:\.import)?$') { continue }
            # Both Sita costumes have matching shadow meshes. Preserve the
            # source versions on disk but exclude them from the export.
            if ($file.Name -match '^(?:(?:shadow-)?promise-(?:bride|videha)\.(?:glb|res)|sita-(?:portrait\.glb|pigment\.webp|expressions\.scn))(?:\.import)?$') { continue }
            # Current performers use expressive heads, Videha/bridal Sita
            # and the retargeted younger prince. Leave retired versions and
            # their individual texture sets in the source art collection.
            if ($relative -match '^actors[\\/](?:[a-z]+-head\.glb|(?:sita-)?skin(?:-normal)?\.webp)(?:\.import)?$') { continue }
            if ($file.Name -match '^(?:promise-(?:sita|bharata)\.glb(?:\.import)?|shadow-promise-(?:sita|bharata)\.res)$') { continue }
            $target = Join-Path $project $relative
            $digest = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
            if ($file.Name -eq 'procession.json') { $digest = 'routes1-' + $digest }
            $roadSpeech = $file.Name -in 'road-hi.json','road-hi.voice'
            if ($roadSpeech) { $digest = $roadStamp }
            # The V2 face painterly detail uses the same lossless mip chain
            # as the character review. Refresh the two fabric settings that
            # older streamed staging caches kept in their original format.
            $forWeb = $StreamTextures -and !$SeparateCast -and $relative -match '\.webp\.import$' -and $relative -notmatch 'title\.webp|normal\.webp|sita-v2-pigment\.webp'
            if ($forWeb) {
                $revision = if ($file.Name -in 'sita-sari.webp.import','chapter-woven-selvage.webp.import') {'web2-'} else {'web1-'}
                $digest = $revision + $digest
            }
            $current[$relative]=$digest
            if ($prior[$relative] -eq $digest -and (Test-Path -LiteralPath $target -PathType Leaf)) { continue }
            [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target)) | Out-Null
            if ($roadSpeech) {
                $writeRoad = $true
            } elseif ($file.Name -eq 'procession.json') {
                [IO.File]::WriteAllText($target,($scriptLines | ConvertTo-Json -Depth 6 -Compress))
            } elseif ($forWeb) {
                # Keep native pixel dimensions and mip chains. Use the WebP importer
                # on the staging copy so Windows and editor assets stay lossless.
                $quality = if ($relative -match 'face|skin|hair|brocade|silk|goldwork') {'0.955'} else {'0.89'}
                $text = [IO.File]::ReadAllText($file.FullName)
                $text = $text -replace 'compress/mode=\d+', 'compress/mode=1'
                $text = $text -replace 'compress/lossy_quality=[.0-9]+', ('compress/lossy_quality='+$quality)
                $text = $text -replace 'detect_3d/compress_to=\d+', 'detect_3d/compress_to=0'
                [IO.File]::WriteAllText($target,$text)
            } else {
                [IO.File]::Copy($file.FullName,$target,$true)
            }
            $changed=$true
        }
        if ($writeRoad) {
            Write-MithilaRoadSpeech (Join-Path $source 'voices') (Join-Path $project 'voices') $takes
        }
        # Generate into this project's own cache. Register the GLBs in the
        # same manifest as the other assets so a failed import can resume.
        $python = Join-Path $PSScriptRoot 'cache/ramayana-voiceenv/Scripts/python.exe'
        if (!(Test-Path -LiteralPath $python)) {
            Assert-BuildPython
            $python = (Get-Command python).Source
        }
        & $python -B (Join-Path $PSScriptRoot 'mithila/scenery/build.py') $project
        if ($LASTEXITCODE) { throw 'Could not prepare the campaign scenery.' }
        $scenery = Get-Content -LiteralPath (Join-Path $cache 'scenery.json') -Raw | ConvertFrom-Json
        foreach ($model in $scenery.models.PSObject.Properties) {
            $relative = "mithila/space/scenery/$($model.Name).glb"
            $digest = $model.Value + '-' + $scenery.import
            $current[$relative] = $digest
            if ($prior[$relative] -ne $digest) { $changed=$true }
            if (!$changed) {
                # The source may be intact after a partial cache cleanup.
                # Godot writes this remap only once the scene is imported.
                $remap = [IO.File]::ReadAllText((Join-Path $project "$relative.import"))
                if ($remap -notmatch '(?m)^path="res://(\.godot/imported/[^"]+\.scn)"' -or
                    !(Test-Path -LiteralPath (Join-Path $project $Matches[1]) -PathType Leaf)) {
                    $changed=$true
                }
            }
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
        if ($SeparateCast) {
            # The streaming page gets a compressed, individually releasable
            # scene per role. Never add the full native cast to index.pck.
            foreach ($folder in 'models','group') {
                $location = Join-Path $project "mithila/space/company/$folder"
                if ((Test-Path -LiteralPath $location) -and (Get-ChildItem -LiteralPath $location -Filter '*.scn' -File)) {
                    throw 'This stage contains native characters. Choose a separate browser cache.'
                }
            }
        } else {
            Install-MithilaCompany $Engine $project
        }
        $revision = Join-Path $cache 'cast-changed'
        if (Test-Path -LiteralPath $revision) { $changed = $true }
        if ($changed -and !$SkipImport) {
            Import-RamayanaProject $Engine $project 'mithila-player' | Out-Host
            $stamp = @{engine=$script:EnginePin.version;files=$current} | ConvertTo-Json -Depth 3
            [IO.File]::WriteAllText(($manifest+'.new'),$stamp)
            if ([IO.File]::Exists($manifest)) { [IO.File]::Replace(($manifest+'.new'),$manifest,($manifest+'.bak')) }
            else { [IO.File]::Move(($manifest+'.new'),$manifest) }
            if (Test-Path -LiteralPath $revision) { Remove-Item -LiteralPath $revision }
        }
        return $project
    } finally { $lock.Dispose() }
}
