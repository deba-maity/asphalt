# The Bow and the Bough · laptop and Android results

The Windows executable and signed Android APK open on the same title screen. **Begin in Mithila** starts the three-chapter campaign. **Play the golden deer** starts at Sita’s sighting. **Lanka rooftop trial** starts Hanuman’s separate course. [Windows build](../exports/Ramayana/Ramayana.exe) · [Android APK](../exports/Ramayana-Android/Ramayana.apk) · [Original Ashen Vow](../exports/windows-nov30-pointer/AshenVow.exe) · [Controls and story](ramayana.md)

## Laptop frame times

Measurements on December 3, 2026 used the Lenovo ThinkPad T14s Gen 2i running Windows 11 Pro build 26300 on AC power with its Balanced plan. It has a four-core i7-1185G7, Intel Iris Xe driver 32.0.101.7085 and 31.71 GiB of RAM. A dedicated windowless Chromium shell rendered both Godot 4.7.2 Web exports on that GPU through ANGLE D3D11 at 1280 × 720. Native Windows logic and Android app checks are listed separately below.

The campaign used 26.4% less peak browser memory than the original endurance route. Its first-minute worst frame was 422.5 ms, compared with 42.77 seconds in the original opening. A 30 FPS target allows 33.3 ms per frame, and 60 FPS allows 16.7 ms. P95 is the interval that 95% of measured frames met.

| Run and measured play | Minutes observed | Median ms | P95 ms | P99 ms | Worst ms | Frames >50 ms | Peak MiB |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Ashen Vow · original route at 60 | 20.1 | 18.71 | 47.28 | 68.81 | 49,656.9 | ≥1,000 | 1,622 |
| Ramayana · forest during Normal 30 campaign | 20.5 | 33.33 | 34.09 | 35.49 | 358.1 | 25 | 1,193 |
| Ramayana · Normal 30 rooftops | 20.2 | 33.34 | 33.95 | 34.57 | 286.4 | 2 | 1,036 |

The original game ran its existing opening and combat endurance route with sun shadows enabled. Each fighter’s cape can update a 70-particle mesh through four constraint passes. The new cast carries clothing on baked skeletal tracks. Normal also removes directional shadow maps from the playable scenes. Ramayana played all three chapters with their dialogue timing, then repeated the deer fragment through Jatayu 7 more times. Its forest row uses frames during player control. In the full walkthrough the first bow handoff came at 43 seconds and Jatayu’s testimony began at 5 minutes 40 seconds with automated play. The rooftop test alternated the two routes, including a fall, a catch, a climb and a clean landing. It completed 59 trials. Memory is the working set of the complete test browser process group, including the renderer and graphics process.

| First-three-chapter run | Frames | P95 ms | Longest ms | Frames >50 ms |
| --- | --- | --- | --- | --- |
| Road to Mithila | 651 | 33.67 | 422.5 | 4 |
| Shiva’s bow | 107 | 33.90 | 189.4 | 1 |
| Kaikeyi and Dasharatha | 684 | 33.90 | 56.5 | 1 |
| The sandals | 750 | 33.81 | 81.3 | 1 |
| Golden deer | 4,837 | 34.09 | 358.1 | 25 |
| Jatayu | 4,309 | 33.80 | 90.2 | 8 |

The 7 repeat visits to the grove each sampled a median of 104 live scene nodes and 252 Godot resources. Browser working set still rose from a median of 1,066 MiB in the second visit to 1,120 MiB in the final visit.

Across every state in the campaign there were 133 frames over 50 ms out of 36,706. The longest took 0.42 seconds. The original recorder retained its first 1,000 spikes, so its full stutter count is a lower bound. The original also logged a worker allocator warning during teardown.

## Cold launch and the first minute

| Fresh launch to idle title | First presented s | Minute peak MiB | Minute mean W | 60 s °C |
| --- | --- | --- | --- | --- |
| Ashen Vow | 51.20 | 1,482 | 23.8 | 81.0 |
| Ramayana | 5.52 | 898 | 17.2 | 67.0 |

The rebuilt title appeared 45.68 seconds sooner. Its first-minute mean package power was 17.2 W and the sensor read 67.0 °C at 60 seconds, compared with 23.8 W and 81.0 °C for the original.

Cold launch here starts a fresh browser process and profile and loads the local export to the first presented title frame. The operating system and graphics driver keep their ordinary file and shader caches between runs. The Web build loads its packaged data from loopback before Godot can present the menu. Startup measurements on a remote network will differ.

| First minute | Median ms | P95 ms | Longest ms | Frames >50 ms | Peak process MiB |
| --- | --- | --- | --- | --- | --- |
| Original · separate opening minute | 16.75 | 33.23 | 42,774.6 | 3 | 1,499 |
| Ramayana campaign | 33.34 | 34.20 | 422.5 | 14 | 1,053 |
| Lanka rooftops | 33.33 | 34.05 | 368.5 | 13 | 1,036 |

