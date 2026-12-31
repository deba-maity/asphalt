# Browser delivery for the ten chapters

The campaign uses one Godot Web runtime. The chapter chooser fetches the selected checkpoint after Play. The public [GitHub Pages build](https://deba-maity.github.io/asphalt/ramayana/) has a separate release history. Pushing the campaign branch leaves that site unchanged.

## What loads

- The chooser reads the save hint and an index of compressed downloads. The engine restores the authoritative save and can correct a stale hint.
- The first forest walk and the first defence in Ayodhya have smaller initial asset lists. The rest of each area arrives as the player approaches it. Other places request their own scenery, outfits, characters and dialogue. Replay adds lines from the actual journal.
- When the player keeps downloads, the game can use two spare network slots during graphics preparation to cache compressed blocks from that checkpoint. It still loads large character scenes one at a time. Data Saver, cellular and 2G connections skip the extra requests during startup. A changed checkpoint cancels queued work.
- Dialogue includes both Hindi and English. A language switch takes effect on the next line. The packer preserves the recorded audio bytes and timing tables.
- On a suitable connection, the loader may fetch one small shared file for the next stop in the same chapter. **Data Saver** disables that look-ahead and limits concurrency. It leaves character detail, motion and textures intact. The game retains its existing display settings.
- **Keep downloads** controls the compressed file cache. Each block is verified before use. A storage failure falls back to the network. When storage is unavailable, up to 8 MB of repeated compressed blocks can be reused during the current request. Progress saves are separate.
- Characters are loaded into Godot individually. The browser passes the same memory to a worker and then to the temporary filesystem. After loading the scene the game unlinks the temporary file. Obsolete characters, loose costumes and voice packs can be released between locations. Mounted Godot resource packs and the WebAssembly heap can remain allocated, so a long playthrough still needs memory testing.
- Characters can share a colour or normal map when the embedded pixels, image format, dimensions and mipmaps match. A build-time scan writes a texture index tied to the character files. The game uses weak references so the index doesn't keep departed characters' textures alive. Materials, expressions and skeletons remain independent.

## Building locally

From the repository root with the pinned Godot version and Web templates, install the pinned browser dependencies and run the campaign exporter. The isolated example below leaves other local exports intact. The Web build includes the [fflate](https://github.com/101arrowz/fflate) gzip decoder and its MIT licence with the engine. WebKit uses this fallback to read the same compressed blocks.

```powershell
npm ci --prefix tools/qa
& .\tools\mithila\promise\web.ps1 -Campaign -LocalStage 'campaign-review'
```

The files intended for a static host are listed in `tools/cache/campaign-review/manifest.json`, relative to its `stream/` directory. Use HTTPS or a loopback server. Leave the binary pack files intact. The loader verifies the compressed bytes and decompresses the payload itself.

## Preparing graphics

The browser begins compiling the selected scene's shaders during loading. It checks completion through [the WebGL parallel compilation extension](https://developer.mozilla.org/en-US/docs/Web/API/KHR_parallel_shader_compile) where available. Only an exact vertex and fragment source pair on the same WebGL context can be reused. The original Godot path handles new shaders and unsupported contexts.

`tools/mithila/promise/campaign-programs.json.gz` contains the source dictionary and per-checkpoint lists. A change to the engine or shader inputs invalidates this dictionary. The exporter can still prepare its opening scenes. To refresh the full dictionary, serve the exported `stream` directory on loopback and run the following commands from the repository root. Change the port if needed.

```powershell
node tools/mithila/promise/test_arrivals.cjs http://127.0.0.1:30631/ campaign-recordings --record --resume
python tools/mithila/promise/recorded_programs.py tools/cache/campaign-review tools/cache/campaign-recordings
& .\tools\mithila\promise\web.ps1 -Campaign -LocalStage 'campaign-review'
```

Each recording uses an isolated save. The recorder checks the page revision and the requested scene, then collects the shader sources used through the first 6.5 seconds after the opening camera appears. Driver binaries, saves and screenshots stay out of the source dictionary.

## Local measurements on 31 December 2026

The campaign export occupies 1.92 GB across all ten chapters. The Mithila opening estimates 154 MB for a fresh player keeping downloads. All 155 playable entry points opened during recording, including the repaired homecoming street. Direct entry checks do not exercise every objective or a continuous playthrough.

The following measurements use 1366 × 768 headless Chromium on an Intel Iris Xe laptop, loopback delivery, fresh browser contexts, Data Saver enabled and persistent downloads off. Each cell gives seconds from chapter selection to the first camera or seconds in the longest browser main-thread task. The first run had graphics preparation for selected openings. The final build uses the full dictionary, extra compression and texture sharing. Driver caches and machine load can affect timings.

| Checkpoint | Initial wait | Final wait | Initial longest task | Final longest task |
| --- | ---: | ---: | ---: | ---: |
| Thunder | 123.04 | 52.90 | 84.68 | 1.16 |
| Bow trial | 78.31 | 13.77 | 65.09 | 0.99 |
| Homeward | 60.45 | 21.81 | 46.98 | 1.57 |
| Homecoming street, with crowd files | 48.73 | 28.08 | 9.77 | 2.99 |
| Tataka forest | 11.93 | 12.22 | 1.36 | 1.53 |

The forest result was slightly slower. In a separate test with four reported CPU cores and 2× CPU throttling, holding W moved Rama 7.37 game units and pause and resume worked. The browser delivered about 9 frames per second during walking. This profile retains the host GPU and memory. Test the release on physical devices before publishing.

## Checking fidelity

The scene packer removes the Godot compression wrapper, accounts for the container header, and works on the original integers and floating-point bit patterns. It stores repeated buffers once and encodes differences between each expression and the neutral mesh. The decoder reverses these operations. To check every scene against the unfiltered Godot scene payload, run the following checks after export.

```powershell
node tools/mithila/company/check_browser.cjs
node tools/mithila/company/check_browser.cjs --worker
node tools/mithila/company/check_browser.cjs --worker --webkit
node tools/mithila/promise/test_stream.cjs
node tools/mithila/promise/test_graphics.cjs
python tools/mithila/cast/check_packages.py --campaign --local-stage tools/cache/campaign-review
```

Browser checks use the Playwright installation in `tools/qa`. Compare runtime measurements on the same machine and build with an isolated save. A successful digest check verifies scene data. Responsiveness, pose quality and device compatibility need separate checks.

To check live texture sharing, use the project directory generated by the same campaign export. This test compares the original and replacement pixel buffers, checks every mip level and confirms that releasing the last owner frees the texture.

```powershell
. ./tools/common.ps1
$engine = Resolve-Godot
$project = (Resolve-Path 'tools/cache/campaign-review/project').Path
$test = (Resolve-Path 'tools/mithila/company/check_textures.gd').Path
$cast = (Resolve-Path 'tools/cache/campaign-cast').Path
& $engine --headless --audio-driver Dummy --path $project --script $test -- $cast
```
