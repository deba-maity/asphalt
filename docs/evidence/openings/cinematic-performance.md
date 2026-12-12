# Nightshift cinematic and motorcycle checks

December 12, 2026. The test machine used Intel Iris Xe graphics with Direct3D 11. The runs used headless Chromium at 1280 × 720 on Balanced and at 390 × 844 on Battery with 2× CPU throttling. Microsoft Edge also played the original pub and bank openings. The target laptop uses a Ryzen 5 5500U with Radeon graphics and still needs a direct measurement.

| Measured during play | Result |
| --- | --- |
| Cold Neon Meridian starting flag | The longest gap between submitted flag frames was 516.6 ms in the previous build. Across the new 720p comparisons it was 16.8–33.4 ms. |
| Saddle-to-grid handoff | An image check of 623 captured frames found zero dark-road frames. |
| Bank opening | With the film ready in setup, Chromium dropped 9–10 of 630 frames on Balanced and 3–4 on unthrottled Battery. The first observed moving frame arrived 182–209 ms after Start. At 2× CPU throttling, Battery dropped 4 frames in each of two runs and the first observed frame arrived in 405–449 ms. Edge dropped 8 on Balanced and 5 on unthrottled Battery. |
| Throttled Battery | Moving hotel construction out of the race reduced the worst early driving frame from 150 ms to 83.3 ms cold and 50.1 ms on repeat. Smaller grid uploads reduced the longest boarding frame from 116.7 ms to 83.4 ms cold and 50 ms on repeat. The finish cover stayed up for 2.42 seconds cold and 1.77 seconds on repeat. The longest live ending frame was 50.1 ms in both runs. |
| Nitro effect on the first sport bike | 223 GPU timings at 1152 × 648 internal resolution in the 720p viewport. Median 0.44 ms, 95th percentile 0.51 ms. |
| Nitro effect on the compact gravel run | 142 GPU timings at 277 × 600 internal resolution. Median 0.07 ms, 95th percentile 0.08 ms. |
| Motorcycle cast | Six passengers on ten bikes. The checks measured both hands against the helmet rim, the riding grip against the driver's jacket, and both boots against their pegs. |

On the cold 720p Sprint, the longest frame on the interactive pub floor fell from 183.4 to 83.3 ms and boarding fell from 116.6 to 33.4 ms. On a repeat launch, the longest frames were 50.1 and 33.5 ms respectively. At the finish, the longest frame fell from 83.4 to 50.1 ms on the cold run and measured 50.1 ms again on the repeat. The finish cover stayed up for 917 ms on the cold run and 433 ms on the repeat.

In a complete Neon Meridian Sprint, Jules reacted at 6.02 seconds and called the first of four overtakes at 12.35 seconds. The finish time was 2:00.84. On the Dock circuit, Sable called a pass on each side of the chopper during a 2:27.79 win. Two other full drives covered a car in Mesa and a two-lap Coast motorcycle race. Separate fixtures checked all 20 map and mode combinations. [Gameplay recording with sound](motorcycle-helmet-and-nitro.mp4)

The nitro reference was the Scotland gameplay clip on the App Store. During acceleration, the chase camera eases back, the exhaust brightens and the road edges streak while the vehicle stays sharp. The Nightshift recording uses its own bike, riders, road and effects. [Asphalt 9 gameplay](https://apps.apple.com/us/story/id1465173736)

The browser measurements track rendered frames. The nitro measurements use WebGL GPU timer queries. Playing the same assets in isolation, Chromium dropped zero frames from the bank film and one from the pub film in each orientation. Loading the playable scene alongside the film costs additional frames. With the playable pub delayed by 400 ms, the original dance image remained visible through all 49 GPU readiness checks. Pressing a movement key during the opening and switching to live play after a decoding failure also passed. The garage handoff passed when its first frame was held back deliberately, when the bank video failed seven seconds in, and when the video download was blocked entirely.

A separate finish check followed the game through the entire ending. Previously, the road kept rendering for three seconds and disappeared before the results screen took its photo. The game now captures the actual crossing under the finish cover, releases the road and retains the 960-pixel-wide photo when the film ends.

The first-flag image check is in `scripts/grid-intro-contracts.mjs`. The real-pixel nitro checks are in `scripts/visual-contracts.mjs`. Set `RACE_PASSENGER` to a crew member's lowercase name when running `scripts/motorcycle-contracts.mjs` to repeat all ten bikes for that passenger.
