# Ramayana | Make the first three chapters worth replaying

**Player review and development plan · 18 December 2026**

[Play the reviewed build](https://deba-maity.github.io/asphalt/ramayana/) · [Campaign plan](ramayana-campaign-plan.md) · [Chapter II measurements](ayodhya.md#timing)

**Start with the moment Rama makes the forest answer him.** He tests the string he has just repaired. The birds take flight. Something enormous answers from the dust. A stone takes the bark off the tree where Lakshmana stood. The next one is coming for you.

That would make me want the bow in my hands. In the current opening, Lakshmana tells me the brothers have already defended the sacred fire. I would much rather have been there.

This review covers the two-chapter release at `0ebe9ff` and the planned third chapter. The older deer prototype is a separate build. I propose starting Chapter I earlier with Tataka, preserving the current road as a checkpoint and finishing the wedding journey before Chapter II. The new scenes, controls, fights and budgets below are design proposals.

**Next build.** Give players one forest fight they want to retry and a short, fully acted meeting with Sita. Measure those on a modest phone before filling the forest with enemies or the court with guests. The [loading experiment](#measurements-from-this-review) suggests a larger win from deferring unused content than from stronger gzip compression.

| Where to start | What the review found |
| --- | --- |
| [Player’s priorities](#what-i-would-change-first) · [First ten minutes](#the-first-ten-minutes) · [Fight list](#every-encounter) | The fast Mithila run finished in 9:45 with only 4:24 in control. Let players fight the battles the opening currently looks back on. |
| [Entrances and faces](#people-and-places) · [Movement](#movement-and-combat) · [Dialogue](#speech-and-silence) | The roll can fail beside cover. Most measured speech gaps were close to half a second. Let a player sidestep and let the actors vary the pace. |
| [Combat and lighting](#how-to-build-the-encounters) · [Browser and phone](#browser-and-phone-plan) · [Build order](#build-order) | One first visit to the archery range stalled for 8.57 s. Deferring unused assets saved 17.65 MB on the Chapter II opening in a local test. Tackle both problems separately. |

## What I would change first

| Priority | As a player | What would convince me |
| --- | --- | --- |
| 1 | Let me earn the reputation people say Rama has. | I intercept a stone, miss the next one, read the dust and change position. An hour later I can explain why the shot worked. |
| 2 | Trust me with the camera and my feet. | I can look back while running, roll past danger, crouch behind roots, clear a low log and draw again without wrestling the view. |
| 3 | Make the family worth fighting for. | I can tell the brothers apart in silhouette. Sita has already made a decision before anyone tells me her name. A listener can break my heart without speaking. |
| 4 | Give me reasons to notice the world. | I find a path by its sound and recognise the same street under completely different circumstances. Turning off the trail still leaves a playable game. |
| 5 | Make a second attempt cheap. | I can retry the phase I lost without rewatching a speech, redownloading the area or losing the assist settings I chose. |

The useful lesson from [Hidetaka Miyazaki on Elden Ring](https://blog.playstation.com/2022/01/28/an-interview-with-fromsoftwares-hidetaka-miyazki/) is freedom over **how** to meet a challenge. Give me elevation, cover, a close dodge or a carefully held shot. The story can still arrive at the same outcome. The [God of War combat team’s first-boss breakdown](https://blog.playstation.com/2018/08/16/fighting-a-god-behind-the-scenes-of-god-of-wars-first-boss-battle/) makes a good case for testing one enjoyable exchange in rough animation before spending heavily on spectacle. Here the central exchange is **read the threat, move, draw, release, see the world react**.

### What I would keep

- The wedding, the separate saves and Ayodhya’s revisit menu. Keep the two unsuccessful claimants in Janaka’s recollection and let the player feel how little effort the same bow costs Rama.
- The water bearers’ road, the false chariot tracks, Guha’s crossing, the hut, the empty city and the sandals. They show what the brothers stand to lose. Give the water, the wood and the people credible responses to the player’s actions.
- The humour in Dasharatha remembering Rama bringing a mango branch to court. Let Bharata listen to a potter with that same patience at the end. That is a more satisfying reward than a badge.

### How long I want to play

| Route | Current automated result | Proposed minutes of meaningful control to test |
| --- | --- | --- |
| I · Mithila | HD keyboard walk via pontoon **17:17 elapsed, 11:58 control**. Touch sprint via stepping stones **9:45 elapsed, 4:24 control**. | **38**. Tataka 6, ritual defence 8, ford and city 7, court and bow 5, households 8, journey home 4. |
| II · Ayodhya | HD sprint **46:09 elapsed, 20:16 control**. Touch walk **81:50 elapsed, 55:01 control**. | **38**. Village defence 4, city and rescue memory 5, leave the palace 4, Tamasa and Ganga 6, forest and cottage 7, king’s memory 3, Bharata’s return and reunion 6, regency 3. |
| III · Dandaka | Planned. | **45**. Viradha 7, the wandering years 5, making a home 7, the cottage attack 4, army and commanders 10, Trishira 4, Khara 8. |

These are design budgets for a first clear. The [older 52–55 minute Mithila runs](ramayana-campaign-plan.md#archived-runs) included music and puzzle tasks that have since been removed. Keep the six-hour minimum and the campaign plan’s longer target of 7 h 30 min of required play in view. The gap in I is substantial. Spend extra time on encounters and decisions that survive a sprint test. If the households section cannot earn eight minutes, shorten it. Do not stretch distances or make people wait for a procession. Keep a second clock for film and a third for loads and menus.

### Where I would put the controller down

**The biggest issue is what the hands are doing.** Of 717.8 seconds on Mithila’s control clock, 698.6 fell between setting off towards a destination and the next scene, objective or activity. That is about **97%**. The touch sprint had 250.5 of 264.2 seconds in those intervals, about **95%**. These intervals include navigation and approaches. They do not measure boredom. The [automated player](../tools/mithila/promise/play.cjs) knew the path and hit the practice boards and sluice immediately. The result shows how completely traversal dominates a clean run.

| Evidence from the current build | Change I would feel |
| --- | --- |
| Entering practice produced gaps of **8.24 s** in HD and **8.07 s** in Smooth touch between browser observations. Three straw hits and the sluice are the four recorded shots on both routes. | Present the controls in Rama’s hands. Let me try an ordinary shot in the forest before the first dangerous one. Keep the range off the main path for coaching, with an earthen backstop and spectators outside the sightline. |
| Walking from the pontoon to the sluice took **54.9 s**, leaving the sluice for the last ford conversation **81.3 s**, and walking to the blue silk after the first city exchange **92.9 s**. The test already knew where to go. | Open the garden sightline from the gate. Let me follow blue cloth reflected in water, or spot a quicker raised path. Keep the sluice if the water visibly falls, debris moves and a person actually crosses. Cut an empty stretch before adding another errand. |
| In the [Ayodhya keyboard route](evidence/ramayana/ayodhya.json), **40 of 88** objective intervals had under ten seconds of recorded control. The walking touch route had **16**. The audience with the king recorded about **2 s of control and 71 s directed** at a sprint. | Remove the walk-to-marker prompts between adjoining speeches. During the mango story let me find the branch, look at the father, or continue to the balcony. Let Kaikeyi’s memory take over at the word “boons”. |
| From the Ingudi tree through the end, the last **19** intervals measured **2:48 in control / 7:02 directed** at a sprint, **8:14 / 7:05** walking. | As Bharata, recognise the flattened grass, have the army halt and follow the signs the brothers left. Let me put down the weapons and approach on foot. Give the reunion room to play. At the petition, let me see the stranded families, choose my route and witness the result. |

Both Mithila runs used the local release in windowless Chromium with no scene skips. Elapsed time runs from the title test through the ending, including setup after the menu, transitions and test overhead. Ayodhya uses [journey time](ayodhya.md#browser-playthroughs) with setup and testing pauses removed. Neither measures a human first clear. The long walks are elapsed times between route events. The Ayodhya split uses differences in the two game clocks between consecutive objective markers and the ending. Several scenes can share one interval. These are different routes and paces. Sightseeing, waiting, retries and skip habits will change them.

## The first ten minutes

**A playable opening for Chapter I.** Times start on the first usable frame and describe a first attempt. The player can move sooner. A quick player never has to wait for a clock.

| Time | What I see and do | How it teaches me |
| --- | --- | --- |
| 0–15 s | Rama replaces a frayed binding on his travelling bow. Thumb checks the serving. I turn the camera as he rises. Lakshmana catches a loose arrow without looking round. | Hands, weight and brotherly familiarity before an introduction. Movement dissolves the close framing. |
| 15–50 s | Two paths around a fallen trunk. Crouch under the roots for cover or vault to open ground. Vishvamitra gives the warning about Tataka as we walk. | The place teaches movement. A still branch and a patch of circling dust tell different stories. |
| 50–90 s | I draw and let the string ring. Birds lift. A stone breaks a sapling. I move out of the next arc or shoot the rock apart. | First incoming danger. An early miss damages cover and teaches recovery. No compulsory target score. |
| 1:30–4:00 | Tataka throws up dust. Watch her shoulder before a throw, then read ripples in puddles and stones bouncing. Lakshmana calls one flank. The sage’s warning changes the stakes. | Show the same danger once in full view before obscuring it. A hard-of-hearing player gets an equivalent directional cue. |
| 4:00–6:00 | The brothers’ counterattack leads into the invisible assault. Draw, listen, turn and shoot through the dust at the right moment. The final charge gives a clear line. | A perfect intercept buys an opening. A dodge gives a slower second chance. Both work. Retry here after a late defeat. |
| 6:00–8:00 | The dust settles. See where the stone lodged. A bird tentatively resumes its call. The morning light changes. Learn to neutralise an invoked weapon with Vishvamitra. | Rest, story and a new skill with no inventory screen. Save here. |
| 8:00–10:00 | Approach Siddhashrama. Choose a clear line across the ground or the terrace. A short passage of changing shadows carries the watch to the sixth day. Smoke flattens against the wind. | I choose my firing position before the menace arrives. The next encounter tests protecting something outside myself. |

The loud bowstring, dust, stones and use of sound come from [Bala 26](https://www.valmikiramayan.net/utf8/baala/sarga26/bala_26_prose.htm). The binding, route, terrain cues, exact timing and staging are original. Give Tataka her [history and curse](https://www.valmikiramayan.net/utf8/baala/sarga25/balasans25.htm) before the confrontation and Rama’s hesitation during it. He receives the extraordinary weapons [after this fight](https://www.valmikiramayan.net/utf8/baala/sarga27/bala_27_prose.htm), then learns [how to neutralise them](https://www.valmikiramayan.net/utf8/baala/sarga28/balasans28.htm). No elemental attacks in the tutorial.

### The first fight on the ground

Block this out with plain shapes before modelling the forest. Test the same space in both directions. The player turns to follow Tataka and must recognise the route back.

```text
                Broken ridge · first throw
             /                              \
    High bank                                Dust track
    Clear long shot                     Short flank shot
         |                                    |
   Fallen trunk —— pool with visible ripples —— split tree
   Vault over      open interception lane       first cover
         |                                    |
   Root arch —— Rama and Lakshmana at the fork —— dry path
                         |
                    Vishvamitra
```

**Test one decision.** Start with 1.2 seconds from the visible wind-up to release and another 0.7 seconds of travel to the fork. Once the throw leaves her hand, its path is fixed. A late dodge still works. A clean intercept showers the ground with grit and leaves time to draw at her shoulder. A cautious player can use the tree instead. Its first hit strips bark. The split warns that the next hit will break it. Leave the dry route open.

**Change one fact on the second exchange.** She steps off the ridge. The bank loses its clean sightline while the pool reveals her crossing. That makes moving valuable without a glowing destination. If players stay put to shoot, see whether the new angle is actually better before forcing them out. Tune these starting times with touch and mouse separately. Keep the final threat timing consistent across devices.

## Every encounter

Use the linked Valmiki Ramayana translation as the continuity reference. Other tellings differ. The middle column identifies the event and who acts. The last column is a game adaptation. Include actions remembered later in the epic, identify uncertain placement, and keep practices, hunts, warnings and tests of strength distinct from battles.

### I · The road to Mithila and the wedding

[Rama’s early hunts with Lakshmana following](https://www.valmikiramayan.net/baala/sarga18/balasans18.htm) can inform their easy coordination. Start at the forest so a separate childhood lesson never delays the first fight.

| Order | Story and source | What I get to play |
| --- | --- | --- |
| 1 | **Tataka**. [Bala 26](https://www.valmikiramayan.net/utf8/baala/sarga26/bala_26_prose.htm). Rama counters her stones and disables her arms. Lakshmana strikes at her ears and nose. She vanishes, renews the attack and falls to Rama’s arrow. | The opening above. Show Lakshmana moving into the gap the player creates. Frame the consequence from the brothers’ faces. Make the invisible attack fair even with sound off. |
| 2 | **Siddhashrama**. Both brothers guard Vishvamitra’s rite. On the sixth day Rama drives Maricha away alive with Manava, kills Subahu with Agneya and scatters the remaining force with the wind weapon. [Bala 30](https://www.valmikiramayan.net/utf8/baala/sarga30/bala_30_prose.htm). | Cover the altar from two approaches as Lakshmana. Switch on the brothers’ exchanged look. As Rama, break Maricha’s dive, lead Subahu through smoke, then read the wind and disperse the attackers. Each release changes the space. Maricha must survive. |
| 3 | **Shiva’s bow**. After [the journey to Mithila](https://www.valmikiramayan.net/utf8/baala/sarga31/bala_31_prose.htm), Janaka tells of [earlier failures](https://www.valmikiramayan.net/utf8/baala/sarga66/bala_66_prose.htm). Rama [lifts, strings and breaks the bow](https://www.valmikiramayan.net/utf8/baala/sarga67/bala_67_prose.htm). | Preserve the failed lifts and the player’s lift and draw. Show stone dust at the base when the first prince strains. Rama lifts it on his first breath. Sell the break through startled faces, a falling garland and a momentary loss of sound. No score. |
| 4 | **Parashurama**. After [the wedding](https://www.valmikiramayan.net/utf8/baala/sarga73/bala_73_prose.htm), [the party is stopped](https://www.valmikiramayan.net/utf8/baala/sarga74/bala_74_prose.htm). Rama strings Vishnu’s bow. Parashurama elects to lose his earned heavenly realms and retain his freedom of movement. [Bala 75](https://www.valmikiramayan.net/utf8/baala/sarga75/bala_75_prose.htm) and [76](https://www.valmikiramayan.net/utf8/baala/sarga76/bala_76_prose.htm). | Keep the wedding’s last shot. Offer **The road home** as a playable coda. Hold steady while wind strips leaves from the canopy. Wait for his answer. Guide the shot away from him. The storm dies. No health bar or invented duel to the death. |

**A different kind of discovery.** On the way to Mithila, let the road pass the hermitage in [Bala 49](https://www.valmikiramayan.net/utf8/baala/sarga49/bala_49_prose.htm). Ahalya becomes visible. The brothers bow to touch her feet and she offers water. Use the reflection in the vessel to reveal the extraordinary shower of flowers overhead. Let the player linger for the reunion with Gautama. Keep this moment distinct from Sita’s entrance, where a few jasmine blossoms have a simple, physical cause.

**A weapon history worth following.** Start with an ordinary bow. Leave Shiva’s broken bow at Mithila. Rama [relinquishes the challenge bow](https://www.valmikiramayan.net/utf8/baala/sarga77/bala_77_prose.htm). Show the brothers collecting [Varuna’s gifts at the teacher’s house](https://www.valmikiramayan.net/utf8/ayodhya/sarga31/ayodhya_31_prose.htm) in II. Make [Agastya’s presentation](https://www.valmikiramayan.net/utf8/aranya/sarga12/aranya_12_prose.htm) in III recognisable when Khara shatters Rama’s first bow in that battle. Give each appearance a distinct grip, silhouette and string tone. Resist inventing a chain of ownership to explain every reference to Vishnu’s bow.

### II · Exile, loyalty and restraint

| Place | Story and source | What I get to play |
| --- | --- | --- |
| Before the coronation | **The brothers defend a settlement.** [Ayodhya 1](https://www.valmikiramayan.net/utf8/ayodhya/sarga1/ayodhya_1_prose.htm) mentions Rama’s battle experience. In [Ayodhya 2](https://www.valmikiramayan.net/utf8/ayodhya/sarga2/ayodhya_2_prose.htm) citizens describe the brothers going together to defend settlements and Rama checking on people after returning. No specific enemy, date or named battle is supplied. | Open II with a four-minute composite, clearly placed earlier in their royal service. As Lakshmana, hold a lane while families cross. Signal Rama to take high ground, switch to him and break the archers’ line without shooting through the carts. Ride back, dismount and check on a potter. Later we recognise that family on the coronation road. These tactics and people are original. |
| Palace | **The two boons**. [Ayodhya 9](https://www.valmikiramayan.net/utf8/ayodhya/sarga9/ayodhya_9_prose.htm) recalls Kaikeyi saving Dasharatha in battle. This is their past. | As Manthara reminds her, match Kaikeyi’s fingers gripping a cushion to a hand gripping a chariot rail. Play a 60–90 second rescue as Kaikeyi. Watch for incoming volleys, use wreckage as cover, reach the king and get him clear. The rail, route and timing are inventions. Return on the same grip. She earned those promises. |
| Exile | [Lakshmana offers to fight](https://www.valmikiramayan.net/utf8/ayodhya/sarga23/ayodhya_23_prose.htm). Rama refuses. | As Lakshmana, put down the weapon and take up the travel gear. Leave the palace by the street the player opened. Keep a short, optional moving-target lesson for players who started at II. |
| Rivers and hut | The brothers hunt [after the Ganga](https://www.valmikiramayan.net/utf8/ayodhya/sarga52/ayodhya_52_prose.htm) and [along the Yamuna](https://www.valmikiramayan.net/utf8/ayodhya/sarga55/ayodhya_55_prose.htm). [Lakshmana obtains an antelope](https://www.valmikiramayan.net/utf8/ayodhya/sarga56/ayodhya_56_prose.htm) for the hut ritual. | Keep the existing food and offering alternatives. Represent the Yamuna outing with a brief trail on the way to the hill. Read a hoofprint, judge wind and choose a safe line. Avoid three copies of the range. The fig and water paths are adaptations. |
| Chitrakuta | **The crow**. Sita recounts it in [Sundara 38](https://www.valmikiramayan.net/utf8/sundara/sarga38/sundara_38_prose.htm). She first tries to drive it away. Rama charges a blade of grass with the Brahma weapon after the attack. The crow seeks refuge and lives at the cost of its right eye. | Place it during the settled cottage days. Its exact day is uncertain. Begin with Sita’s point of view. As Rama track the swoop, then witness the pursuit, surrender and mercy. Save Sita’s private recollection for Hanuman in VII. The player will recognise a detail nobody else could know. |
| Bharata’s approach | [Guha prepares for possible conflict](https://www.valmikiramayan.net/utf8/ayodhya/sarga84/ayodhya_84_prose.htm). Later [Lakshmana sees the army](https://www.valmikiramayan.net/utf8/ayodhya/sarga96/ayodhya_96_prose.htm) and [Rama calms him](https://www.valmikiramayan.net/utf8/ayodhya/sarga97/ayodhya_97_prose.htm). | Cover the same ground from the other side. Spot the banner and the absent royal canopy, then lower the bow. Let the audience hear the breathing settle as the army waits. Bharata is family. Never turn this into a fight with him. |

Keep Dasharatha’s fatal mistake in the rain distinct from a reward for good shooting. Earlier Rama could identify a threat hidden in dust. Here the player learns what can happen when a sound is misunderstood. Let us carry the water and face the parents.

### III · A home in the forest

Open with a short bridge from the regency to the forest family. [Khara’s threat drives the sages away](https://www.valmikiramayan.net/utf8/ayodhya/sarga116/ayodhya_116_prose.htm). Visit [Atri and Anasuya](https://www.valmikiramayan.net/utf8/ayodhya/sarga117/ayodhya_117_prose.htm) before [entering Dandaka](https://www.valmikiramayan.net/utf8/ayodhya/sarga119/ayodhya_119_prose.htm). Let Sita recognise the fabric of her wedding as she tells her story. Walk out of a familiar forest into one where the birds have stopped calling.

| Order | Story and source | What I get to play |
| --- | --- | --- |
| 1 | **Viradha**. [Aranya 2](https://www.valmikiramayan.net/utf8/aranya/sarga2/aranya_2_prose.htm), [3](https://www.valmikiramayan.net/utf8/aranya/sarga3/aranya_3_prose.htm) and [4](https://www.valmikiramayan.net/utf8/aranya/sarga4/aranya_4_prose.htm). He seizes Sita. Rama’s arrows make him put her down. His boon defeats ordinary weapons. He carries both brothers. | Make arrows fall out in view. Break his spear, close with swords and switch to a paired escape when Sita calls. Lakshmana takes the left arm and Rama the right. Pin him, show the burial and reveal Tumburu’s release from the curse. Never waste minutes emptying an invulnerable health bar. |
| 2 | **A second encounter with Maricha**. In [Aranya 39](https://www.valmikiramayan.net/utf8/aranya/sarga39/aranya_39_prose.htm) he recalls charging Rama in animal form with two companions. Rama sends three arrows. Two attackers die and Maricha escapes. | Place the recollection during [the years of wandering](https://www.valmikiramayan.net/utf8/aranya/sarga11/aranya_11_prose.htm). The precise year is unspecified. Read the charge, find all three lines and release. The survivor recognises the bow’s sound from I. Preserve his identity reveal for his own account. |
| 3 | **Shurpanakha**. [Aranya 17](https://www.valmikiramayan.net/utf8/aranya/sarga17/aranya_17_prose.htm) and [18](https://www.valmikiramayan.net/utf8/aranya/sarga18/aranya_18_prose.htm). Show the brothers’ teasing, her attack on Sita, Rama’s intervention and Lakshmana’s disfigurement of her. | Play the interception. Keep the strike to her nose and ears in a brief directed cut. Stay with her shock, flight and [appeal to Khara](https://www.valmikiramayan.net/utf8/aranya/sarga19/aranya_19_prose.htm). No points, comic sting or repeated injury prompt. |
| 4 | **The first fourteen**. [Aranya 20](https://www.valmikiramayan.net/utf8/aranya/sarga20/aranya_20_prose.htm). Rama counters their lances and kills the fourteen sent to the cottage. | Spot the line of raised spears, sweep the formation to mark the incoming arcs, then release one volley and a counter-volley. All fourteen are visible or accounted for. This is a separate encounter from the army. |
| 5 | **Janasthana**. [Khara marches with 14,000](https://www.valmikiramayan.net/utf8/aranya/sarga22/aranya_22_prose.htm). [Rama sends Lakshmana and Sita to shelter](https://www.valmikiramayan.net/utf8/aranya/sarga24/aranya_24_prose.htm). [Khara’s opening barrage and the renewed assault](https://valmikiramayan.net/aranya/sarga25/aranyasans25.htm) precede Rama’s Gandharva weapon. | Lead Sita to the cave as Lakshmana. Switch back on a distant bowstring. Rama fights alone. Read standards through dust, open a lane, survive the encirclement and choose the moment to break the massed attack. Show the scale through retreating ranks and the changing sound of thousands of feet. |
| 6 | **Dushana and the commanders**. [Aranya 26](https://www.valmikiramayan.net/utf8/aranya/sarga26/aranya_26_prose.htm). Dushana sends forward five thousand of the army. He loses his bow and chariot and charges with an iron weapon. Mahakapala, Sthulaksha and Pramathi rush Rama. Rama answers the five thousand with five thousand arrows. Khara then commits twelve captains. | Disable the chariot. Step inside the heavy swing. The next trio present a trident, scimitar and axe at different ranges. Use the captains’ standards to anticipate the final massed volley. Represent the named leaders in this assault, with names readable later in the journal. |
| 7 | **Trishira**. He intervenes before Khara’s duel and strikes Rama with three arrows. [Aranya 27](https://www.valmikiramayan.net/utf8/aranya/sarga27/aranya_27_prose.htm). | Track a moving chariot across broken sightlines. Learn the three-shot rhythm, deny his next circuit and answer him on foot. Frame the first hit as a directed beat so a successful player never takes unexplained damage. |
| 8 | **Khara**. [He breaks Rama’s bow](https://www.valmikiramayan.net/utf8/aranya/sarga28/aranya_28_prose.htm). Rama takes up the bow from Agastya. Khara loses his chariot, [hurls the mace](https://www.valmikiramayan.net/utf8/aranya/sarga29/aranya_29_prose.htm), then [an uprooted sala tree](https://www.valmikiramayan.net/utf8/aranya/sarga30/aranya_30_prose.htm). | Let me survive the bow change, shoot apart the mace in flight, splinter the tree and make the decisive shot with Indra’s arrow. The dust becomes still. Sita and Lakshmana return. Stay long enough to see how the three look at each other. |

**Let the first arrow become five thousand.** The first time Rama shoots in the game, I can follow one arrow all the way to its mark. Here I find a clear line again, draw the same way, and release once. The camera stays by his shoulder as the sky fills. The first rank of shields tips, then a second and a third farther up the slope. The sound of impact reaches us in waves. Give me the camera in time to see Khara’s captains break from the dust. On Smooth, draw a few real shafts close to Rama and use layered moving silhouettes for the distant flight. The same successful shot resolves the attack on every device.

**Twelve captain names for the encounter list**, using simplified spellings from Aranya 26, are Shyenagami, Prithugriva, Yajnashatru, Vihangama, Durjaya, Karaviraksha, Parusha, Kalakarmuka, Hemamali, Mahamali, Sarpasya and Rudhiraksha. Reserve a full individual duel for the leaders whose fighting style changes the player’s decisions.

**Give these fights a reason.** Hear [the sages’ request](https://www.valmikiramayan.net/utf8/aranya/sarga6/aranya_6_prose.htm), [Sita’s challenge](https://www.valmikiramayan.net/utf8/aranya/sarga9/aranya_9_prose.htm) and [Rama’s answer](https://www.valmikiramayan.net/utf8/aranya/sarga10/aranya_10_prose.htm). Let a seemingly dangerous shadow become [Jatayu, a friend](https://www.valmikiramayan.net/utf8/aranya/sarga14/aranya_14_prose.htm). Give the player time to live at Panchavati before anyone threatens it. Let them choose the dry approach to the house during the rains, then recognise this ground when the lances come. The golden deer, Maricha’s death, abduction and Jatayu’s last fight belong to IV under the [campaign boundaries](ramayana-campaign-plan.md#chapter-plan). Kabandha and the encounter with Ayomukhi follow the search beyond that point.

## People and places

### Give each entrance a job

**Sita, about twelve seconds.** Use [the existing blue banner conversation](../ramayana/voices/procession.json) as the reason for the shot. Start on the wrong side of a blue silk panel. A needle passes through. Sita pulls a gold thread taut, secures the stitch and puts down the needle. The wind tugs the newly mended edge and the silk takes a different note. She recognises that Janaka has moved the banners before she looks up. She opens the screen so a child on the far side can see the procession. Return the camera to Rama with that same blue panel visible across the pool.

Let the flowers have a source. A gardener lifts a jasmine garland back onto its hook. The moving cloth brushes it. A few loose blossoms fall in the same wind that moves Sita’s hair, catch on the wet stone and drift apart in the pool. Sun scattered off the paving fills her eyes as she steps out of the shade. Keep her cheek, hands and dark braid clear against a quieter background. Let her pause the stitch if approached early. This is original staging for Mithila. Embroidery stays part of her life, never a sewing task.

| Character | First memorable action | A later payoff |
| --- | --- | --- |
| Rama | Press the serving of the bow with a thumb, hear the tension, then offer a calm nod. | The same thumb hesitates over the empty grip when Khara breaks his weapon. A quiet breath, then the familiar draw. |
| Lakshmana | Catch the loose shaft, test the fletching and notice the birds moving before Rama does. | At Chitrakuta, see how fast that vigilance can turn into a wrong conclusion. His bow hand relaxes last. |
| Vishvamitra | Let the brothers notice him because he stops walking. His hand goes still on the staff. | At the altar, a glance from the silent sage is enough. Keep his vow of silence through the watch. |
| Janaka | Watch him quietly straighten the cushion on the bow’s stand after the last claimant leaves in his recollection. | When the bow cracks he turns to Sita before looking at the pieces. |
| Bharata | He raises a hand to greet his street out of habit. Nobody waves back. | In Nandigrama that hand stops an official from interrupting a villager. |
| Jatayu | A shadow crosses the entire party, branches bow under his weight, then he addresses the brothers by family ties. | Remember the wing span and call when the brothers later find feathers. |
| Khara | A line of pennants disappears behind the bend. The chariot wheels stop one after the other. His continues. | Hear those same wheels go uneven just before the chariot fails. |

### Beauty, strength and acting

Use the [supplied Rama painting](../tools/mithila/reference/rama-profile.webp), [Hanuman’s description of the brothers](https://www.valmikiramayan.net/utf8/sundara/sarga35/sundara_35_prose.htm), [Sita’s description](https://www.valmikiramayan.net/utf8/yuddha/sarga48/yuddha_48_prose.htm) and [the existing art studies](mithila-sita.md). These guide identity. The styling below is a creative choice.

- **Rama.** Keep the swept curls, temple curl, gold beads, straight nose and firm chin. Round the transition from cheek to jaw at three-quarter view. Give the upper lid a real edge and catch light in the iris. In the range shot the upper arm reads like a ball on a narrow joint. Make the shoulder blade slide around the rib cage, carry the chest into the upper arm and test it at full draw. Keep the lower ribs and pelvis stacked.
- **Lakshmana.** Show the family resemblance in brow and nose. Give him a quicker gaze, slightly leaner athletic build, strong back and calves, and a more forward ready stance. Let both brothers look powerful in plain forest cloth. Avoid pinched waists, exaggerated hip tilt and rigid chests.
- **Sita.** Let the cheek lift the lower lid when she genuinely smiles. Let a half-smile fade independently of her eyebrows. Soften the jaw corner in profile, give the braid weight and keep a healthy, balanced stance. When she challenges Rama about exile, hold his eyes as she removes a jewel herself. Her confidence should survive with the jewellery removed.
- **Everybody else.** Give elders, warriors, potters and porters different proportions and ways of carrying weight. In the assembly, one guest steps back, another steadies a lamp, a third looks to Janaka. Reactions travel out from the sound. A worker puts the load down to talk and takes it up again after we leave. Give nearby people a job, a reason to stop and a believable way to resume.

**Four shots to fix first.** The guide diamonds overlay Rama’s back in the Mithila street. Hide points behind him and fade the near trail. At 1280 × 720 the trial almost crops Sita off the right edge. The wider 915 × 412 view leaves her room. Keep the bow and her reaction together at both aspect ratios. On the Ayodhya balcony, show the roofs Sita points to so the dialogue has a visible subject. When Bharata announces the death, clear the extra torso behind him and leave the brothers’ hands above the subtitles.

## Movement and combat

### How it should feel

[The current performer](../ramayana/mithila/space/performer.gd) already has a 5.65 m/s sprint and a 0.82 s roll. The roll checks up to 3.36 m of ground and refuses paths shorter than 2.4 m. That is a poor surprise beside a tree in a fight. Preserve the checks on drops, narrow stones and loads. In combat, if the full roll cannot fit, give a short planted sidestep toward safe space in the requested direction. If there is no room, show a brace and a clear response. Never dodge off a ledge or snap to an unintended direction.

| Intent | Suggested defaults | Why I use it |
| --- | --- | --- |
| Move, look, sprint | WASD, drag to look, Shift. Left and right sticks. Touch left to move and right to look, push farther to run. | Keep momentum through a turn. Test the current top speed against 6.2 m/s on open roads. Shorten empty routes first. |
| Roll or short evade | R, pad B, thumb button | Tap once to evade. A close dodge lets me stay near Viradha and aim as I recover. Animate shoulder contact, tuck the head, secure bow and quiver, plant a foot before pushing back up. |
| Crouch | C, left bumper, toggle by the touch stick | Slip past sleeping citizens, stabilise a shot from cover, read tracks. Lower the head, collision shape and camera together. Stand only with headroom. |
| Jump and vault | Q, right bumper, contextual touch button with an optional persistent button | Leap a small gap or vault a half-height trunk. The last planted foot determines takeoff. Keep actual airborne motion and a bent-knee landing. Show a walkable route too. |
| Aim and release | In combat hold right mouse to aim, draw with left, release to shoot. Left and right triggers on pad. Touch drag, release, slide into Cancel to lower. | Keep a short snap shot for interrupts and a committed draw for breaking an attack. Give the player a safe cancel. Preserve click-to-walk in peaceful exploration. |
| Focus and look away | Middle click, D-pad up, touch focus icon. V or right stick click recentres. | Optional soft lock, flick to change, release if the target disappears. Keep free aim for breaking lances. No perfect tracking of an invisible enemy. |
| Act or converse | E, pad A, named touch action. Preserve Space for familiar contextual actions. | Show the active verb. A held draw, skip, roll or jump must be released before it can confirm a new prompt. |

Test those bindings against every mode before adopting them. Offer remapping, left-handed touch, hold/toggle options, camera sensitivity, independent aim assist, larger captions, high-contrast danger cues and reduced motion. At 667 × 375, test 44 CSS pixel touch targets, extra separation around Skip, a movable aim zone and short prompts outside screen cutouts. Collapse the tutorial strip once understood. Always leave enough free right-thumb space to look. Offer automatic low vaults and a single press for a sustained draw. [Santa Monica’s accessibility examples](https://blog.playstation.com/?p=364812) are a useful reference for giving separate controls over these aids.

### Make the brothers play differently

Rama holds a steady aim while moving slowly. Perfect timing lets him send a counter-volley through an incoming attack. Lakshmana plants and recovers sooner, so he can move across a threatened line and protect someone. Give each a close guard and a short sword response when the story provides swords. In combat tap keyboard X, D-pad left or the stance icon to switch. Keep D-pad left assigned to fruit selection in the orchard. The aim and release inputs become guard and strike with the sword drawn. Never switch weapons just because an enemy crossed an invisible radius.

| What I notice | A patient response | A bolder response |
| --- | --- | --- |
| Tataka plants a foot and grit lifts off one side. | Take cover, follow the impact and shoot as she reappears. | Hold the draw out in the open and split the incoming stone. |
| Viradha lowers the spear point and has just let go of Sita. | Move sideways into clear ground and aim for the shaft. | Evade toward his outside hand and take the closer shot. When the swords fail too, follow the brothers’ coordinated grapple. |
| Dushana leans out of the chariot and a wheel drops into a rut. | Wait behind broken cover for the next pass. | Run across his firing line to attack the wheel. See how that changes the ground available for his later charge. |

Prototype the first throw with a 0.9 s readable preparation, a locked direction on release and at least one safe reaction from the starting position. Show the path with dust and a moving shadow. Give an early dodge a safe landing and a late, accurate intercept a longer opening. Tune these numbers by counting what people actually understand on a first loss.

### What makes another attempt interesting

1. **Fair danger.** An enemy plants, commits, then recovers. Use a readable silhouette and a unique sound. Mark offscreen threats by direction and shape. Limit simultaneous commitments. A close shot can interrupt a wind-up, a sidestep can expose a flank and an aimed shot can break the weapon. Every bad hit should be explainable in a replay.
2. **Impact.** The bow arm resists, the drawing shoulder rotates, the string snaps forward, fingers relax and the arrow stays where it landed. A stone cracks differently from bark or an iron fitting. Save brief camera emphasis for a decisive hit. Always keep the next threat legible.
3. **Mastery.** Learn interception in the forest, restraint at the altar, tracking on the river, prediction against a chariot and control of a whole line at Janasthana. On a replay try a new line of sight, counter the entire volley or use fewer shots. Put those challenges in the revisit menu. Leave the narrative save untouched.
4. **Failure.** On defeat show the threat that got through. Retry at the current phase with a loaded arena and inputs cleared. Keep a replay-intro option. Offer a longer warning or stronger aim assistance after repeated misses. Difficulty should change pressure, coordination and recovery opportunities. Respect the same ending on every setting.
5. **Discovery.** Hide the gold trail for a test. Can I find the palace by the banner reflected in the pool, recognise the river bend from the lookout and read the chariot tracks in mud? Put an optional memory, a better vantage or a different companion response on side paths. Use the travel map to situate Mithila, Ayodhya, Chitrakuta, Dandaka and Panchavati. Keep the local map for immediate navigation.

## Speech and silence

The current English takes are synthesized. The [directed dialogue routine](../ramayana/mithila/space/promise/walk.gd) normally adds 470 ms after a clip. [Road dialogue](../ramayana/mithila/space/kosala/conversation.gd) adds 390 ms. [Some scenes hold longer](../ramayana/mithila/space/kosala/journey.gd) for physical action. On the recorded Chapter II touch route, **171 of 199** measured line changes within a scene fell between roughly **0.38 and 0.61 s** of estimated quiet. A confession, a question and a joke can sound like the same exchange.

Estimates use consecutive line-start samples on the game’s film clock, adjusted for the first and last 10 ms audio windows above −42 dBFS in the original clips. The median was 0.50 s. Browser sampling and output latency limit precision. This measures timing, not acting quality.

### Catch unfinished lines before rerecording them

Two replies are at risk on the recorded Chapter II sprint. [The test](../tools/mithila/kosala/journey.cjs) logs a line once its timer passes 0.679 s. After that marker, only **0.57 s** of control remained before the next objective for [Rama’s reply under the great tree](../ramayana/voices/kosala-walk_deer-1.ogg), a **2.71 s** recording. At Nandigrama only **0.40 s** remained for [the final line about the jars](../ramayana/voices/kosala-walk_jars-2.ogg), a **2.37 s** recording. Both have audible energy almost to the end. [Starting the next scene](../ramayana/mithila/space/kosala/journey.gd) stops road speech. The clocks flag likely interruptions. Capture the actual audio output to confirm exactly which words are lost.

Let the next action begin immediately. Carry the end of a compatible line across the shot while the listener turns. If the next scene needs silence, start the exchange earlier or use a shorter take. Record each clip’s actual start, last audible word, end reason and subtitle dismissal. Test both food paths, sprinting, stopping, rolling into the trigger, opening the map and skipping. A started line should finish or have a deliberate interruption and recovery.

### Direct one conversation as a unit

Start with the [seven lines of “His father’s word”](../tools/mithila/kosala/verses.txt). Try this performance against the current one without changing the plot.

| Moment | Test direction |
| --- | --- |
| Rama asks what he has done. | Stay on Dasharatha. His lips part before he manages his son’s name. Let Rama see the answer first. |
| Kaikeyi gives the order. | Her first words come quickly, before the king can try again. Cut on his grip tightening. Never overlap two essential sentences. |
| “How long, Mother?” | Try a 0.18 s gap before the answer. She already knows. |
| “Fourteen years.” | Hold roughly 1.1 s. A bangle touches wood. The festival beyond the screen continues, suddenly very far away. |
| Rama accepts. | Have him turn to his father during the last phrase. Give back the camera while he is still looking at him. Keep movement available once the path is clear. |

Record a scratch scene with two people reacting to one another. Test the most important family exchanges with consenting performers before scaling up. With synthetic voices, render several deliveries in context, select by ear and have a fluent reader check names and cadence. Attach mouth shapes to audible consonants and vowels. Start a breath or a glance as the other person speaks. Keep the face alive after the voice stops.

Preserve silence with purpose. The long pause at the water offering gives Rama time to act. During a road interruption, remember the last completed thought, resume with a short pickup when safe and keep passed lines in the journal. Never restart a whole conversation because I opened the map.

**Sound should tell me where I am.** Give straw, wood, wet stone and iron their own impacts. [The range](../ramayana/mithila/space/promise/archery.gd) currently borrows leaf and stone footsteps. Keep the existing hoof contacts. Make river sound strongest at the pressure points between rocks, quiet in the lee of a boat. Use isolated calls from visible perches and gaps when wildlife scatters. Leave room for speech and attack cues on a phone speaker.

## How to build the encounters

**Keep Godot 4.7.2 and GDScript for the next playable test.** The [browser export](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html) uses WebGL 2 and the Compatibility renderer. This build runs single-threaded. Waiting on shader programs, transferring assets and staging too many characters at once will still cost time after a language change. Profile the fight before considering any rewrite.

### One encounter from start to retry

| System | First implementation | Break it deliberately |
| --- | --- | --- |
| Combat | Start with one rock, one attacker and the forest. Give each attack a wind-up, a committed direction, one active collision interval and recovery. The attack decision drives the animation, sound, camera cue and damage. Keep the simulation at a fixed step. | Strafe at the edge of the arc, roll late, interrupt early, take a hit while drawing. Each attack resolves once at 20, 30 and 60 rendering FPS. |
| Bow | Reuse [draw, release and flight](../ramayana/mithila/space/promise/archery.gd). The range predicts intersections with target planes. For a moving enemy, cast from the sight to choose the intended point, then sweep the arrow segment from the actual nock each physics step. Stop at cover. | Fire along a pillar with the camera looking past it. The arrow must hit the pillar. Test a moving target, simultaneous projectiles, a miss and a shot cancelled during a scene transition. |
| Body | Prototype a [directional blend](https://docs.godotengine.org/en/stable/tutorials/animation/animation_tree.html) for advance, strafe, retreat and turn. Keep the current rig. Blend the draw on the spine and arms. Lock the planted foot, correct the grip after the torso moves, and give the bow hand and string hand separate targets. | Compare a 180° sprint turn, left and right shots, crouch under a branch and a roll into a draw. Test barefoot, in both costumes, with a full quiver. Reject skating, floating, cloth penetration and hips that lead the chest unnaturally. |
| Camera | Extend [the orbit camera](../ramayana/mithila/space/world.gd). Aim over a shoulder. Pull back for two threats, slide sideways around trunks, fade intervening foliage and restore the player’s yaw. Keep the reticle and target visible during a shoulder swap. | Back against a wall and circle a tree with an arrow drawn. Look away as a scene begins. No stomach close-up, face clipping, aim snap or loss of movement when control returns. |
| Director | Record lead, entry pose, exit pose, camera, voice cues, required assets, checkpoint and outcome under a stable encounter ID. Finish and skip use the same one-time outcome. Save phase, role, arena changes and safe restart position. Clear held inputs on handoff. | Pause during a word. Skip during a camera move. Reload during a phase change. Verify the same flags, equipment and next objective. Neither mandatory dialogue nor damage starts behind a load screen. |

### Light, atmosphere and scale

Use the existing painted horizon, local light maps and [material-specific shading](../ramayana/mithila/space/pigment.gdshader). Give foreground, action and distance different values. Check a desaturated frame before adding effects. The threat, face and next route must read at phone size.

- **Silk and blossoms.** Feed [the banner shader](../ramayana/mithila/space/banner.gdshader), hair tips, foliage and falling blossoms one gust direction and start time. Anchor thread to the cloth and fingertips. Release a handful of petals at contact. Use a small pool of tumbling meshes close to the camera, clustered flower geometry farther away and a cheap ripple on the water. Give silk a narrow highlight and skin a broader one. Avoid covering eyes or aim cues with translucent particles.
- **The wedding.** Bake the steady glow into the floor and pillars. Drive a subtle warm response on hands and cheeks from one fire curve. Keep a cool dusk rim on the hair. One or two guests near the fire shield a flame from a gust. Reserve real shadow updates for the people who matter in the frame.
- **The monsoon.** [Rain, lightning and delayed thunder already exist](../ramayana/mithila/space/kosala/squall.gd). Make a distant flash briefly pick out the ridge behind the silhouettes. Let wet wood respond and leave deep shade under shelter. Offer a reduced-flash mode with steady sky illumination. Preserve readable threat cues without relying on a flash.
- **Janasthana.** Begin with three active attackers near the player, one attack committed at a time. Add distant standards, dust and animated ranks grouped by patch using [MultiMesh](https://docs.godotengine.org/en/stable/tutorials/performance/using_multimesh.html). Distant ranks never deal invisible damage. Promote visible approaching fighters into the active group before the first warning. Scale spectacle down before changing combat timing.

## Browser and phone plan

### Spend the first download on what the player can see

The [export script](../tools/mithila/promise/delivery.py), [page loader](../tools/mithila/promise/pages.html) and [game pack manager](../ramayana/mithila/space/promise/packages.gd) already split the game into packs, use gzip where worthwhile, check SHA-256 digests, retry failed chunks and mount content in stages. Ayodhya skips the assembly. However, the title screen starts fetching all eight road chunks before the player chooses. Ayodhya currently requires both shared packs.

Sizes below use decimal MB and count file bytes in the compact release. Browser transfer counters can differ because of HTTP compression, headers, which files are requested and caching.

| Package | Current MB | Local direct-to-II experiment, MB | What to change |
| --- | ---: | ---: | --- |
| Engine, title and small site files | 13.32 | 13.32 | Show a lightweight HTML menu, saved-location hint and Data Saver choice before speculative downloads. |
| Road | 38.19 | 29.08 | Keep shared heroes. Defer the river gate, road scenery, opening dialogue and full sage assets until their first use. Keep the face texture used by guests. |
| Festival | 31.88 | 30.82 | Move Mithila-specific speech and lighting off this route. More savings require leaner actors and guests. |
| Ayodhya | 16.23 | 8.75 | Keep all 36 lines for the first place, including the alternate route. Defer the remaining 301 by location. |
| **First Ayodhya path** | **99.62** | **81.97** | **17.65 MB deferred, about 18%**. This is still a large download for a phone. |
| Mithila assembly | 14.43 | — | Already excluded on this path. Keep it that way. |

Both chapters together occupy **114.05 MB**. Recompressing all 31 chunks at gzip level 9 instead of 6, then verifying decompressed bytes, saved **357,553 bytes**. Splitting to 1 MiB blocks at level 6 added about 109 KB. Smaller blocks can help retry cost. Raising the compression setting alone is a poor use of effort.

### Measurements from this review

**Network experiment.** Fresh, windowless Chromium sessions used a 915 × 412 touch viewport, 80 ms simulated latency and the same [opening and save test](../tools/mithila/kosala/launch.cjs). “Street” means the first saved street objective after an opening skip. Timings include the test’s fixed waits, including 8.36 s at the balcony. These are end-to-end route checks, not a stopwatch for the first interactive frame.

| Visit | Bytes reported by the browser through the street | Street reached |
| --- | ---: | ---: |
| GitHub Pages, 20 Mbps | 99.35 MB | 61.6 s |
| GitHub Pages, 5 Mbps | 99.35 MB | 181.1 s |
| Local original, 5 Mbps | 99.55 MB | 181.4 s |
| Local opening packs, 5 Mbps | 81.90 MB | 156.6 s |

On the same 5 Mbps limit, the local experiment reached the checkpoint **24.8 s sooner**. The last required pack mounted at 133.2 s versus 161.9 s. Other tests shared the PC and the wait for the first responsive scene varied. Treat this as one pair of measurements. The size difference is more repeatable than the precise time saving.

The experimental packs were rebuilt **in memory** from the shipped Godot resources. The packing check reassembled the same resource records across early and deferred groups. Only the opening groups were mounted in the local test. It covers entering Ayodhya, saving, reloading, resuming and opening the map. The deferred areas, Mithila entry and cross-chapter return would still require a production loader and a complete test pass. No changed files were published.

**Return visit.** On a forced public reload at 20 Mbps the browser reported another 98.78 MB by resume. A local [Cache Storage](https://developer.mozilla.org/en-US/docs/Web/API/Cache) experiment reused all 28 checked chunks of the original Ayodhya route. The resource counter reported zero additional bytes through resume, which took about 14.4 s from the street check including scripted waits. On the smaller pack layout, forcing one missed chunk to come from the network reused 22 others, fetched 4.83 MB and restored the checkpoint. A forced reload can behave differently from revisiting a page normally. Storage is not guaranteed.

### Production loading order

1. **Choose first.** Put a small start screen before engine startup. Offer Continue, Mithila, Ayodhya and a download estimate. Respect the selected quality and saved area. Preload just the common engine and chosen first playable space. On a metered connection wait for the choice. Keep chapter selection and retry available if the download fails.
2. **Build a dependency list for each entry point.** Replace fixed numerical tiers with named bundles and explicit dependencies. Include scripts, imported files, maps, cast substitutions, equipment, dialogue, both choices and transitions. [Several people share a body](../ramayana/mithila/space/kosala/company.gd). A filename that says “Malini” can be required by Kaikeyi. Check every [area’s requests](../ramayana/mithila/space/kosala/journey.gd), including direct loads, replay, saved returns and [journal playback](../ramayana/mithila/space/kosala/chronicle.gd).
3. **Stream one place ahead.** Give the current objective priority. On Data Saver keep one or two transfers active. Let the chosen fork cancel irrelevant prefetches. During the approach, verify and [mount the next pack](https://docs.godotengine.org/en/stable/tutorials/export/exporting_pcks.html), prepare the exact cast and draw a valid frame. If late, keep a stable view, show real bytes remaining and offer retry. Never start dialogue against a black screen.
4. **Cache by content.** Use a Ramayana-only namespace and the full digest in chunk URLs. Recheck hashes and lengths on reads. On mismatch refetch that chunk. Keep the current manifest pinned for a session. Handle an update mid-load, [low quota](https://developer.mozilla.org/en-US/docs/Web/API/StorageManager/estimate), private browsing and eviction by falling back to the network. Purge only obsolete Ramayana chunks. Never clear origin-wide storage, other games or story saves.
5. **Make the content itself smaller.** The two travelling body resources alone occupy about 10.1 MB before pack compression. The shared packs contain about 21.9 MB of imported textures. Export a separate phone set with fewer joint influences where deformation permits, simpler hair and guests, smaller material maps and close-up detail loaded when needed. Compare [texture imports](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_images.html) at the same camera distance. Check face, hand and fabric quality after export. Split the 5.89 MB craft resource by actual use only after tracing its hard preload in [property.gd](../ramayana/mithila/space/kosala/property.gd).
6. **Budget memory independently.** A smaller render viewport saves drawing work. It does not shrink an already downloaded mesh. Measure the compressed block, decompressed buffer, filesystem copy, loaded resources and GPU allocations separately during a chapter switch. Release inactive actors and textures. Verify memory over ten revisits before claiming the packs themselves can be reclaimed.

**Next size target.** Prove a first playable space under 35 MB including the engine on Data Saver. That alone takes at least 56 seconds at 5 Mbps before overhead. A 30-second cold start at that speed has a theoretical ceiling of 18.75 MB. If the small opening cannot pass the art review, offer a clear download-once option and preserve a fast return.

### Remove the first-shot pause

**Separate three clocks.** Track download and decompression, building the area, and the first draw of every relevant material. A loading bar can reach 100% while the next camera angle still has work to do.

In a separate cold, local, Smooth touch run, the [WebGL probe](../tools/mithila/promise/probe.cjs) recorded an **8.57 s animation frame** as the archery range became active. Four WebGL program queries longer than two seconds each accounted for **8.22 s** in that frame. They involved distinct program variants, including instanced and ordinary draws. This locates the wait. It does not identify one offending mesh or establish the same timing on a physical phone.

1. In [walk.gd](../ramayana/mithila/space/promise/walk.gd), `prepare()` presents the ford before `do_task()` switches to the first range. [Archery](../ramayana/mithila/space/promise/archery.gd) builds the bow hidden and changes the view when it begins. Compare the bow, target stands, vegetation, crowd and shadows one group at a time with the same camera. Record program count, query time and total time to the first responsive shot.
2. Share compatible materials and remove unused shader features. In a covered loading frame draw the real camera, held bow, moving target, arrow, contact effects and required instancing variants. Use [Godot’s Compatibility guidance](https://docs.godotengine.org/en/stable/tutorials/performance/pipeline_compilations.html). Merely creating hidden objects can miss the first visible draw.
3. Extend the [Ayodhya presentation check](../ramayana/mithila/space/kosala/journey.gd) so the first valid range frame is visible before advancing input, audio or enemies. Time both first visit and return. Reject an apparent win that moves eight seconds to a different screen.

### Lower-end device profiles

[The current 3D viewport](../ramayana/mithila/space/world.gd) caps height at 648, 900 and 1080 pixels by quality, subject to the window size. Its adaptive scale can fall to 70%. Frames of 180 ms or longer are excluded from the scale decision. Keep logging them separately. A long loading stall needs its own fix.

| Profile to try | Preserve | Scale down first |
| --- | --- | --- |
| Data Saver / Smooth · 30 FPS | Sharp captions and reticle, hero face, bow hands, silhouettes, every danger cue, identical collision and attack timing | Separate light asset set. Painted distance, baked light, contact shadows, sparse petals, simpler hair and jewellery, fewer independently animated spectators. Update distant poses less frequently. |
| Balanced / HD · 30 FPS | Close facial acting, full hero rig, nearby crowd responses and wind | Use [distance-based mesh detail](https://docs.godotengine.org/en/stable/tutorials/3d/mesh_lod.html), grouped scenery and a short shadow range. Reduce costly layers of dust and leaves before reducing image size. |
| High / Ultra HD · 30 or optional 60 FPS | Same game rules, richer skin and cloth shading, near shadows, more detailed flowers | Offer 60 only after a sustained test. Reduce antialiasing and extra particles first. Give the player a manual override and avoid repeated switching during a shot. |

### When fewer pixels fail to fix a pause

I ran the first part of Ayodhya three more times in sequence in windowless Chromium. The [input test](../tools/mithila/promise/sample.cjs) sprinted from the balcony through archery to “Water from the rivers” on the local compact release. Smooth, adaptive scaling, touch controls, 30 FPS cap, no scene skips. The slower tests used Chromium’s 3× CPU slowdown on the same desktop GPU. This is a stress test. It cannot reproduce the memory, graphics hardware or heat limits of a phone.

| Viewport and CPU | Scene FPS / p95 ms | Travel FPS / p95 ms | Worst travel frame | 3D size at first street checkpoint |
| --- | ---: | ---: | ---: | ---: |
| 915 × 412 · normal | 30.0 / 34.8 | 29.4 / 35.0 | 712.1 ms | 916 × 412 |
| 915 × 412 · 3× slowdown | 27.7 / 53.6 | 28.9 / 48.4 | 897.8 ms | 640 × 288 |
| 667 × 375 · 3× slowdown | 26.6 / 58.1 | 28.1 / 51.9 | 940.0 ms | 466 × 262 |

The p95 column gives the frame interval that 95% of samples met or beat. A 30 FPS frame has about 33.3 ms. Both slow runs had reached the minimum scale by the street. The smaller viewport saved pixels and still missed the target. Each setting had one run. The difference between them cannot establish which viewport is faster.

**Ayodhya street pause.** In a separate instrumented run at normal CPU speed, follow the first street straight from the balcony toward the potter’s daughter. At the starting position the browser recorded a 230 ms gap between animation callbacks. About 8.5 metres along the street, at world Z ≈ 66.5, a second gap lasted **675 ms**. The [WebGL probe](../tools/mithila/promise/probe.cjs) recorded 12 distinct program signatures during that gap. Thirteen shader and program status queries above 18 ms took **567 ms** together. The signatures varied with instancing, depth and radiance settings. This gives a specific place to test without assuming which prop caused the wait.

**Fix the street first.** [The current rehearsal](../ramayana/mithila/space/promise/rehearsal.gd) already samples materials before control begins. Compare its list with the programs first requested along this short stretch. Remove unnecessary variants. Rehearse what remains with the proper mesh and render pass, using [the existing area preparation](../ramayana/mithila/space/kosala/journey.gd). Repeat on a fresh browser profile. Time from pressing Start through the first greeting as well as the longest frame on the street.

**For sustained slowdowns**, freeze the background actors for a controlled comparison, then restore them and test without distant shadows. Repeat at fixed resolution. Measure animation, scripts, draw submission and WebGL waits separately. If pose work dominates, stagger background updates and keep nearby eyes and hands at full rate. If drawing dominates, reduce shadow range and transparent layers. Keep the bow, hit timing and captions consistent.

## Build order

**The next milestone is a replayable forest fight and a believable meeting with Sita.** Ship those two moments to testers together. One tells us whether playing as Rama is fun. The other tells us whether anyone wants to stay for the wedding.

| Order | Work to finish | Evidence to move on |
| --- | --- | --- |
| 1 · Protect the current game | Capture fresh starts, the first arrow, street hitches and the two vulnerable replies. Add timers for the last usable input, presented frame, audible line and first accepted input after a cut. Keep a short reference recording on each device. | Same save and same route reproduce the problem. The next build can be compared with identical camera, pace and network conditions. |
| 2 · Make one fight playable | Build [the ridge and pool](#the-first-fight-on-the-ground), camera, crouch, vault, dodge, bow, Tataka’s throw and fast retry in simple geometry. Add Lakshmana’s intervention, the dust phase and a short ending. Put the first encounter in its own download. | A player can win by movement or interception on touch and keyboard. The camera keeps the attack visible. A local retry returns control in two seconds or less and makes no network request. |
| 3 · Prove the acting | Finish Rama’s draw and Lakshmana’s response. Then make Sita’s entrance, the banner exchange and Kaikeyi’s order. Compare current and revised shots with the same framing, then with sound off. | Faces, hands, eye direction and fabric contact survive a close shot. Players know who noticed what. The order and Rama’s answer are understood on a phone speaker. |
| 4 · Finish the revised first act | Play through Siddhashrama, the ford, Mithila, wedding and Parashurama. Shorten approaches. Add the Chapter II defence, the rescue memory, crow and Bharata’s walk to the meeting. | The wedding still resolves when skipped. Old saves can resume on the road or at the regency. Offer the new prologue and coda in Revisit without resetting a completed chapter. |
| 5 · Build Dandaka | Start with Viradha’s paired escape. Test the Khara battlefield on the weakest supported device early. Then complete the intervening encounters and the quiet time at home. | Every row in [the encounter list](#every-encounter) has a playable or directed outcome and a tested checkpoint. A player can explain why Lakshmana leaves Rama to fight alone. |

**If work runs long**, cut extra costumes, individual distant spectators, decorative branches and secondary camera angles first. Keep the first encounter, companion reactions, readable attacks, meaningful recovery, truthful loading progress and existing saves.

### Tests that decide whether it worked

- **Watch five first-time players without coaching.** Include people who play on phones. Stop explaining after they press Start. Record first meaningful input, first threat, first intentional defence, failed attempts, unexpected camera changes and whether they choose to continue after Tataka. Aim for four of five to recognise the throw and defend by the second attempt. Ask what they saw, why they were hit and what they want to do next. A small test finds problems. It cannot predict retention.
- **Run the story both ways.** Walk with every scene, then sprint and skip. Pause during speech, disconnect while the next area loads, reload at a choice, change input device and retry after defeat. Compare position, inventory, role, dialogue history, accessibility settings and next objective. Revisit must leave both campaign saves intact.
- **Use the [campaign release checks](ramayana-campaign-plan.md#proposed-release-gates).** Test a budget Android in Chrome, an older supported iPhone in Safari and an integrated-graphics laptop. Run the same 30-minute route three times cold and warm. For 30 FPS, target p95 ≤ 36 ms, p99 ≤ 45 ms, no active frame above 100 ms and input to visible response below 100 ms at p95. Record the worst frame as well as the average. Check ten area returns for memory growth, then play for an hour on a warm phone.
- **Measure time honestly.** Keep story, player control, retries and loading separate. For the later campaign test use at least 12 new players and the existing 30-minute per-chapter and six-hour overall targets at the 25th percentile. Ask where they wanted to stop. A long route nobody wants to finish fails the test.

The evidence here comes from the current project, archived playthroughs and fresh desktop browser runs. Physical-device performance, audience preference and the proposed first-clear times still need those tests.
