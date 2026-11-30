# Nightshift grid and Meridian art

The original bitmap plates below were made with ImageGen in generate mode and resized to WebP. The flag sweep, vehicle shots, wheel motion and lighting in the starting film are rendered with Three.js. The sound is original synthesized engines, footsteps and cloth foley.

## Rebuild the starting film

Install the project's npm dependencies, Playwright Chromium and Python with NumPy. Start the dev server. With ffmpeg on the path, run the following commands from the project directory. The capture uses headless Chromium. It produces H.264 with AAC and a VP9/Opus alternative. The player downloads the first supported version and retries the other if loading fails.

```powershell
python scripts/grid-sound.py "$env:TEMP/nightshift-grid.wav"
node scripts/capture-grid-film.mjs http://127.0.0.1:5173/ ffmpeg "$env:TEMP/nightshift-grid.wav" src/cinematic/grid-start.mp4 src/cinematic/grid-start.webm
```

Rebake street illumination and contact shadows after moving Meridian buildings or street lamps with `node scripts/bake-district-shadows.mjs neon`. Source model authors and licenses appear in the [game credits](../public/credits.html).

A 64-pixel cube-face reflection probe is prefiltered offline for the city paint and glass. Rebuild it against the running dev server with `node scripts/bake-meridian-probe.mjs http://127.0.0.1:5173`.

## Image prompts

### Starting grid

[src/cinematic/grid-meet.webp](../src/cinematic/grid-meet.webp)

Original cinematic establishing shot for a night street-racing game's opening film, very wide 16:9 composition. Camera at wheel height on a real closed city avenue, a deep metallic red mid-engine exotic sports car (athletic low sculpted wedge, accurate wheels and headlights, no badges) facing the viewer at three-quarter angle, a pearl silver rival sports coupe and a superbike slightly beyond, behind the grid a small group of stylish adult women and men in their late 20s, authentic understated motorsport streetwear, one glamorous adult woman in a short motorsport jacket catches the grid lights at frame right. Copper-white overhead lamps, delicate teal storefront light, glossy highlights on the curved metal and dark asphalt with lane markings, coherently lit modern downtown architecture. Moody 35mm photographic action film, atmospheric highlights, deep rich blacks with readable silhouettes, art directed and grounded, kinetic sense of anticipation. Keep principal cars and people in the central two thirds for phone cropping. No lettering, typography, caption, border, logo, recognizable actors or watermarks. One uninterrupted shot.

### Office curtain wall

[src/architecture/office.webp](../src/architecture/office.webp)

A seamless square game texture, straight-on architectural photograph of a premium modern city office tower facade at blue hour; the entire image is a regular orthographic front elevation of exactly six full storeys by eight glass office window bays, tightly filling the frame, the edges meet on slender horizontal and vertical mullions to tile horizontally and vertically. Recessed panes, silver-grey mullions and graphite spandrels, convincing desktop-scale photographic details inside the rooms including open-plan ceilings, quiet silhouettes of desks and partitions, occasional drawn blinds. Windows vary naturally: predominantly dark slate blue reflective glass with a few warm tungsten and neutral white interior offices. Subtle reflected silhouettes of neighboring towers blend into the glass. Calm high dynamic range midtones; straight horizontal/vertical structural lines edge-to-edge; no sky, no roof, no ground, no foreground, no perspective, no lettering. A physically plausible architectural texture sheet for real-time rendering, not a graphic illustration. Consistent orthographic scale across whole image.

### Masonry hotel

[src/architecture/hotel.webp](../src/architecture/hotel.webp)

Seamless square texture for a real-time 3D game. Photoreal straight-on architectural elevation, tightly cropped night photograph of an understated metropolitan limestone-and-brick apartment hotel facade, six floors high by eight window bays, aligned straight structural grid covering the entire square. Dark weathered sandstone in taupe and slate, deep inset slim window frames, believable warm curtains, some blinds partly down, occasional lit room with interiors visible, soft shadows under the ledges, weathering, slight night blue reflections. Mostly unlit windows, enough visible detail in the masonry for night racing under streetlights. Ends on structural mullions and floor bands to tile as a material in all directions. Calibration-like orthographic view of a completely flat continuous section, no roof, sky, sidewalk, trees, people, text, signs, watermarks or perspective vanishing. The individual window bays and masonry must read like photographic material.

### Street shops

[src/architecture/shops.webp](../src/architecture/shops.webp)

