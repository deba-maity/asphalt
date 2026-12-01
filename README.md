# NIGHTSHIFT

Racing, time trials and pursuit across four districts, on the `nightshift` branch of `deba-maity/asphalt`. Current source: **1.1.0-rc.1**.

[Play Nightshift in a browser](https://deba-maity.github.io/asphalt/nightshift/)

Choose **Hit the Streets → Sprint** to open a four-second street-meet film introducing Mira, Vega and Hana. Choose **Choose co-driver** to cut straight to the three seats. Select a co-driver and choose **Ride with** her, or choose **Skip · Ride solo**. Pick a district and vehicle, then **Deploy**. Hold **W** or **Up** to accelerate and steer with **A/D** or **Left/Right**. Follow the green arrows through the numbered gates. The corner display calls bends earlier at higher speeds. An amber braking cue marks the turn on the minimap. On the district screen, choose **Via shortcuts** to have the minimap and next marker lead you onto each optional cut. Lit arches follow the deck of the selected shortcut, and the green line continues past the junction to show the exit direction. A merge cue shows which way to turn back onto the main road and when to brake. Staying on the main road restores the regular gate guidance. Cross the checkered stripe in the direction of travel to finish a lap. Sprint takes one lap. Race offers one to five laps on the route screen, with three selected initially. Choosing a motorcycle puts five other riders on the grid. With a co-driver selected, the solo grid film plays before the countdown. Use **Skip intro**, **Space**, **Enter**, **Escape** or the controller confirm button to go straight to the grid. Reduced camera motion opens the cast selection directly. **Replay meet** plays the opening on demand. Solo races stay open after rivals finish. The results show your place, gap to the winner and three sector times for each lap. On a rematch, crossing a sector gate shows the time you gained or lost against your best completed run on that district, with the same mode, lap count and difficulty. Pause offers **Return to last gate** and **Restart run**.

In a solo Sprint or Race, your co-driver speaks at the meet and reacts to your finish. A win earns an invitation from the co-driver running last when you take the flag. All five rival crews have a distinct co-driver. Accept it on the results screen to run the rematch with her. **Settings → Game audio** controls the voices. Captions are also shown.

**Sundown Pass** mixes paved roads with two long gravel sections. The route card shows the gravel share of the main circuit. Enduro bikes and rally cars keep more grip on gravel. In multi-lap races, the garage shows how many five-second refuelling stops the chosen vehicle will need. Vega can stretch each tank by one lap. When driving with a co-driver and a stop is due, the garage offers a pit-lane kiss scene. **Skip scene** closes it while the crew finishes refuelling.

### Pick a circuit

| District | Main lap | Longest straight | Driving line |
| --- | ---: | ---: | --- |
| Neon Meridian | 5.60 km | 770 m | Launch down Northline Expressway under the light gallery. Brake for downtown and link the West End esses on the return. |
| Azure Run | 5.73 km | 550 m | Sweep around the cape, cross the inlet under the North Bay cable pylons and carry speed along the lighthouse road. |
| Ironpoint | 6.06 km | 1,170 m | Thread the square customs-yard corners before opening the throttle underneath three ship-to-shore cranes. |
| Sundown Pass | 7.16 km | 1,320 m | Use the paved salt flat for top speed, then pick a line through the gravel switchbacks and the Red Needle sandstone arch. |

Distances come from the driven centreline. Straight lengths are rounded to the nearest ten metres. On the route cards, ≈ is an estimated event time based on Apex GT runs. Switch between **Main circuit** and **Via shortcuts** on the district screen to preview the line and distance. In the race, the arrow shows the next turn and the name above it identifies the street or shortcut. An amber call gives an entry speed when you need to brake. The striped paint marks the inside of a bend. Each revised circuit has its own lap records and ghosts. Older challenge links still open the same car and district and identify the previous layout.

In **Police Escape**, follow the gates to extraction. The heat display shows the nearest unit ahead or behind you. Patrols follow the main road, so taking a shortcut or accelerating away after a sideswipe can open a gap. Hold a lead of 90 metres over every patrol for six seconds to lose one heat level. The breakaway countdown appears in the heat display. A stopped car under sustained contact can be busted.

Complete a **Time Trial** to record a pace ghost for that district. On the next run, the violet outline follows your recorded line and the timer compares matching gates. The ghost and your best time live in the current browser. The ghost can be switched off in Settings.

## Get the source and start Nightshift

Install Git and Node.js 22 or newer. In PowerShell, open the folder where you want to keep the game. For a first checkout, run:

```powershell
git clone --single-branch --branch nightshift https://github.com/deba-maity/asphalt.git nightshift
Set-Location .\nightshift
npm ci
npm run dev
```

Open [Nightshift on your PC](http://localhost:5173) after the terminal prints the address. Keep the terminal running while you play. Press Ctrl+C there to stop the server.

### Pull the latest version

Open PowerShell in the existing **nightshift** folder (the one containing `package.json`), including if you used a Git worktree. Stop any running server in that terminal, then run:

```powershell
git branch --show-current
git pull --ff-only origin nightshift
npm ci
npm run dev
```

The first command should print `nightshift`. For later launches from that folder, `npm run dev` starts the game. Git and npm are only needed for the local version. The public play link above opens directly.

[Revision details, isolated asset comparisons and evidence](docs/revision-1.1.md)

## What changed

- Buses and sedans use separate cross streets. Gold chevrons mark playable shortcuts. On the minimap, a short solid bridge span crosses the broken lower line wherever the two driving routes pass at different heights. Racers make contact at the bodywork, and street traffic brakes behind slower vehicles.
- Sprint is a one-lap race against rivals; Free Drive leaves the route open for practice. These replace two menu entries whose advertised chase roles were not implemented. Race, Time Trial and Police Escape remain available.
- The ten road cars include a concept GT, a touring coupe, a drag car, a rally hatchback and several distinct supercars. The motorcycle garage includes faired, naked, cruiser, enduro, café racer, chopper and adventure models. Close meshes carry moving wheels and steering. Lightweight distance models serve the surrounding traffic.
- Motorcycles have rebuilt forks, better proportioned riders, hands attached to the steering bars, and responsive lean/tuck. Car bodies use damped suspension pitch and roll while the wheels remain grounded.
- Driving uses fixed 60 Hz simulation, interpolated moving bodies, analog steering, travel-vector drift and gradual grip recovery. A damped chase camera responds to speed; Reduced camera motion removes shake and field-of-view changes.
- Tire marks and particles use fixed storage and a small number of draw calls. Traffic follows the sampled road with continuous lane position and heading. Collision responses remove inward momentum; LAN cars turn along the shortest angle.
- Menus settle instead of continuously rendering the garage. Pausing or switching apps stops the race render loop and suspends engine audio. Battery saver also disables decorative menu animations.
- The LAN relay validates and bounds messages, limits packet rates and queued data, transfers host ownership, and reports full/disconnected rooms. Rematches immediately resume position updates, and guests keep their result screen while waiting for the host. Local play binds to this machine only by default.

Battery Saver caps rendering at 30 FPS and uses the compact district layout in solo play. Neon Meridian uses a smaller set of city blocks and six civilian vehicles in this mode. Balanced and High Fidelity target 60 FPS. The renderer scales resolution with measured frame time. The showroom stops drawing when it settles, and the race pauses when the tab loses visibility.

## Controls and lower-power settings

| Input | Action |
|---|---|
| W / S | Accelerate / brake and reverse |
| A / D or arrows | Steer |
| Space / Shift | Drift / nitro |
| F / R | Gun / rocket on armed vehicles |
| Escape | Pause |

Touch controls support simultaneous steering and pedals. Use the left stick or D-pad to steer with a controller, RT to accelerate, LT to brake and reverse, and RB for nitro. Start pauses or resumes. Move through menus with the D-pad or left stick, use A to choose or cycle a setting, and B to go back. Physical gamepad acceptance has not been performed.

Fresh settings start in **Battery saver**: 30 FPS, at most 600,000 internal pixels and 600 pixels high. Balanced allows 60 FPS / 1,152,000 pixels / 900 high; High fidelity allows 60 FPS / 2,073,600 pixels / 1080 high. These are upper limits; screen size and automatic resolution reduction can lower them. Existing preferences are preserved. Lower rendering work can reduce power demand, but no laptop temperature reduction is claimed.

On the public site, **Race a friend** starts a one-lap Time Trial. After finishing any solo Time Trial, use **Copy challenge link**. Opening it shows the target time, district and vehicle. A friend can race the same setup, compare their finish time and send their own challenge back.

For LAN crews, run `npm run dev:lan` and give other players the host computer's local IP address and the same room code. The first connected driver is the host and chooses the route and mode in the crew lobby. Changing a vehicle returns to the same crew; Back leaves and disconnects. This is a casual LAN relay, not an authenticated public competitive service. A static `npm run preview` build does not include the lobby relay.

## Verification and assets

```powershell
npm run test:unit
npm run build
npx playwright install chromium --only-shell
npm run test:smoke
node scripts/visual-contracts.mjs
node scripts/grid-intro-contracts.mjs
node scripts/road-clearance.mjs
```

Browser checks use headless Chromium and SwiftShader, with no desktop window or desktop input. Their frame counts are budget checks, not native performance measurements. `node scripts/endurance.mjs 3600 LABEL` freezes runtime files, steps simulation for a real-time hour and samples software rendering at checkpoints. Results go to ignored `artifacts/`.

The Apex GT adapts the Khronos Car Concept. The extended car and bike fleet uses models by Vinish and Innerscene. The grid starter and patrol officer use Microsoft Rocketbox characters. Attribution and adaptation details are in the [game credits](public/credits.html). Original street textures, the grid film and its rebuild instructions are in the [art notes](docs/grid-art.md).

The touring asset is adapted from **BMW 1 Series M In Cycles by Mike Pan**, under **CC BY-SA 3.0**, including the adaptation. See [model attribution](public/assets/touring/LICENSE.txt) and the in-game Settings credits link. Rebuild with `python scripts/fetch-touring.py`, then run `scripts/compile-touring.py` in Blender 4.5.16 with `--background --factory-startup --disable-autoexec --python-exit-code 1`. The source download is pinned by SHA-256. The car, distance mesh and rig metadata are checked for reproducible conversion. Third-party libraries retain their own licenses.

Generated bundles, screenshots and browser profiles are excluded from Git. Removing previously tracked profiles from this branch does not rewrite repository history or delete local copies.
