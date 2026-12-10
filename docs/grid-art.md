# Let’s Race Baby grid and Meridian art

The original bitmap plates below were made with ImageGen in generate mode and resized to WebP. The roadside and getaway openings combine animated characters, locally mixed sound and the player’s 3D vehicle. [Opening-film credits](../credits.html#opening-films)

## Mercer Yard and Lou’s Diner

The new set uses a wet brick repair yard at blue hour, a candid contact sheet of six adult crew members at their workstations, a neighborhood diner at night, a warm booth with late coffee, and two ordinary cars under an overpass. The original ImageGen plates live in `src/cinematic/yard-*.webp`, `src/cinematic/diner-*.webp`, and `src/garage/underpass.webp`. The home screen uses a frame rendered from the live street meet. The yard itself runs in Three.js with seven animated characters, real route notes and the selected vehicle in the boarding scene.

The spoken script is in `src/cinematic/yard-dialogue.json`. During yard conversations, the camera frames the speaker and the character rig samples mouth movement from the recorded dialogue. The six diner films in `after-yard/` use the same separately rigged characters as the yard. Their original sound includes footsteps, a door bell and a coffee cup. `scripts/bake-yard-dialogue.py` and `scripts/capture-diner.mjs` are the corresponding production tools.

## Live opening scenes

The current gameplay capture follows a conversation with Jules, the walk to the car, the playable flag start, a nitro run and the alarm at Meridian Reserve. [Watch with game audio](evidence/openings/mercer-and-meridian.mp4)

The earlier in-engine performance reel follows the dancers’ toast, Mira’s route briefing, the two front seats, the wet grid launch, the winner’s high-five, the key exchange at the Marlow, the bank teller and the roadside arrest. [Watch the edited capture with game audio](evidence/openings/animation-review.mp4)

Start Sprint or Race to enter Mercer Public House. Choose **Explore the pub**, move with WASD or drag, and approach any of the six crew members. Press **E**, tap a character or use **Find crew**. The driver can ask about the night, discuss the route, invite a passenger or say goodbye. Leaving the controls alone plays the selected co-driver’s scripted introduction. After boarding, the starter drops the flag beside the playable field on the course. [Dance floor](evidence/openings/mercer-dancers.jpg) · [Talking to Vega](evidence/openings/vega-at-the-meet.jpg) · [Mira after a touch-controlled approach](evidence/openings/mira-on-mobile.jpg) · [Starting grid](evidence/openings/mercer-grid.jpg)

Meridian Reserve uses the same courier, lookout and holdall inside the bank and at the curb. The courier pulls a bundle from the deposit tray while the clerk works on a ledger. The clerk tries to catch it and triggers the alarm as the lookout turns toward the exit. They cross the lobby, push through the glass doors and continue to the selected vehicle. [Earlier counter staging](evidence/openings/meridian-transfer.jpg) · [Crossing the lobby](evidence/openings/meridian-run.jpg) · [At the car](evidence/openings/meridian-curb.jpg)

The duet retargets both dancers in CMU take 60_01. The co-driver conversation uses take 18_08. The high-five and the linked-arm walk use 20_11 and 20_02. To rebuild those three performances, put the original C3D files in one directory and pass it to `python scripts/bake-street-performances.py`. To regenerate the mouth cues from the game’s recordings, run `python scripts/bake-scene-visemes.py PATH_TO_RHUBARB PATH_TO_FFMPEG`. [CMU conversation](https://mocap.cs.cmu.edu/search.php?subjectnumber=18) · [CMU paired walks](https://mocap.cs.cmu.edu/search.php?subjectnumber=20)

The pub camera and boarding performance are in `src/street-film-stage.js`. The playable flag and spectators are in `src/start-grid.js`. The bank staging is in `src/bank-interior.js`. Rebuild the dance samples with `python scripts/bake-meet-dance.py path/to/60_01.c3d`. Rebuild the bank sound with `python scripts/score-getaway.py ffmpeg bank`. [CMU dance source](https://mocap.cs.cmu.edu/search.php?subjectnumber=60)

The seating and running curves come from CMU’s 120 Hz optical marker data. The seated take supplies the hip drop, chest fold and head recovery. The run supplies the stride length, individual limb directions and time in the air. Install the Python package `c3d` and download the two takes to rebake them. [Run, subject 02 take 03](http://mocap.cs.cmu.edu/subjects/02/02_03.c3d) · [Sit, subject 113 take 15](http://mocap.cs.cmu.edu/subjects/113/113_15.c3d)

```powershell
python scripts/bake-getaway-motion.py 02_03.c3d 113_15.c3d
node scripts/compile-fleet.mjs PATH_TO_ORIGINAL_VINISH_GLBS --film hot-hatchback sport-sedan
python scripts/compile-grid-people.py PATH_TO_CONVERTED_ROCKETBOX --getaway
node scripts/bake-street-life.mjs PATH_TO_CONVERTED_ROCKETBOX --getaway
```

Rebake street illumination and contact shadows after moving Meridian buildings or street lamps with `node scripts/bake-district-shadows.mjs neon`. Source model authors and licenses appear in the [game credits](../credits.html).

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

To rebuild the ground shadows, run `node scripts/bake-contact-shadows.mjs http://127.0.0.1:5173/`. Then run `python scripts/pack-mobile-art.py` with Pillow installed to package the masks by vehicle family. The packer verifies the decoded pixels against the baked masks. The CPU baker projects the full visible models into 21 light directions. Cars use one mask. Bikes blend between a planted foot, straight running and the two bank angles. Each vehicle draws one shadow quad in the race and the garage.

The [brick party wall](../src/architecture/party-wall.webp) is an original generated orthographic elevation of weathered russet masonry, patched openings, ironwork and vents. The four projecting shop signs use the game's Barlow Condensed and DM Mono lettering. Rebuild the signs with `python scripts/draw-shop-signs.py` using Pillow.

## Street meet and district planting

The six-second street-meet film cuts from an arriving muscle car to a rotating wheel and the driver stepping out. It ends in the same garage the player walks through. The landscape and portrait films use separate compositions and original engine, door and footstep sounds. Run `python scripts/compose-crew-film.py path/to/ffmpeg` with Pillow, NumPy and OpenCV installed to generate the landscape MP4, WebM and poster. Add `--portrait` after the encoder path to rebuild the phone cut.

The original artwork below was made with the built-in ImageGen tool and packed into WebP files. The foliage atlas uses six transparent cells. Each surveyed lot holds a district-specific mesh assembled from the game geometry, including kiosks, bathing huts, freight containers and desert water tanks. The route cards are photographs from the playable courses. Run `node scripts/bake-roadside.mjs` after changing the circuit, buildings or shoreline to regenerate the compact and full placement plans. Voice clips are in [src/cinematic/voices](../src/cinematic/voices). Model attribution is in the [game credits](../credits.html).

Pit service uses separate workshop shots for passenger cars, heavy interceptors, monster trucks and motorcycles. The spoken exchange follows the refuelling clock. The finish uses individual hotel portraits for all six co-drivers and separate motorcycle arrival and departure shots. The mobile garage and hotel scenes have portrait compositions.

### Co-driver portraits

[Mira](../src/cinematic/mira.webp), [Vega](../src/cinematic/vega.webp) and [Hana](../src/cinematic/hana.webp)

Use case: photorealistic-natural. Asset: one full-bleed horizontal triptych contact sheet for Nightshift, an original late-night racing game. Three equally wide vertical photographs, absolutely edge to edge, straight boundaries at EXACTLY one-third and two-thirds, no border or inset, no type, graphics, signage, logos or watermarks. Landscape 3:2 overall. Each panel is a distinct cinematic environmental waist-up portrait of ONE fictional glamorous adult woman in her early thirties at a street meet, with the head centered horizontally in its own third and eyes near the upper third. Real faces with expressive eyes, authentic automotive editorial photography, original characters, realistic hands, lived-in skin, 35mm flash, soft motion-blurred crowd, dark wet asphalt and gleaming tuned cars. LEFT: Mira, a South Asian woman with warm brown skin, swept black hair, amber-tinted sunglasses pushed up, a red satin racing jacket open over a black swim top, leaning on a champagne rally coupe, amber pit lights. MIDDLE: Vega, afro-Latina with rich dark skin and short natural curls, vivid turquoise halter swim top and stone-washed denim, holding a pair of mechanic's work gloves beside a cobalt sports car, turquoise and blue fluorescent lights. RIGHT: Hana, Korean woman with straight short black bob, silver cropped racing jacket over a plum halter swim top, hand on the side of a rolled chequered flag, a red coupe and warm magenta pit lights. Confident distinct personalities, looking at camera as if inviting a driver to team up. Fabric and car paint should feel tactile. Keep bodies anatomically plausible. Face and torso in each panel, not just a close-up. This single triptych will also be individually framed as in-game character cards.

### Home and starting grid

[Landscape art](../src/cinematic/starting-grid.webp)

Use case: photorealistic-natural. Landscape ultra-wide cinematic still, 2.5:1, original street racing game establishing shot. Ground-level panning photography at blue hour under a sodium-lit elevated city railway. A powerful pearl silver, low and wide original 1990s-inspired tuned coupe, warm amber fog lamps, chunky tires and impeccably shaped front three-quarter body dominates the lower center left, angled to the right, red tail reflections of a second plum-colored coupe in the mid-distance. At the right, a stylish confident adult woman starting marshal with a silver bomber and short dark bob holds up a black-and-white chequered flag against the cool blue sky, fully visible above the roof, person correctly scaled to real cars. Midground spectators by a workshop, hazy brake lights, damp tarmac and grounded tire contact, documentary motorsport scene, restrained flash, analog grain, physical reflections and realistic proportions. Palette ink blue, muted cream, amber, crimson. No text, legible license plates, trademarks, lettering or watermarks. Keep car and flag readable when cropped to a horizontal panel or center square.

### Portrait home screen

[Portrait art](../src/cinematic/starting-grid-portrait.webp)

Use case: compositing. Create the official VERTICAL, 2:3 portrait companion crop for a racing game's cover using the supplied original wide frame as the visual reference. Recompose by rephotographing the same original silver tuned coupe with the same headlamps and rims, night meet under an elevated railway, and same adult short-haired flag marshal. Vertical low camera angle, show the coupe fully enough to read the wheel and grille in the lower foreground, her upper body and chequered flag distinct and readable in the upper half behind the passenger-side fender, dark cobalt twilight, red neon reflections on damp asphalt, warm amber sidelights, candid photographic realism, film grain. Edge-to-edge cover photograph. No labels, UI, decorative frames, copy, numbers or real brands.

### Roadside plants

[Plant atlas](../src/landscape/plant-atlas.webp)

Use case: photorealistic-natural. Game vegetation texture atlas, ONE transparent PNG sprite sheet with exactly 6 separate, realistic photographic botanical cutouts arranged in a strict uniform 3 columns by 2 rows grid, landscape ratio 3:2. Each of the SIX isolated plants must be complete and centered in its own equal square with empty transparent gutters between every bounding box. Entire stems, crowns, leaves, tips and trunk bases visible. Do not crop any part, no touching neighbors. Top left: mature, irregular, broad-canopied green-gold honey locust street tree with some daylight visible between clumps of foliage and a single tall trunk; top middle: a graceful coastal fan palm with a slightly curved tan trunk and long feathered olive-green fronds; top right: tall slender Lombardy poplar with a narrow, elongated crown and a visible bare trunk. Bottom left: a distinctive multi-branched Mojave Joshua tree with clustered spiny yucca heads and rough forked trunks; bottom middle: wide low rounded sagebrush with silvery olive leaves and a little exposed bark; bottom right: a stand of warm oat-colored dune grass, many uneven blades, feathery seed heads. All six in the same softly overcast side lighting suitable for game-world color grading, recognizable silhouettes and natural color, crisp large-scale detail. Orthographic side profile at plant height. Transparent background with real alpha through foliage. No backdrop, ground plane, cast shadows, horizon, captions, letters, borders, watermark or symbols. Thought of as a natural-history photographer's set of cutouts for a realtime game engine.

### District floors

[Coast](../src/landscape/coast-ground.webp), [dock](../src/landscape/dock-ground.webp) and [mesa](../src/landscape/mesa-ground.webp)

Game texture atlas, one long 3:1 landscape image divided into three equal square material tiles arranged side by side with no gaps. Perfectly overhead orthographic photogrammetry of actual ground, uniform diffuse overcast light. Left tile: coastal dune meadow surface mixing sandy soil with short irregular clumps of muted green and straw coastal grass and dry leaves. Middle tile: weathered muted slate-blue industrial concrete hardstand, faint patched aggregate, thin worn cracks and tar seams, realistic sparse small stains. Right tile: warm red ochre hard-packed gravel and dust with scattered fine pale pebbles and rough tire-worn striations, Mojave desert rally track surface. Texture scale each tile covers about six by six metres. Each square independently tiles on all four edges with smooth continuity. Aim for mid-tone natural color and soft low contrast, attractive at driving speed, no big holes, junk, markings, painted lines, objects, labels, lighting gradients, border or watermark. PBR albedo material only.

### Rally road

[Gravel](../src/landscape/rally-gravel.webp)

Create an original seamless photorealistic game material texture of a dry, compacted gravel rally road in a warm desert, perfectly orthographic top-down, square UV texture, full square is road (no road edges in frame, no sky or objects). Faded pale taupe/grey limestone gravel, earth and subtle pale clay dust, compacted slightly smoother and darker in two broad parallel multi-lane bands running vertically from top to bottom, faint braiding of tire tracks, aggregate chips and scattered little pebbles. Realistic worn outdoor motorsport gravel surface, matte under flat neutral daylight, evenly lit with no baked shadows, no harsh contrast. Tiles seamlessly in the driving direction, top and bottom identical. No paint, asphalt, text, borders, markings or logos.

### Pit-lane mirror

[Pit-stop still](../src/cinematic/pit-mirror.webp)

Original still from a romantic adult motorsport film, an intimate, tasteful reflection in a wide rectangular automobile rear-view mirror of two fully grown adults in their early thirties sharing a brief mutual kiss during a night race pit stop. Tight on the mirror, faces in soft warm silhouette, brows and noses and lips seen in side profile, subtle genuine body language from both. The woman wears a dark streetwear jacket, no identifying details, the man is a driver in a collar, car is parked. Warm amber garage lights outside the glass fall into a very dark teal blur, shallow focus, low warm edge light defining the profiles, convincing practical cinematography, unrecognizable fictional people, no writing, no logo. Compose for a wide 2:1 game interlude that crops landscape on a phone, mirror and both faces central, believable automotive detail. Faces in silhouette so the scene can stand in for any driver/co-driver pairing.

### Rivals at the flag

[Sable](../src/cinematic/sable.webp), [Jules](../src/cinematic/jules.webp) and [Noor](../src/cinematic/noor.webp).

Photorealistic cinematic triptych for the opposition crew in an original arcade night-racing game. One landscape image with three equal vertical edge-to-edge editorial portraits side by side, exactly one distinct fully grown woman age 29 to 36 per panel, each framed head to upper thighs with her complete head within the upper fifth of her own panel. All three are attractive, relaxed, confident adult professional Motorsport personalities at a closed city street meet, contemporary fashion, natural skin texture, anatomy and eyes, no celebrities. Left, Sable, a dark-skinned Black woman with long neat braids, silver hoop earrings, a muted gold sport bikini top under an open olive pit jacket, leaning on an olive rally hatch. Centre, Jules, a freckled fair-skinned adult auburn-haired woman with a choppy shoulder-length haircut, wearing a black fitted mechanic's tank with violet waistband, arms comfortably resting on the rear of an endurance coupe. Right, Noor, an olive-skinned adult woman with dark wavy shoulder-length hair, wearing a white zip-up racing top partly open over a plum swim top, carrying a helmet beside an electric-blue superbike. Each woman looks toward the viewer. Warm-cool practical street lighting, out of focus track lamps and adults in background, film-grain cinematic realism, coherent photographic set with a stylish individual sense of character. Absolutely no text or logos, no panels overlaid, no border, no vertical gap. Exactly three equal columns.

## Playable street meet and boarding artwork

The [crowd plate](../scripts/art/meet-crowd.webp) appears behind the rendered rolling cars. The new [grid cutouts](../src/cinematic/walk-sable.webp), [walking and boarding poses](../src/cinematic/gait-sable.webp) and [front-passenger photographs](../src/cinematic/boarded-sable.webp) follow the same fictional cast. Gameplay loads one passenger’s boarding assets when selected. The following ImageGen briefs use the Sable, Jules and Noor cast sheet as a representative example. Each character’s gait and cabin use her own reference.

| Co-driver | Street meet | Walk and board | Front passenger seat |
| --- | --- | --- | --- |
| Mira | [Grid](../src/cinematic/walk-mira.webp) | [Poses](../src/cinematic/gait-mira.webp) | [Cabin](../src/cinematic/boarded-mira.webp) |
| Vega | [Grid](../src/cinematic/walk-vega.webp) | [Poses](../src/cinematic/gait-vega.webp) | [Cabin](../src/cinematic/boarded-vega.webp) |
| Hana | [Grid](../src/cinematic/walk-hana.webp) | [Poses](../src/cinematic/gait-hana.webp) | [Cabin](../src/cinematic/boarded-hana.webp) |
| Sable | [Grid](../src/cinematic/walk-sable.webp) | [Poses](../src/cinematic/gait-sable.webp) | [Cabin](../src/cinematic/boarded-sable.webp) |
| Jules | [Grid](../src/cinematic/walk-jules.webp) | [Poses](../src/cinematic/gait-jules.webp) | [Cabin](../src/cinematic/boarded-jules.webp) |
| Noor | [Grid](../src/cinematic/walk-noor.webp) | [Poses](../src/cinematic/gait-noor.webp) | [Cabin](../src/cinematic/boarded-noor.webp) |

The player uses a separate [driver pose sheet](../src/cinematic/gait-driver.webp). The artwork for this sequence used built-in ImageGen. The reference portrait or grid cutout specifies the character for each pose and passenger-seat brief.

### New co-drivers

A single production-ready game cast texture sheet, photorealistic, landscape 3:2. Match the three distinct adult female racing co-drivers in the supplied reference EXACTLY: left Sable, braided Black woman in olive cropped jacket, gold racing top, olive cargo trousers and boots; middle Jules, redheaded mechanic, black tank top, coveralls tied at her waist, boots; right Noor, dark wavy hair, fitted ivory motorcycle jacket, dark motorcycling trousers and boots, holding her helmet at her outer hip. Show all three complete people head to sole, in separate thirds, well separated by clear air, same foot baseline and scale. Natural relaxed stance, face forward, individual slight waist turn, arms near body; all individually recognizable. Photographic realistic anatomy and clean contact-ready shoes, overhead warm paddock lighting and faint cool blue rim. Genuine transparent background, no environment, no cars, no floor, no text. This will be divided into three vertical full-body sprites for a racing-game paddock.

### Walk and board poses

Deliver a single photorealistic, wide horizontal animation sprite atlas on genuine transparency, containing exactly FOUR full-body poses of the SAME adult racing character, one pose centered in EACH of four even columns, each separated by ample clear air. Show the character in strict SIDE PROFILE facing screen RIGHT in every frame, with complete heads, shoes, and fingers visible. These are photographic VIDEO GAME animation frames, NOT portraits. Match same identity, head, hairstyle, outfit and shoes across poses. #1 walking heel strike, left leg well forward/right leg behind, opposite arm swing; #2 passing mid-stride, upright feet passing below hips, one heel up; #3 reverse stride with RIGHT leg forward/left leg behind and arms swapped; #4 distinctly LOWER crouched, head ducked, knees bent and hips back, one hand bracing as they slide sideways onto a passenger seat. All heels share one horizontal ground baseline, character size SAME in all four, reduced crouched height in frame four. Clean realistic photographic motion, credible feet and knees, gentle warm industrial lighting with a subtle cool rim. Transparent background, no floor, shadows, scenery, props, letters, badges, guides or text. No vehicles or seats drawn. The four figures MUST be separate and must not touch.

### Meet crowd

Wide cinematic 16:9 original racing-game movie establishing photograph: after dark outside an open concrete pit garage on a lively closed street. A diverse group of twelve stylish adult women in their late twenties and thirties, talking, leaning on the track barrier, laughing and watching the arrival, a few adults further back. Distinct personalities and confident natural candid poses. Some sport colorful cropped race jackets and swimwear tops with cargo trousers, others denim, motorsport overalls or motorcycle gear. A low silver supercar with amber headlights and a dark scarlet coupe next to the open bay. Camera shoulder height with foreground left bumper for depth, a natural opening in the group at center, faces correctly scaled and readable in center for mobile crop. Realistic late-night editorial photography, overhead amber industrial fixtures, steel-blue spill from the bay, wet asphalt reflections, believable shadows, human skin texture. No text, logos, illustration or celebrity likeness. One continuous environment, not a collage.

### Front passenger seat

A single photographic cinematic interior insert for a street racing game. We are inside a parked left-hand-drive sports car at night, camera at the seated driver's eye on the LEFT, looking toward the adult woman co-driver seated in the RIGHT front passenger sport seat. MATCH the reference woman's exact face, adult age, hair, outfit and skin tone. Show her realistically seated and buckled in, one hand just finishing the belt latch, turning to make eye contact with driver with a tiny natural smile. Correct belt from her OUTER RIGHT shoulder down to her INNER LEFT hip, proper passenger headrest and real side window. Matte charcoal cabin, subtle copper stitching, ambient blue/amber light from a lively race grid visible outside, natural face detail, unbranded. Strong 40mm film composition, medium upper-body framing, her eyes and belt both near center for a portrait crop. ONE clean wide 16:9 still. No lettering, no driver visible, no exterior of a different car, no logos, no illustration.

## Meridian Reserve and Kite Two

The bank edit ends on approaching patrol lights. At the parked vehicle, the courier’s bag and clothing match the outdoor footage. Camera motion reveals the floor and columns of a photographed garage. The performers reach for the handles, step across the sills and sit. The same costumes and bag continue to the helicopter at extraction. The six grid portraits use individual facial landmarks and five expression poses. Rebuild their speech shapes with `python scripts/bake-crew-speech.py ffmpeg` (requires opencv-python).

Rebuild with Node.js, Playwright Chromium, FFmpeg, and Python with Pillow and NumPy. Run the following from the repository root. The last step also creates matching fallback frames and smaller phone editions. The checked-in voices can be rebuilt independently with `python scripts/bake-getaway-voices.py PATH_TO_KOKORO_CACHE`.

```sh
python scripts/bake-airframe.py
node scripts/capture-getaway.mjs ffmpeg pickup
python scripts/score-getaway.py ffmpeg pickup
```

The bank, waterfront and helicopter location plates were generated with OpenAI ImageGen. The bank uses live geometry for the counter, cash, bag, crew and glass exit doors.

### Reserve hall

[Bank environment plate](../src/cinematic/meridian-hall.webp)

> Cinematic matte painting for a grounded original 3D crime drama set. A single wide straight-on eye-level photograph of the rear wall of a grand fictional art deco downtown bank hall after hours. Heavy green-veined travertine, fluted pilasters, amber brass teller grilles with dark windows, geometric warm practical lamps, central twin frosted-glass doors, subtle red alarm reflections at the far edge. A worn architecturally coherent 1930s public interior photographed on 35 mm film. Horizon level; the wall meets the dark marble floor at the bottom fifth. Broad framing of the whole wall from 12 metres away. Unoccupied environment plate for moving 3D actors. No people, signs, text, legible logos, vehicles, cash, vault mechanisms or diagrams. 16:9 landscape.

### Waterfront apron

[Waterfront environment plate](../scripts/art/kite-apron.webp)

> Cinematic exterior night matte plate for an original 3D urban action game. A wide eye-level 35mm photograph looking ACROSS an unoccupied night-time rooftop emergency landing apron across a narrow inlet towards an industrial waterfront city. Camera 1.4m above the rooftop. Distant block of lit real brick warehouse windows, rooftop cooling towers, antenna masts with tiny red lights and a dense blue-hour skyline across the water. Light mist, restrained amber practical bulbs and blue cool night ambient, tactile dark wet tar and concrete. Straight horizon at 43 percent height. Near ground plain and open across entire lower 45 percent for a 3D game team to composite characters and a helicopter. No people, aircraft, vehicles, helipad markings, text, logos or typography. Quiet cinematic contemporary American port city at night. Wide 16:9 landscape, photoreal, deep rich but readable shadows.

### Kite Two airframe

[Isolated aircraft with an open cabin](../scripts/art/kite-airframe.webp)

> A photorealistic isolated utility helicopter airframe, studio cutout on genuine transparent background. Wide, strict right-side profile, helicopter NOSE pointing to the LEFT of the image, tail to the RIGHT, landing skids level on an invisible floor, entire tail and both skids in frame. A contemporary twin-engine civilian rescue helicopter with an understated dark olive green and charcoal fuselage, narrow ivory cheatline, believable riveted weathered painted aluminum skins and rubber seals, dimensional panel lines and fasteners, realistic dark panoramic cockpit glazing, metal skids. Large STARBOARD SLIDING CABIN DOOR FULLY OPEN, revealing a very clearly visible dark rectangular passenger doorway in the MIDDLE of the airframe with a warm overhead bulb, dark tan seats and empty doorway. The sliding door panel is parked aft. MAIN ROTOR BLADES REMOVED for rigging, retain the short mast and hub. Keep the vertical tail and shrouded tail rotor. No ground, shadow, people, insignia, logo, letters or brand. Cool cinematic night key light from top left, soft warm reflections around the doorway. Beautiful grounded actual aircraft anatomy, no illustration, no model-toy look. One full airframe at high resolution and side-on, around 85% of image width.

The pickup has a modeled skid step and cabin sill. Both crew members climb them in sequence. The lookout offers a hand as the courier lifts the duffel through the opening. The sliding door passes in front of the cast after they are aboard. The cabin uses an original ImageGen texture for the quilted wall and folding seats. [Cabin interior plate](../scripts/art/kite-jumpseats.webp)

### Mercer party and the Marlow Hotel

Four original ImageGen location plates frame the animated cast. The front and reverse angles show opposite curbs of the same meet. The hotel doors open onto a warm lobby. The filmed cast shares the space with a modeled reception desk, brass bell, ledger and numbered key.

- Wet brick railway arches, DJ equipment, string lights and an open foreground for the performers. [Railway arches](../src/cinematic/mercer-party.webp)
- The opposite curb with adult friends, parked cars, a corner diner and practical street lighting. [Reverse angle](../src/cinematic/mercer-curb.webp)
- The Marlow's brass canopy and open hotel entrance. [Hotel exterior](../src/cinematic/marlow-hotel.webp)
- A staffed reception desk and illuminated lift. [Hotel lobby](../src/cinematic/marlow-lobby.webp)

The finish scene uses the live cast and chosen vehicle from `src/street-film-stage.js`. A co-driver who wins with the player draws them in for a kiss. The camera follows them on foot toward the Marlow and fades at the entrance. The game plays the crowd voices, score, footsteps and dialogue locally.

The licensed night-race clip from *The Fast and the Furious* and its shooting script informed the cuts between the street, the people and the cars. [Movieclips reference](https://www.youtube.com/watch?v=pZZ60jrw6cg)

When a motorcycle needs service the mechanic walks onto the actual circuit, checks its fork or lever, then clears the wheel. The selected rider and passenger stay in the saddle. The optional kiss uses their live rigs and the same five-second service clock. The driver, Jules and the mechanic wear original street and work jackets mapped to their own Rocketbox characters.

## Mercer Public House

The back bar uses an original ImageGen image in [mercer-public-house.webp](../src/cinematic/mercer-public-house.webp). The tap handles, foot rail, stools, counter, guests and lighting are rendered in Three.js. Four walking performances blend by pace and distance. Rebuild the library with `python scripts/bake-walking-library.py 02_01.c3d 07_04.c3d 07_12.c3d 35_06.c3d`. Run `node scripts/bake-street-life.mjs --update-walks` to retarget those takes to the district pedestrians. The cheering crowd uses original rotations and performances baked from the game’s cast by `node scripts/bake-race-crowd.mjs`. [CMU walking take](https://mocap.cs.cmu.edu/subjects/02/02_01.c3d)

The pub and bank curb use reflection maps filtered from their original HDR panoramas. Rebuild them by running `scripts/bake-meridian-probe.mjs` with Node, the development server URL and either `meet` or `curb`.

The image generation prompt was

> Photorealistic natural production design, original location texture for a playable street racing game. A straight-on wide 16:9 elevation photograph of the rear interior wall of an intimate converted brick railway-arch pub at blue hour. Dark green glazed tile below waist height, worn walnut back bar and brass rails, amber backlit shelves of varied small glass bottles and tumblers in the center, framed vintage motor racing photographs on the left, unlettered old illuminated jukebox at the right, modest cool spill from the street. Camera square to the wall, architectural verticals straight. No foreground counter, tables, people, figures, cars, legible writing or brand logos. Fine tactile detail, warm wood, indirect practical lighting, balanced photographic exposure. Fully fill the image with the back wall. Keep the top of the bar worktop on that rear wall at 72 percent down the image. The game supplies live people, light and foreground furniture in 3D.
