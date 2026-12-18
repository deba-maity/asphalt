# Chapter I • The people of Mithila

[Play Chapter I](https://deba-maity.github.io/asphalt/ramayana/) · [Chapter guide](mithila-chapter-one.md)

## What to look for

* **River crossing.** Watch the workers on either bank and approach Vishvamitra at the far gate. Walk up normally, then run up on a later visit. Hosts respond once and go back to work if Rama stays nearby.
* **Mithila.** Follow a water carrier, a flower seller or a reader. Stop in a carrier's path and then move away. People turn and make space. A few pairs face each other by the counters. Malini steps aside after giving directions and meets the brothers again at the garden gate.
* **Janaka's court.** During his first line the king recalls the suitors. One man tries a single-handed lift. A broader man braces the bow with his second hand and tries again. Both retreat, leaving the bow on the supports. Stay in the directed view to see both attempts. Skipping the line or taking the camera restores the present assembly. Rama's playable trial follows.
* **Evening and wedding.** Look for Dasharatha as he waits for his sons, then watch Janaka's greeting. During the ceremony the families stay in their places and react at different times.

Janaka recalls the earlier suitors in [Bala Kanda 66, verses 17–19](https://www.valmikiramayan.net/utf8/baala/sarga66/balasans66.htm). [Bala Kanda 67, verses 15–17](https://www.valmikiramayan.net/utf8/baala/sarga67/balasans67.htm) describes Rama's turn. The two unnamed suitors, costumes, grips and reactions are staging choices for this chapter.

## Where the movement comes from

| Location | People placed | Walking routes |
| --- | ---: | ---: |
| Ford | 23 | 20 |
| City, reused at dusk | 162 | 86 |
| Palace grounds | 61 | 38 |

These are placements across the three maps. They share seven base designs. The family gallery in the assembly and wedding is separate. A guard stays at his post. Other stationary guests work with their hands, tend a stall, pray or greet visitors. People sharing a design vary in stature, colour, timing and attention.

* `tools/mithila/promise/households.py` reserves walks and meeting points in `districts.py`. A row in `quarters.json` contains home x, z, yaw and trade. Travellers also have destination x, z and yaw. The route planner leaves these lanes clear. Collision uses current positions, so the player can cross a vacated lane.
* `bystander.gd` handles pace, turning, stops, yielding and resumption. `festival.gd` batches guests by design and distance. The near and distant meshes share a clock and a projected shadow. The `guests` shader reads four fitted poses, with gait weights in the upper portion of the first UV channel. Preserve this encoding when replacing a mesh.
* `blocking.gd` and `duties.gd` handle the named hosts. The host's reserved mark is checked against the scenery independently of its current occupant. Malini can move to the later gate once the first corner is out of sight or distant.
* `claimants.gd` uses the existing Ketu rig for two earlier suitors. The hands and feet use two-bone inverse kinematics. Both performances target the resting bow. Neither performance changes its transform or break state.

## Rebuilding and testing

The checked-in game assets are sufficient for a normal export. For an art rebuild, use the existing Chapter I cast tools and numerical environment.

1. Run `tools/mithila/figure/household_dress.py` against the pinned pre-change bodies. Rebuild their silhouettes with `./tools/mithila/figure/bake.ps1 -BodyOnly -Roles @('janaka','malini','vishvamitra','dasharatha','ketu')`.
2. With the company takes from `movement.gd` in the cast cache, run `visitors.py` and `visitor_shadows.py` in that order. Run `tools/mithila/cast/bake_guests.gd` in headless Godot with the absolute cache and art directory paths as user arguments, both with trailing slashes.
3. Use a fresh staged project from `Initialize-MithilaProject` to run the headless scripts in `tools/mithila/promise`. Run `check.gd` for crossing and route coverage, `check_households.gd` for contact and resumption, `check_hosts.gd` for approaches and `check_claimants.gd` for grips, release and interruption.
4. Export with `tools/build_mithila.ps1` and `tools/mithila/promise/web.ps1`. The compact browser package uses `delivery.py --compact`. Verify it using `tools/mithila/cast/check_packages.py`. Run these from the repository root against the prepared local Pages copy.

```powershell
node tools/mithila/promise/sample.cjs --label=house-east --compact --staged-pages --walkthrough --touch --east --check-replay --speed=run --probe
node tools/mithila/promise/sample.cjs --label=house-west --compact --staged-pages --walkthrough --check-replay --speed=run --probe
python tools/mithila/cast/chapter_check.py house-east house-west
node tools/mithila/promise/sample.cjs --label=house-return --compact --staged-pages --walkthrough --touch --east --speed=run --skip --reload-city --stop=court-0
```

Use `--compact --inspect-promise` with `--shots=janaka-0:memory,city-0:watch:5:186:10,city-0:depart:0.12:180:10,city-0:depart:1.94:180:10` in a separate local capture run for the flashback, greeting and sprint exits. The normal public page starts without inspection flags.