Frame intervals start when each game’s recorder begins. Memory, temperature and power start with the browser process. The separate original opening-minute run provides its first-minute frame percentiles. The longer original run’s first-minute worst interval was 49.66 seconds.

## Heat and power

| Run | Start °C | 30 s °C | 60 s °C | Peak °C | Last 5 min °C | First 60 s W | Run mean W |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Original route | 45.0 | 73.0 | 75.0 | 83.0 | 67.2 | 20.6 | 20.8 |
| Ramayana campaign | 48.0 | 73.0 | 79.0 | 90.0 | 83.3 | 20.0 | 22.6 |
| Lanka rooftops | 46.0 | 74.0 | 77.0 | 84.0 | 81.2 | 22.6 | 22.5 |

In the last five minutes the thermal zone averaged 83.3 °C on the campaign, 81.2 °C on the roofs and 67.2 °C on the original route. Cooler sustained operation on this laptop remains unverified. The game browser averaged 0.95 busy CPU cores in the campaign and 0.93 on the roofs, against 1.06 in the original. Median draw calls in player control were 59, 25 and 246, respectively.

The graphics energy domain averaged 1.01 W in the campaign and 1.15 W on the roofs, compared with 1.74 W in Ashen Vow. The corresponding CPU-core domain means were 18.46, 18.13 and 15.63 W. Both energy domains are machine-wide.

The temperature comes from the firmware’s `_TZ.THM0` thermal zone. Power comes from the Intel package energy meter and includes other activity on the laptop. Each run recorded its cooling interval and starting temperature. Fan speed, laptop surface temperature, CPU junction temperature and room temperature were unavailable. The original targets 60 FPS. The two sustained Ramayana runs use its shipping 30 FPS default and different playable routes.

After the final comparison game closed, the thermal sensor read 48.0 °C and package power was 8.4 W at the end of a 3.0-minute cooldown recording.

![Thermal zone and CPU package power during the first minute and sustained runs](evidence/ramayana/heat-and-power.png)

## Graphics and frame caps

| Graphics | Cap | Deer P95 ms | Roof P95 ms | Deer worst ms | Roof worst ms | Deer min scale | Roof min scale |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Normal | 30 | 34.02 | 33.95 | 390.9 | 286.4 | 0.75 | 0.75 |
| High | 30 | 39.45 | 45.01 | 4,981.4 | 1,017.8 | 0.92 | 0.64 |
| Extreme | 30 | 34.44 | 34.22 | 4,525.2 | 292.8 | 1.00 | 1.00 |
| Normal | 60 | 25.89 | 17.89 | 397.8 | 301.3 | 0.55 | 0.75 |
| High | 60 | 27.02 | 18.48 | 4,218.7 | 527.6 | 0.64 | 0.92 |
| Extreme | 60 | 30.83 | 17.84 | 4,852.3 | 159.8 | 0.72 | 1.00 |

Normal at 30 FPS is the better campaign setting for this ThinkPad. At Normal 60, the grove had a median frame of 21.49 ms and a P95 of 25.89 ms. The rooftops came closer to 60 FPS, with a median of 16.66 ms and a P95 of 17.89 ms. High and Extreme had single forest frames lasting 4.2–5.0 seconds in the shorter tests.

The Normal deer runs averaged 22.4 W in the first minute at 30 FPS and 22.9 W at 60 FPS. Their starting thermal readings were 50.0 °C and 52.0 °C. A further 6.8-minute Ashen Vow comparison entered its Warden duel from the ordinary menu using the built-in lower-power preset at 30 FPS. Its recorded P95 was 35.81 ms, with average package power of 23.1 W. The original route and Ramayana deer fragment use different gameplay.

Across the six rooftop settings, the greatest measured lead-sole distance at impact was 9.8 mm and the greatest palm-to-ledge plane error was 6.4 mm.

The cap and graphics preset can be changed independently while paused. Normal starts at a 0.75 3D scale, High at 0.92 and Extreme at 1.00 at this output size. Adaptive resolution can step down to 0.55, 0.64 or 0.72. Type and touch controls render at the output resolution. Normal uses baked light, contact shadows and a batched street atlas on the roofs. High restores directional shadows and finer materials. Extreme adds 2× multisampling and raises the nearby fire pool to twelve sheets, up from eight on High and five on Normal. Menus and pause target 20 FPS, unfocused play drops to 5 FPS, and directed scenes top out at 30 FPS. Each short settings run covers at least 70 seconds and finishes its active traversal. The Normal 30 rooftop entry uses the full sustained recording. An additional headless test drove all six combinations through repeated late and timely intervals at a 2560 × 1440 output. Each reached its per-preset floor, recovered its starting 3D scale and preserved the full UI size.

## Animation and checkpoints