Seamless panoramic facade material for a 3D street racing game at midnight. A continuous authentic downtown street-level frontage photographed square-on in perfect orthographic elevation: four adjacent bays of an understated late-night coffee shop with warm amber lighting and real counters and chairs behind large panes, a dark entrance vestibule, a narrow contemporary workshop with pale teal interior light, and one quiet brightly lit small storefront. Realistic slender metal frames, recessed doors, stone sills, a continuous graphite metal fascia/lintel across the top. Entire frame filled edge-to-edge with just this single ground-floor band; bottom on the thresholds, top at the lintel. Cinematic natural architectural photography, believable shop depth and reflections, no sky, sidewalk panorama, people, cars, legible text, poster logos, lettering, large neon symbols, caption, margins or perspective. Wide 3:1 horizontal material texture with consistent floor and ceiling heights.

### Meet crowd

[scripts/art/grid-crowd.webp](../scripts/art/grid-crowd.webp)

Create an original, cinematic photographic background matte for a street racing video-game intro. A wide 2.5:1 panorama taken from waist height on a closed downtown avenue late at night after a brief rain. Across the entire image, enthusiasts in contemporary 2020s streetwear stand in small natural groups on a sidewalk behind plain steel crowd barriers, like extras at a permitted automotive exhibition. People are in the middle distance around 18 to 30 metres from camera, varied adult ages, women and men, believable faces, a few cameras, a couple smiling and chatting. Behind them stunning turn-of-the-century stone shopfronts, deep glass atriums, a concrete elevated railway on black iron pillars, warm brass-lit practical bulbs, red running lights, subtle cyan window reflections. The camera looks horizontally across the street, NOT down a vanishing-point road. Horizontal curb at about 74 percent image height. Broad empty wet charcoal asphalt foreground. Rich near-blacks, warm sodium and cherry-red accents, strong realistic lighting, shot on a modern large format cinema camera with a 40mm anamorphic lens, fine grain and shallow natural background separation. Original photograph, film still, truly realistic. No foreground hero subject, no parked vehicles in the foreground, no logos, no words, no branding, no readable signage, no watermark. Designed for an artist to composite foreground vehicles and an animated flag marshal.

### Meridian street reflection probe

[scripts/art/meridian-probe.webp](../scripts/art/meridian-probe.webp)

A production lighting reference for a realistic automotive video game. Original true 360 by 180 degree full-sphere 2:1 equirectangular environment photograph made at sports car roof height on an EMPTY closed downtown avenue at night. Continuous horizontal wrap, symmetrical latitude mapping, pole-stretched dark asphalt pavement on the bottom and dark blue overcast night sky at the top. Horizontal horizon exactly halfway down. The middle 40 percent shows rich real illuminated storefront windows, pools of warm sodium light, overhead rows of long crisp white strip lamps beneath a canopy, black glass office towers with some glowing windows, narrow cyan and warm ivory reflections, especially bright rectangular lamps and bright storefronts against deep shadows. Damp pavement catches restrained reflections and natural white paint. One long brighter canopy on the left half and dark-glass office canyon on the right half for directional automotive reflections. Photographic, high dynamic range contrast, practical city light, no signs with recognizable writing, no cars, no people. This image is a static omnidirectional reflection probe, no text, no border, no overlay.

### Meridian skyline

[src/horizons/neon.webp](../src/horizons/neon.webp)

True seamless 360 by 180 degree equirectangular night skyline environment photograph for a cinematic street racing game, wide 2:1 image, camera at street elevation, viewing the distant central business district of a fictional coastal metropolis from roughly two kilometres away in every direction. The horizontal geometric horizon is exactly halfway down. The uninterrupted lower half is a dim charcoal-blue urban foreground softly falling into deep fog, no prominent individual objects or nearby buildings. A thin skyline band on the horizon only, its tallest spires up to about 13 percent of the image height above the midline (not skyscrapers filling the sky). Many real varied silhouettes of clustered office high-rises, subtle masonry water towers, glass hotels with lit windows, three distinctive tapered crowns at widely separated azimuths. Uneven dark gaps between districts, realistic warm white offices, a few dim red aircraft warning lights, warm ivory and rose skyglow on the horizon. Above, rich midnight blue cloud cover with generous deep indigo negative space and faint cloud texture. No stars or moon as bright emitters, no dawn, no sun, no colossal close buildings, no neon rainbows or science fiction. Understated professional photographic color grading for a distant infinite game sky. No lettering, trademarks, title, watermark or border.

### Paved forecourts and sidewalks

[src/architecture/pavers.webp](../src/architecture/pavers.webp)

