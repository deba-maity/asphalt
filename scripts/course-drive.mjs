// Drive a complete time trial using the regular throttle and steering inputs on each circuit.
import assert from 'node:assert/strict';
import {spawn} from 'node:child_process';
import {setTimeout as delay} from 'node:timers/promises';
import {chromium} from 'playwright';
const url='http://127.0.0.1:5194';
const server=spawn(process.execPath,['server.js'],{env:{...process.env,PORT:'5194',HMR_PORT:'24699',VITE_CACHE_DIR:'node_modules/.vite-drive'},stdio:'ignore',windowsHide:true});
let browser;
try {
  let ready=false;
  for(let i=0;i<150;i++){try{if((await fetch(url)).ok){ready=true;break;}}catch{}await delay(100);}
  assert(ready);
  browser=await chromium.launch({headless:true,channel:process.env.TEST_BROWSER_CHANNEL || undefined,
    args:process.env.TEST_BROWSER_CHANNEL==='msedge'?['--use-angle=d3d11','--mute-audio']:['--use-angle=swiftshader','--enable-unsafe-swiftshader','--mute-audio']});
  const page=await browser.newPage({viewport:{width:960,height:600}}),errors=[];
  page.on('pageerror',e=>errors.push(e.message));
  page.on('console',m=>{if(m.type()==='error')errors.push(m.text());});
  await page.goto(url);await page.waitForFunction(()=>window.__nightshift,null,{timeout:90000});
  const result = await page.evaluate(async ({ modeId, district, trailing, benchmark, stayMain, vehicleId, requestedLaps, difficulty, showFilms }) => {
    const dailyMode=modeId==="daily";if(dailyMode)modeId="time";
    if (!['time', 'sprint', 'race', 'escape'].includes(modeId)) throw Error('Choose time, sprint, race or escape');
    const { maps, vehicles } = await import('/src/data.js');
    const {tankRange} = await import('/src/race-format.js');
    const { game, ui } = window.__nightshift;
    ui.difficulty=difficulty;
    // Explicit drivetrain fixtures may request a vehicle outside a new garage.
    if (!dailyMode && !ui.career.driver.owned.includes(vehicleId))
      await ui.career.update(driver=>driver.owned.push(vehicleId));
    game.clearPreview(); game.mountPreview = () => {}; game.frame = () => {}; game.audio.setEnabled(false); game.reducedMotion=!showFilms;
    // This fixture advances the simulation in a single JS task, while the media decoder runs between tasks.
    game.callbacks.awaitingFilm=()=>false;
    const laps = [];
    const daily=dailyMode?ui.offeredDaily:null;
    const garage=[ui.map,ui.vehicle,ui.color,ui.mode];
    if(daily){district=daily.map.id;vehicleId=daily.vehicle.id;}
    const goal = modeId === 'race' ? requestedLaps : 1;
    const useCuts = !stayMain && !trailing && !benchmark && modeId !== 'time';
    for (const map of maps.filter((m) => !district || m.id === district)) {
      const vehicle=vehicles.find(v=>v.id===vehicleId);
      if (!vehicle) throw Error("Unknown test vehicle "+vehicleId);
      const click=(action,id)=>{const button=ui.layer.querySelector('[data-action="'+action+'"]'+(id?'[data-id="'+id+'"]':''));if(!button)throw Error("Missing "+action);button.click()};
      ui.exitToHome();
      if(daily)click("daily-trial");
      else{
        click("modes");click("choose-mode",modeId);
        if (modeId==="race") {const select=ui.layer.querySelector("#race-laps"); select.value=String(goal);select.dispatchEvent(new Event("change",{bubbles:true}));}
        const guide = ui.layer.querySelector("#route-guide");
        guide.value = useCuts ? "cuts" : "main";
        guide.dispatchEvent(new Event("change",{bubbles:true}));
        click("choose-map",map.id);click("choose-vehicle",vehicleId);
        ui.layer.querySelector("#pit-vignette")?.click();
        click("start");
        if (!showFilms && (modeId==="sprint" || modeId==="race")) {
          ui.layer.querySelector(".street-film .skip-film").click();
        }
      }
      await game.warmCourse(map,modeId);
      // Cold asset preparation is separate from playback. Check both stages so
      // slower shader compilation cannot consume the film's own time budget.
      const opening=ui.layer.querySelector('.street-film[data-chapter="party"]');
      if(showFilms && opening){
        const loadDeadline=performance.now()+45000;
        while(opening.isConnected && opening.getAttribute("aria-busy")==="true" && performance.now()<loadDeadline)
          await new Promise(resolve=>setTimeout(resolve,50));
        if(opening.getAttribute("aria-busy")==="true" && opening.isConnected)throw Error("The opening scene never rendered its first frame");
      }
      const launchDeadline=performance.now()+45000;
      while(!game.running && performance.now()<launchDeadline)await new Promise(resolve=>setTimeout(resolve,10));
      if(!game.running)throw Error("The selected race did not start");
      if (game.lapGoal()!==goal || game.player.spec.id!==vehicleId) throw Error("Grid does not match event selection");
      game.phase = 'play';
      const world = game.world, player = game.player, points = [];
      for (const center of [...world.samples, ...world.shortcutRoads.flatMap(road => road.points)]) {
        if (world.distanceToRoad(center) > .001 || world.clearForRoadside(center)) {
          throw Error(map.name + ': scenery clearance does not follow the drivable surface');
        }
      }
      const signs = ['courseChevronSupports', 'courseChevronBoards', 'courseChevrons'].map(name =>
        world.group.children.filter(object => object.name.startsWith('instances:' + name + ':'))
          .reduce((total, object) => total + object.count, 0));
      if (signs[0] < 3 || !signs.every(count => count === signs[0])) throw Error(map.name + ': incomplete corner signs');
      const shoulder = world.finishForward.clone().set(world.finishForward.z, 0, -world.finishForward.x);
      for (const sign of [-1, 1]) {
        const position = world.finishLine.clone().addScaledVector(shoulder, sign * 25);
        const probe = {mesh: {position}, role: 'race', velocityX: sign * shoulder.x * 35, velocityZ: sign * shoulder.z * 35};
        world.constrainToRoad(probe);
        if (world.projectMainRoad(position).distance > 13.501) throw Error(map.name + ': road shoulder does not restrain the vehicle');
      }
      const samplesPerJunction = world.samples.length / world.controlRoute.length;
      for (let i = 0; i < world.controlRoute.length; i++) {
        const shortcut = useCuts && world.shortcutRoads.find((road) => road.from === i);
        if (shortcut) {
          for (let j = 1; j < shortcut.points.length; j++) {
            const a = shortcut.points[j-1], b = shortcut.points[j];
            const count = Math.max(1, Math.ceil(a.distanceTo(b) / 7));
            for (let k = 0; k < count; k++) points.push(a.clone().lerp(b, k / count));
          }
          i = shortcut.to - 1;
        } else {
          points.push(...world.samples.slice(i * samplesPerJunction, (i + 1) * samplesPerJunction));
        }
      }
      let nearest = 0;
      if (game.getaway) {
        const start=player.mesh.position;
        nearest=points.reduce((best,point,i)=>point.distanceToSquared(start)<points[best].distanceToSquared(start)?i:best,0);
      }
      let ticks = 0, stalled = 0, lastGate, cornerCalls = 0, brakeCalls = 0;
      let gravelTicks=0,serviceTicks=0,services=0,hadPit=false,peakSpeed=0;
      const branches=new Set(),pitBeats=new Set(), chaseTrace=[];
      const forkTimes = {}, entered = new Map();
      for (; ticks < 36000 * goal && game.phase === 'play'; ticks++) {
        const pos = player.mesh.position;
        let best = Infinity, found = nearest;
        for (let delta = -2; delta <= 6; delta++) {
          const i = (nearest + delta + points.length) % points.length;
          const distance = pos.distanceToSquared(points[i]);
          if (distance < best) { best = distance; found = i; }
        }
        nearest = found;
        let look = nearest, length = 0;
        while (length < Math.max(12, player.speed * .65)) {
          const next = (look + 1) % points.length;
          length += points[look].distanceTo(points[next]); look = next;
        }
        const target = points[look].clone();
        if(modeId==="escape"){
          const next=points[(look+1)%points.length], f=next.clone().sub(points[look]).normalize();
          const right=world.finishForward.clone().set(-f.z,0,f.x);
          const roadblock=game.getaway.nextBlock, light=game.getaway.target;
          if(roadblock)target.addScaledVector(right,roadblock.side*6.3);
          else if(light){
            const lane=light.lane??((light.x-target.x)*right.x+(light.z-target.z)*right.z);
            target.addScaledVector(right,lane>=0?-5.2:5.2);
          }
        }
        const yaw = Math.atan2(pos.x - target.x, pos.z - target.z);
        const error = Math.atan2(Math.sin(yaw - player.mesh.rotation.y), Math.cos(yaw - player.mesh.rotation.y));
        const fast = !trailing && modeId !== 'time';
        let speed = Math.abs(error) > .45 ? 9 : trailing ? 12 : benchmark ? 65 : fast ? 47 : 23;
        // An announced lock can also be evaded by braking before the marked patch.
        if(modeId==="escape" && game.getaway.target && game.getaway.salvoTime<2.9)speed=Math.min(speed,14);
        game.keys = { KeyW: player.speed < speed, KeyS: player.speed > speed + 1, KeyA: error > .035, KeyD: error < -.035, ShiftLeft: fast && Math.abs(error) < .10 && player.speed > 24 };
        const previousGate=player.next;
        game.simulate(1 / 60);
        if (previousGate!==player.next) {
          const crossed=(player.next-1+world.route.length)%world.route.length;
          for(const road of world.shortcutRoads){
            if(crossed===world.authorSegmentToRouteIndex(road.from)) entered.set(road,game.elapsed);
            if(crossed===world.authorSegmentToRouteIndex(road.to) && entered.has(road)){
              (forkTimes[road.label]??=[]).push(+(game.elapsed-entered.get(road)).toFixed(2));
              entered.delete(road);
            }
          }
        }
        if(modeId==="escape" && ticks%120===0) {
          const traffic=world.traffic.filter(a=>a.mesh.position.distanceTo(pos)<12).map(a=>[Math.round(a.speed),a.mesh.position.toArray().map(Math.round)]);
          chaseTrace.push({t:Math.round(game.elapsed),gate:player.next,speed:Math.round(player.speed),health:Math.round(player.health),headingError:+error.toFixed(2),gap:Math.round(target.distanceTo(pos)),pos:pos.toArray().map(Math.round),contact:game.pursuitContact,traffic,airHits:game.getaway.airHits,blocksHit:game.getaway.blocksHit});
          if(chaseTrace.length>12)chaseTrace.shift();
        }
        if(player.cut)branches.add(player.cut.road.label);
        peakSpeed=Math.max(peakSpeed,player.speed);
        if(player.onGravel)gravelTicks++;
        if(player.pit){
          serviceTicks++;if(!hadPit)services++;
          if(ticks%6===0){
            ui.updateService(game.hudState().serviceRemaining,player);
            const shot=ui.service.querySelector('.pit-scene');
            if(shot){
              if(Math.abs(player.speed)>.001)throw Error("Pit crew appeared before the vehicle stopped");
              pitBeats.add(shot.dataset.beat);
            }
          }
        }else if(hadPit)ui.updateService(0);
        hadPit=!!player.pit;
        if (ticks % 45 === 0 && game.phase === 'play') {
          const cue = game.routeCue();
          if (cue.apex) cornerCalls++;
          if (cue.braking) brakeCalls++;
        }
        stalled = player.next === lastGate ? stalled + 1 : 0;
        lastGate = player.next;
        if (stalled > 90 * 60) {
          const nearby = game.actors.filter((a) => a !== player && a.mesh.position.distanceTo(pos) < 14);
          const obstacles = world.destructibles.filter((o) => o.userData.alive && o.position.distanceTo(pos) < 12);
          throw Error(JSON.stringify({map:map.id,modeId,gate:player.next,lap:player.lap,speed:player.speed,
            pos:pos.toArray(),nearest,look,target:target.toArray(),yaw:player.mesh.rotation.y,error,
            cut:player.cut?.road.label, onRoad:player.onRoad, velocity:[player.velocityX,player.velocityZ],
            closestRoads:[world.samples,...world.shortcutRoads.map(r=>r.points)].map(points=>Math.min(...points.map(p=>p.distanceTo(pos)))),
            nearby:nearby.map(a=>[a.name,a.next,a.speed,a.mesh.position.toArray()]),obstacles:obstacles.map(o=>o.position.toArray())}));
        }
      }
      if(modeId==="escape" && game.phase==="extraction"){
        const stamp=game.elapsed, beats=new Set();
        const {pickupDuration}=await import("/src/getaway-timeline.js");
        for(let frame=0;frame<Math.ceil((pickupDuration+.3)*60) && game.phase==="extraction";frame++){
          game.simulate(1/60);
          if(frame%6===0 && game.phase==="extraction"){
            ui.updateHUD(game.hudState());beats.add(ui.hud.dataset.getawayBeat);
          }
        }
        if(game.elapsed!==stamp || !["landing","boarding","away"].every(beat=>beats.has(beat)))
          throw Error("The extraction flight must show landing, boarding and departure with the clock stopped");
        if(!game.getaway.bursts || game.getaway.blocksCleared+game.getaway.blocksHit<1)
          throw Error("The driven chase did not encounter both the helicopter and a roadblock");
      }
      if (player.lap !== goal || game.phase !== 'finished') {
        throw Error(map.id + ': stopped at gate ' + player.next + ', sample ' + nearest + ', position ' + player.mesh.position.toArray() + ', elapsed ' + game.elapsed + ', phase ' + game.phase + ', health ' + player.health + ', air hits ' + (game.getaway?.airHits??0) + ', result ' + document.querySelector('.result h1')?.textContent + (chaseTrace.length ? JSON.stringify(chaseTrace):''));
      }
      if (modeId === 'escape' && document.querySelector('.result h1')?.textContent !== 'ESCAPED THE HEAT') {
        throw Error(map.id + ': escape run ended without reaching extraction');
      }
      const requiredStops=Math.floor((goal-1)/tankRange(vehicle,game.player.passengerId));
      if(services!==requiredStops) throw Error('Expected '+requiredStops+' pit stops, had '+services);
      if(services && (pitBeats.size!==3 || Math.abs(serviceTicks/60/services-5.65)>.06)){
        throw Error('A serviced lap must play all three shots, hold for five seconds, and release after pull-in');
      }
      const field = game.actors.filter((a) => a.role === 'race');
      if (field.some((a) => a.lap === 0 && a.next === 1)) throw Error('Rival stuck at the starting grid');
      let place = null;
      if (field.length) {
        const classified = [...document.querySelectorAll('.classification li')];
        place = classified.findIndex((row) => row.classList.contains('your-finish')) + 1;
        const finished = field.filter(a => a.finishedAt != null && a.finishedAt < player.finishedAt).length;
        if (place !== finished + 1 || (trailing && place <= 1)) throw Error('Incorrect earned place: ' + map.id + ' ' + place);
      }
      if(field.length && district && player.passengerId){
        const film=ui.layer.querySelector('.street-film[data-chapter="finish"]');
        if(!film || !ui.layer.querySelector(".finish-page").inert)throw Error("The finish sequence must start automatically over the classification");
        const loadDeadline=performance.now()+45000;
        while(film.isConnected && film.getAttribute("aria-busy")==="true" && performance.now()<loadDeadline)
          await new Promise(resolve=>setTimeout(resolve,50));
        if(film.dataset.render!=="live")throw Error("The finish sequence never rendered its first frame");
        const until=performance.now()+(showFilms?38000:20000),shots=new Set();
        while(film.isConnected && performance.now()<until){
          shots.add(film.dataset.shot);
          await new Promise(resolve=>setTimeout(resolve,70));
        }
        if(film.isConnected || ui.layer.querySelector(".finish-page").inert || !shots.has("exit") || !shots.has("crowd") || !shots.has("hotel") || !shots.has("lobby") || !shots.has("key") || !shots.has("reception"))
          throw Error("The car exit, celebration, hotel check-in and key pickup must advance to the standings without input. Shots observed: "+[...shots].join(", "));

      }
      const expectedBranches=useCuts ? world.shortcutRoads : [];
      if (branches.size!==expectedBranches.length || expectedBranches.some(road=>!branches.has(road.label))) {
        throw Error(map.name+" shortcut choices did not match the driven line: "+[...branches].join(", "));
      }
      if (!cornerCalls) throw Error(map.id + ' completed without any advance corner guidance');
      laps.push({ map: map.id, difficulty, forkTimes, vehicle:vehicle.name, maxKph:Math.round(peakSpeed*5.7), shortcuts:[...branches], gravelSeconds:Math.round(gravelTicks/60), services, serviceSeconds:Math.round(serviceTicks/60*100)/100, ...(game.getaway?{roadblocksCleared:game.getaway.blocksCleared,roadblocksHit:game.getaway.blocksHit,airBursts:game.getaway.bursts,airHits:game.getaway.airHits,integrity:Math.round(player.health)}:{}), cornerCalls, brakeCalls, place, rivals: field.map((a) => [a.lap, a.next]), mode: modeId, laps: player.lap, seconds: Math.round(ticks / 60), gatesPerLap: world.route.length });
      if (modeId === 'time' && !benchmark) {
        if(daily){
          if(!document.querySelector(".challenge-margin")?.textContent.includes("DAILY BEST"))
            throw Error("Completing the daily trial did not name the daily best on the result");
          click("rematch");
        }else ui.start();
        const replay = game.pace.reference;
        if (!replay || replay.frames.length < 100 || replay.splits[0] !== replay.duration) throw Error('Driven time trial missing replay or finish split');
        game.phase = 'play'; game.keys = {};
        for (let step = 0; step < 180; step++) game.simulate(1/60);
        if (!game.ghost.visible || game.actors.length !== 1 || game.ghost.position.distanceTo(game.player.mesh.position) < 4)
          throw Error('The saved pace did not drive away on the rematch');
        ui.updateHUD(game.hudState());
        if (!document.querySelector('#pace-note').textContent.includes('PACE')) throw Error('Replay pace missing from HUD');
        if(daily){
          if(game.player.spec.id!==vehicle.id || ui.daily.key!==daily.key)throw Error("Daily rematch changed the grid");
          ui.exitToHome();
          if(!ui.layer.querySelector(".start-daily em").textContent.includes("Best ") ||
            [ui.map,ui.vehicle,ui.color,ui.mode].some((choice,i)=>choice!==garage[i]))throw Error("Daily exit lost the time or changed the garage");
        }
      }
    }
    if (!laps.length) throw Error('District did not match a course');
    return laps;
  }, {modeId: process.argv[2] || "time", district: process.argv[3] === "all" ? undefined : process.argv[3], trailing: process.argv[4] === "trailing", benchmark: process.argv[4] === "benchmark", stayMain: process.argv[4] === "main", vehicleId: process.argv[5] || "city-hatch", requestedLaps:Number(process.argv[6] || 3), difficulty:process.env.DRIVE_DIFFICULTY || "medium",showFilms:process.env.SHOW_STREET_FILMS==="1"});
  assert.deepEqual(errors, []); console.log('DRIVEN LAPS', JSON.stringify(result));
} finally { await browser?.close(); server.kill(); }
