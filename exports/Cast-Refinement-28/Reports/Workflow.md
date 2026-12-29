# Review-only modelling and capture
Continue with the current GLBs in this folder. Keep prior model sources, the existing game and earlier Cast-28 exports separate. Run from the ramayana repository root in PowerShell using its existing Python and Godot. Do not open a visible window.

The Git checkpoint contains the studio sources, inputs, credits and review history. The rendered library, imported Godot cache, Python environment and older All-Cast-28 baseline stay local. A fresh checkout needs those local prerequisites to reproduce the full review. Preserve the baseline used by review.py for comparisons. Build the four principal models with Source/Principals/make.py. The other entries use Source/build.py.

```powershell
$job = "exports/Cast-Refinement-28"
$source = "$job/Source"
$cache = "tools/cache/cast-review28"
$py = "tools/cache/ramayana-voiceenv/Scripts/python.exe"
. ./tools/common.ps1
$godot = (Resolve-Godot).Replace("_console.exe",".exe")
$roles = @("Kaikeyi","Shabari")
& $py -B "$source/build.py" @roles
New-Item -ItemType Directory -Path "$cache/Stage" -Force | Out-Null
Copy-Item -Path "$source/Stage/*" -Destination "$cache/Stage" -Recurse -Force
& $py -B "$source/views.py"
$env:RETAKE = "1"
& $py -B "$source/capture.py" $godot @roles
& $py -B "$source/review.py"
```

The viewer launches on a hidden desktop, renders the real models and saves its own viewport. Each capture has a separate shot list. A mutex serialises access to the viewport. Finish each model before launching its checks. Use the three PNG files per role in Gallery for judging the current design. Review the model as it appears close up and in profile, include the hands, and verify the full figure. Inspect complete resolution for all 9+ candidates. Captures affected by common shader or camera changes need refreshing too.

Source/Departments.json gives the 201 models in work groups. Source/review.py creates Reports/Review.csv and Reports/Evening.json. It can import new visual reviews with --entries followed by a UTF-8 JSON file path. Each review in the outer array is an array of model name, three numeric scores as an array, best view number from 1 to 3, a short critique, and a boolean for finished. Only sign off after visual inspection. A change in a GLB or PNG invalidates that review. Critique.jsonl retains the history. Re-run review.py before the evening selection, then inspect any candidates visually again. No integration or campaign changes. Work on local copies only.

The assets and their credits are under the same terms as the prior local library. Additional geometry, poses, materials and shaders in this review are made for the cast. The local gallery is a studio preview. The Play build under All-Cast-28 predates this work.

## Evening evidence

Use the variables from the first block. Finish all visual entries and refresh the Stage cache first. Run the checks in an independent PowerShell session so the proof flags stay out of subsequent capture commands. The proof directory and its sibling log share a base name. The dated folder holds four records locally. A repeat run with different records leaves the first folder untouched.

```powershell
$id = [DateTimeOffset]::UtcNow.ToOffset([TimeSpan]::FromMinutes(330)).ToString("yyyyMMdd-HHmmss")
$env:OUTPUT = Join-Path (Resolve-Path $cache).Path "proof-$id"
$env:CAST_CAPTURE_LOG = $env:OUTPUT + ".log"
$env:LIMIT = "1250000"
$env:USE_LIBRARY = "1"
$env:CHECK_ALL = "1"
& $py -B "$source/silent.py" $godot
if ($LASTEXITCODE) { throw "Studio check failed" }
node "$source/validate.cjs"
if ($LASTEXITCODE) { throw "Validation failed" }
foreach ($task in "review", "audit", "selection") {
    & $py -B "$source/$task.py"
    if ($LASTEXITCODE) { throw "$task failed" }
}
& $py -B "$source/archive_review.py" $env:OUTPUT
if ($LASTEXITCODE) { throw "Archive check failed" }
```

The local index offers three views and a GLB link per passing model. The dated ZIP contains the offline page and one current PNG per passing entry. Keep the entire ZIP together when sharing it. A fresh checkout excludes the generated models, images, dated snapshots and ZIP files.