A single square perfectly orthographic straight-down material scan of four metres by four metres of a city sidewalk, photorealistic PBR albedo. Staggered rectangular granite and aged concrete paving slabs in a subtle half-lap ashlar pattern, slim realistic dark joints, an occasional repaired tile and small stone flecks, warm charcoal and medium grey granite, subdued warm brown-grey weathering around the joints. Each slab is about 60 cm by 40 cm. A few shallow tiny water marks after rain on matte stone, original subtle random wear. Sharp consistent scale across the whole frame, genuine believable fine ground texture, seamless tiling at all four edges. Soft uniform overcast lighting, true photographic midtones so a renderer can add night lighting itself. No scene, perspective, curb edges, stripes, shoes, street furniture, leaves, paint, text, or frame.

### Asphalt aggregate

[src/architecture/asphalt.webp](../src/architecture/asphalt.webp)

Material capture for a modern nighttime racing game: hyperrealistic flat seamless square albedo texture of dark-grey urban asphalt aggregate, at a close nadir top-down orthographic angle, representing a patch of road 3 metres square. Fine crushed grey stones and tar flecks, dense subdued speckling that stays quiet in the distance, subtle darker damp patches and worn rubber, slight natural tonal variation. Physical asphalt pavement after rain dried most of the way. Uniform soft neutral daylight with NO hard shadows, no baked directional reflections, no horizon, no lane markings, no text, no holes, no curbs, no parked items; texture fills every corner and should tile on all four edges without visible seams. Photographic professional PBR texture capture, realistic dark neutral graphite with a slight warm grey undertone, not an illustration.

### Racing leathers and garage portraits

The rider’s [rear suit panel](../src/garage/racing-leather.webp) is original generated artwork. The UV brief called for a flat, front-lit swatch of graphite perforated racing leather, ivory shoulder inserts, crimson panels, double stitching and black accordion stretch channels. It follows the moulded back protector, with the shoulder blades at the top.

The garage uses an [original photographic workshop backplate](../src/garage/workshop.webp) of an empty night service bay. A [panoramic workshop light probe](../scripts/art/workshop-probe.webp) supplies the paint, glass and metal reflections. Rebuild its prefiltered roughness levels with `node scripts/bake-meridian-probe.mjs http://127.0.0.1:5173/ workshop`. The 3D vehicle and its tyre contact shadow turn in front of the fixed photographic floor. The garage camera uses the actual vehicle footprint to fit the full rotation.

With the development server running, `node scripts/bake-fleet-portraits.mjs http://127.0.0.1:5173/ src/garage/fleet.webp` photographs every playable vehicle from the same studio camera, with its actual wheels, paint, rider and trim. The garage displays that single image sheet.

### Mid-rise neighborhoods

The [neighborhood atlas](../src/architecture/neighborhood.webp) contains four original rectified night elevations. The image brief specified brick tenements with fire escapes, a limestone apartment house, a factory conversion and an Art Deco hotel. Modelled bay windows, cornices, roof access rooms and chimneys give the blocks depth when seen from the flyovers.

To repack the four-elevation source image, run `python scripts/bake-neighborhood-atlas.py path/to/elevations.png`. With the dev server running, `node scripts/bake-neighborhood.mjs http://127.0.0.1:5173/` surveys both street layouts and rebuilds their lot coordinates. The bake reserves the circuit, shortcut decks, cross streets, storefronts, landmarks and park. The game loads only the surveyed lots for its selected layout. Nearby office interiors shift behind fixed glass mullions with the viewing angle. The compact layout uses a single flat sample.

### Vehicle motion and street detailing

Rebuild the close wheel exposure and collision outlines with `node scripts/bake-vehicle-dynamics.mjs http://127.0.0.1:5173/`. Each exposure profile averages the actual wheel around its axle. The game blends it over the rotating spokes according to angular speed and the chosen frame rate. Each contact outline comes from the complete near vehicle in its starting pose, including the rider where applicable. The rider’s hands follow the grips and their boots follow the measured peg or floorboard on each motorcycle through braking and bank angles.

To rebuild the ground shadows, run `node scripts/bake-contact-shadows.mjs http://127.0.0.1:5173/`. The CPU baker projects the full visible models into 21 light directions. Cars use one mask. Bikes blend between a planted foot, straight running and the two bank angles. Each vehicle draws one shadow quad in the race and the garage.

The [brick party wall](../src/architecture/party-wall.webp) is an original generated orthographic elevation of weathered russet masonry, patched openings, ironwork and vents. The four projecting shop signs use the game's Barlow Condensed and DM Mono lettering. Rebuild the signs with `python scripts/draw-shop-signs.py` using Pillow.