The clip-by-clip review covered 49 Ashen Vow animations. Twenty-one clips serve the new cast, including the ceremonial lift, the woodland shot, the half-kneel, three court performances and Hanuman’s reach and vault. Offline key reduction brought the three libraries from 262,576 authored keys to 57,146 retained keys. The compressed woodland shot deviated by at most 0.59 mm at the sampled hand and foot landmarks across 121 instants. The leap’s maximum was 0.30 mm and the vault’s was 0.73 mm. [Compression and stride measurements](../source_assets/ramayana-contact-audit.json)

The preview records the final game canvas and its stereo mix. Rama plants his front foot at 0.43 s, holds his breath at 1.60 s and releases at 1.80 s in the shot clip. Hanuman has 0.23 s between first contact and the deepest compression in the landing. The second pass shows each action at 0.4× with contact markers.

The Windows walkthrough reached the wedding, the boons, Nandigrama, the forest years, the hunt, the abduction and Jatayu’s last words. Rama’s closest fingertip distances to the dry and wet impressions were 10.3 and 16.6 mm. In the two rooftop branches Hanuman’s lead sole reached within 9.8 mm of the impact surface and both palms stayed within 6.4 mm of the lip. During full draw, the greatest frame-to-frame movement at Rama’s planted ankle was 0.36 mm. Sampling Bharata’s hands under the sandals at five points in the offering found both soles supported through the gesture. [Hand and sole audit](../source_assets/ramayana-paduka-contact.json) · [Normal-speed and slow-motion review](../exports/Ramayana/Motion-study.mp4)

The Windows executable also ran three complete deer fragments in 78.1 seconds using Godot’s headless display and dummy audio. Its peak native working set in that functional test was 174.2 MiB. The original native opening ran for 62.5 seconds and peaked at 307.3 MiB. Average game CPU use was 0.074 of one core for the three deer fragments and 0.287 for the original opening. These two native tests exercised different scenes with the renderer disabled. Native Windows GPU frame times remain unmeasured. The laptop GPU results above come from real offscreen WebGL rendering.

The keyboard and mouse run passed 11 checks. The two-thumb touch run passed 13 checks. These runs drive actual menu, movement and aiming events, including an early miss, an aimed hit, a rooftop landing and a checkpoint restored after reload.

## Android

The signed ARM64 APK installed on an Android 14 API 34 emulator. It used the laptop’s Iris Xe through the emulator’s host graphics backend and translated ARM64 through `libndk_translation`. The guest ran at 1600 × 720 in landscape. A cold app start reached its title in 11.99 seconds. The guest touch tests verified the title, the settings menu, the road to Mithila, pausing on Android Home, the ceremonial lift and draw, restoring the court checkpoint after force-stop, Sita’s sighting, the grove touch controls, the rooftop touch controls and the first landing on Tamarind House.

| Guest SurfaceView | Intervals | Median ms | P95 ms |
| --- | --- | --- | --- |
| grove standing | 143 | 33.38 | 37.72 |
| second roof | 149 | 33.10 | 40.30 |

The app’s sampled proportional set size after returning to the title was 515.4 MiB.

The emulator screenshots show the two-thumb layout in the grove and Hanuman on Tamarind House after the jump. [Android touch captures](evidence/ramayana/android-touch.webp)

Google Pixel 6a is the physical midrange target. A physical handset was unavailable. Its sustained FPS, battery drain and temperature remain unmeasured. The APK declares ARM64, minimum API 24 and target API 36. The package passed 16 KiB alignment checks and v2 and v3 signature verification. [Package verification](../exports/Ramayana-Android/verification.txt)

## Build identification

| File | MiB | SHA-256 |
| --- | --- | --- |
| Ramayana.exe | 189.1 | aa28b8932967a5ac9f9b17996b9658a11502e898accf9eab0a69484fe45e2ff3 |
| Ramayana.apk | 110.1 | 6530c71786fd994642a6e8b2e0948436da2473b8355f2e64bb28c19b9eecfc15 |
| index.pck | 121.7 | ad1fbbbad2c3b76b86fd181eb8bcf81fa6f0b9264404ec64c173f63c7ff63c62 |
| AshenVow.exe | 186.0 | 889082f625de3ca89766a74ecd2063b705c9b7aeaebea9bff6b9970bbd785b32 |

A byte comparison between the Windows executable, Web pack and APK found identical compiled game scripts (28), imported 3D scenes (32), skeletal libraries (3), voice/music/effect streams (83), shaders (10), data files (4) and credits (4). The exports select texture compression for their own graphics backends.

The game source is commit `df1d75c` on `ramayana-first-three`, based on the original `74a884b`. The CPU frame intervals describe actual elapsed time between game updates. The raw traces and per-state checks retain the scope of each recording. [Benchmark CSV](evidence/ramayana/benchmarks.csv) · [Thermal trace CSV](evidence/ramayana/thermal-traces.csv.gz) · [Build and input checks](evidence/ramayana/release-checks.json)
