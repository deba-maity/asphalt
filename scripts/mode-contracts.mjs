// Deterministic progression fixtures, not a claim of completing human races.
import assert from 'node:assert/strict';
import {spawn} from 'node:child_process';
import {setTimeout as delay} from 'node:timers/promises';
import {chromium} from 'playwright';
const url='http://127.0.0.1:5191';
const server=spawn(process.execPath,['server.js'],{env:{...process.env,PORT:'5191',NIGHTSHIFT_NO_HMR:'1',VITE_CACHE_DIR:'node_modules/.vite-modes'},stdio:'ignore',windowsHide:true});
let browser;
try {
  let ready=false;
  for(let i=0;i<150;i++){try{if((await fetch(url)).ok){ready=true;break;}}catch{}await delay(100);}
  assert(ready);
  browser=await chromium.launch({headless:true,args:['--use-angle=swiftshader','--enable-unsafe-swiftshader']});
  const page=await browser.newPage({viewport:{width:960,height:600}}),errors=[];
  page.on('pageerror',e=>errors.push(e.message));
  page.on('console',m=>{if(m.type()==='error')errors.push(m.text());});
  await page.goto(url);
  await page.waitForFunction(()=>window.__nightshift || document.querySelector(".startup-error"),null,{timeout:90000});
  assert.equal(await page.locator(".startup-error").count(),0,errors.join("\n"));
  const result=await page.evaluate(async()=>{
    const {maps,modes,vehicles}=await import('/src/data.js');
    const {driveStep}=await import('/src/driving.js');
    const {flyoverSurface}=await import('/src/flyover.js');
    const {mapOverpasses}=await import('/src/course-shape.js');
    const {Matrix4, Raycaster, Vector3}=await import('/node_modules/three/build/three.module.js');
    const {game:g,ui}=window.__nightshift;const results=[];
    const check=(condition,label)=>{if(!condition)throw Error(label);};
    const renderFrame=g.frame.bind(g);
    g.clearPreview();g.mountPreview=()=>{};g.frame=()=>{};g.audio.setEnabled(false);
    // A scale reduction on slow hardware must leave the finished WebGL image on screen.
    g.applyQuality('battery');
    ui.map=maps[0]; ui.mode=modes[0]; await ui.start();
    check(g.world.lowPower && g.world.traffic.length===0,'Battery Saver builds a closed Meridian circuit');
    g.phase='play';
    const gl=g.renderer.getContext();
    const initialWidth=gl.drawingBufferWidth;
    const initialScale=g.renderScale;
    function checkRaceImage(message) {
      const sample=new Uint8Array(4*4*4);
      gl.readPixels(Math.floor(gl.drawingBufferWidth/2), Math.floor(gl.drawingBufferHeight/2),
        4,4,gl.RGBA,gl.UNSIGNED_BYTE,sample);
      check(sample.some((value,index)=>index%4!==3 && value>0),message);
    }
    function drawAndCheck(stamp) {
      renderFrame(stamp);
      cancelAnimationFrame(g.animationFrame);
      checkRaceImage('An adaptive render-scale change cleared the finished race image');
    }
    g.qualityTimer=3; g.frameCost=100;
    const stamp=performance.now();
    drawAndCheck(stamp);
    check(g.renderScale<initialScale,'The slow frame requests a lower resolution');
    drawAndCheck(stamp+100);
    check(gl.drawingBufferWidth<initialWidth,'The next race frame uses the smaller drawing buffer');
    g.togglePause();
    g.resize();
    checkRaceImage('The paused race stays visible when the viewport resizes');
    ui.exitToHome();
    check(!g.player && !g.actors.length && !g.remotes.size && !g.scene.children.length && !g.scene.background,
      'Returning to the garage releases the previous field and its district panorama');
    g.remoteFinish({title:'FIRST PLACE',time:10},'departed-driver');
    check(!document.querySelector('.result'), 'A late finish packet cannot replace the menu');
    for(const map of maps)for(const mode of modes){
      ui.map=map;ui.mode=mode;await ui.start();g.phase='play';g.elapsed=30;
      const civilians = g.world.traffic.length;
      const openRoad = mode.id === 'escape' || mode.id === 'cruise';
      check(openRoad ? civilians === (mode.id === 'escape' ? 12 : 6) : civilians === 0,
        map.name + ' has the correct civilian traffic for ' + mode.id);
      if (!openRoad) check(g.world.crossings.length === 0, 'Closed cross streets have no civilian buses');
      if(mode.id==='cruise' && map.id==='neon'){
        const world=g.world;
        world.group.updateMatrixWorld(true);
        const decks=world.group.children.filter(m=>m.name==="Cross street pavement");
        const down=new Raycaster(new Vector3(),new Vector3(0,-1,0),0,22);
        check(world.crossings.length>0,"Meridian cross streets carry traffic during Free Drive");
        for (const crossing of world.crossings) {
          for (let time=0; time<29; time+=1.25) {
            crossing.update(time,null,0);
            crossing.group.updateMatrixWorld(true);
            for (const car of crossing.group.children) {
              if (!car.visible) continue;
              const wheels=car.userData.axles;
              check(wheels.length===4 && wheels.filter(w=>w.front).length===2,"Bridge vehicle has four physical wheels");
              for (const {pivot,radius} of wheels) {
                const tyre=pivot.localToWorld(new Vector3(0,-radius,0));
                down.ray.origin.copy(tyre).y += 2;
                check(down.intersectObjects(decks,false).some(hit => Math.abs(hit.point.y - tyre.y) < .035),
                  'Bus and sedan tyres meet the rendered deck through both changes of grade: ' + map.id);
              }
            }
          }
        }
      }
      const paint = g.world.group.getObjectByName('Finish line paint');
      if(mode.id==='escape'){
        const ch=g.getaway;
        check(!paint && !g.world.group.getObjectByName("Timing gantry") && g.world.group.getObjectByName("Bank security") && ch.pad && ch.blocks.length===3,'The pickup has a landing zone and three roadblocks');
        check(ch.departureDistance-g.world.timingOffset>35 && g.hudState().progress<.001,'Departure and pickup are distinct and the getaway begins at zero');
        check(Math.abs(g.hudState().pickupDistance-(g.world.courseLength-ch.departureDistance+g.world.timingOffset))<1,'Pickup distance follows the bank-to-helicopter road');
      }else{
        const clearance = paint.position.y - g.world.roadSurfaceY;
        check(paint.geometry.index.count === 6 && clearance > 0 && clearance < .015 &&
          paint.material.map.repeat.x === 10, map.name + ': the two-row finish stripe lies flush with the racing surface');
      }
      if (mode.id === 'race') {
        const matrix = new Matrix4(), point = new Vector3();
        const drains = g.world.group.children.filter(o => o.name.startsWith('instances:drains:'));
        check(drains.length > 0, map.name + ': missing curb drains');
        for (const batch of drains) for (let i = 0; i < batch.count; i++) {
          batch.getMatrixAt(i,matrix);
          point.setFromMatrixPosition(matrix);
          const top = point.y + matrix.elements[5] * .5;
          check(top > g.world.roadSurfaceY && top < g.world.roadSurfaceY + .02,
            map.name + ': drain protrudes above the driving surface');
          check(g.world.projectMainRoad(point).distance > 9.69, map.name + ': drain inside a driving lane');
        }
      }
      const competitive=['race','sprint'].includes(mode.id),required=mode.id==='race'?3:1;
      check(g.actors.length===(competitive?6:1),`${mode.id}: intended starting field`);
      if (mode.id === 'race' && map.id === 'neon') {
        // Measure the visible touring body after its garage placeholder has loaded.
        // A model swap must not leave its wider placeholder collider behind.
        const hero = g.player, rival = g.actors[1], vertex = new Vector3();
        function extent(actor, sign) {
          const root = actor.mesh;
          root.position.set(0,0,0); root.rotation.set(0,0,0);
          root.traverse(o => { if (o.isLOD) o.levels.forEach((level,i) => { level.object.visible = i === 0; }); });
          root.updateMatrixWorld(true);
          let bound = -Infinity;
          root.traverseVisible(o => {
            if (!o.isMesh || o.material.transparent) return;
            const pos = o.geometry.attributes.position;
            for (let i=0;i<pos.count;i++) bound = Math.max(bound, sign * vertex.fromBufferAttribute(pos,i).applyMatrix4(o.matrixWorld).x);
          });
          return bound;
        }
        const width = extent(hero,1) + extent(rival,-1);
        for (const clearance of [1,.1,.02,-.05]) {
          hero.mesh.position.set(1000,0,1000);
          rival.mesh.position.set(1000+width+clearance,0,1000);
          check(g.collisions(hero) === (clearance < 0), 'Rendered paint clearance ' + clearance + 'm');
        }
        await ui.start(); g.phase = 'play'; g.elapsed = 40;
        const finisher = g.player, follower = g.actors[1];
        const line = g.world.finishLine, forward = g.world.finishForward;
        finisher.next = 0; finisher.lap = 2;
        for (const [driver, behind, speed] of [[finisher,.08,0],[follower,3.65,8]]) {
          driver.mesh.position.copy(line).addScaledVector(forward,-behind);
          driver.mesh.rotation.y = Math.atan2(-forward.x,-forward.z);
          driver.speed = speed;
          driver.velocityX = forward.x * speed; driver.velocityZ = forward.z * speed;
          g.world.constrainToRoad(driver); g.alignActorToRoad(driver);
        }
        g.simulate(1/60);
        check(finisher.lap === 3 && finisher.finishedAt != null, 'A contact nudge across the finish is scored on the same step');
        await ui.start(); g.phase = 'play';
      }
      if (map.id === 'neon' && mode.id === 'time') {
        const p = g.player, w = g.world, road = w.shortcutRoads.find(r => r.label === 'FLYOVER');
        const merge = w.authorSegmentToRouteIndex(road.to) * w.samples.length / w.route.length;
        const inside = w.samples[merge + 5], forward = w.samples[merge + 6].clone().sub(inside).normalize();
        p.next = w.authorSegmentToRouteIndex(road.from) + 1;
        p.cut = {road, gate: road.points.length - 1};
        p.mesh.position.copy(inside); p.surfaceY = w.roadSurfaceY;
        check(inside.distanceTo(road.points.at(-1)) > 12, 'Inside lane clears the old point target');
        check(!w.hasMergedFromShortcut(road,p,inside.x + forward.x,inside.z + forward.z),'Driving backward cannot finish a merge');
        p.surfaceY += 6.65;
        check(!w.hasMergedFromShortcut(road,p,inside.x - forward.x,inside.z - forward.z),'An upper deck cannot claim a lower road merge');
        p.surfaceY = w.roadSurfaceY;
        w.constrainToRoad(p);
        check(!p.roadBranch || p.roadBranch === road,'A near-parallel shortcut cannot take over a scored exit');
        g.checkProgress(p,inside.x - forward.x,inside.z - forward.z,1/60);
        check(!p.cut && p.next === w.authorSegmentToRouteIndex(road.to) + 1,'A forward merge onto the outgoing lane releases the last shortcut gate');
        const exitArch=w.passedArch.position, exitPoint=road.points.at(-1);
        check(w.passedArch.visible && Math.hypot(exitArch.x-exitPoint.x,exitArch.z-exitPoint.z)<.01,
          'The last shortcut arch lingers when the driver merges on the outside lane');
        await ui.start(); g.phase = 'play'; g.elapsed = 30;
      }
      if (competitive) {
        g.elapsed = 0;
        const referenceLaunch = { speed: 0, heading: g.player.heading, boost: 100 };
        // A driver reacting half a second after GO still has an open lane.
        for (let tick = 0; tick < 150; tick++) {
          g.keys.ArrowUp = tick >= 30;
          driveStep(referenceLaunch, { gas: g.keys.ArrowUp ? 1 : 0 }, g.player.spec, 1 / 60);
          g.simulate(1 / 60);
          check(Math.abs(g.player.speed - referenceLaunch.speed) < .001,
            map.name + ': the entire grid leaves room for a delayed player launch');
        }
        g.keys.ArrowUp = false;
        await ui.start(); g.phase = 'play'; g.elapsed = 0;
        for (const rival of g.actors.slice(1)) {
          const start = rival.mesh.position.clone();
          check(g.world.constrainToRoad(rival), 'Starting grid fits on the asphalt');
          const reference = {speed: 0, heading: 0, boost: 100};
          for (let tick = 0; tick < 60; tick++) {
            driveStep(reference, {gas: 1}, rival.spec, 1/60);
            const previous = rival.mesh.position.clone();
            g.updateAI(rival, 1/60);
            check(rival.speed <= reference.speed + 1e-8, 'Rival launch respects the car acceleration');
            check(previous.distanceTo(rival.mesh.position) <= rival.speed / 60 + 1e-6,
              'Rivals make no recovery jumps off the line');
          }
          check(rival.mesh.position.distanceTo(start) > 4, 'Rival moves off the grid');
        }
      }
      if(mode.id==='escape'){
        g.updatePoliceHeat(90);g.updatePoliceHeat();
        const police=g.actors.filter(a=>a.police);
        check(police.length===5,'Pursuit has five bounded police actors at full heat');
        const probe={role:'race',mesh:{position:new Vector3()}};
        let farthestOutsideShoulder=0;
        for(let frame=0;frame<900;frame++) {
          for(const car of police) {
            g.updateAI(car,1/60);
            probe.mesh.position.copy(car.mesh.position);
            g.world.constrainToRoad(probe);
            farthestOutsideShoulder=Math.max(farthestOutsideShoulder,
              Math.hypot(probe.mesh.position.x-car.mesh.position.x,probe.mesh.position.z-car.mesh.position.z));
          }
        }
        check(farthestOutsideShoulder<.05,map.id+': a pursuit car left the drivable shoulder by '+farthestOutsideShoulder.toFixed(1)+'m');
        check(g.pursuitContact,'A parked player can be reached on the same road');
        const hero=g.player, cop=police[0], start=hero.mesh.position.clone(), height=hero.surfaceY;
        hero.mesh.position.copy(cop.mesh.position);
        hero.mesh.position.y+=3.5; hero.surfaceY=cop.surfaceY+3.5;
        g.pursuitContact=false;
        g.updateAI(cop,1/60);
        check(!g.pursuitContact,'A unit below a flyover cannot damage the player above it');
        g.fireProjectile(hero, 'rocket');
        const shot = g.projectiles.at(-1);
        check(Math.abs(shot.mesh.position.y - hero.surfaceY - 1.35) < .001, 'The shot starts on the driver’s deck');
        shot.mesh.position.set(cop.mesh.position.x, hero.surfaceY + 1.35, cop.mesh.position.z);
        check(!g.hitProjectileActor(shot), 'A projectile on the flyover passes over a street patrol');
        hero.mesh.position.copy(cop.mesh.position); hero.surfaceY=cop.surfaceY;
        g.updateAI(cop,1/60);
        check(g.pursuitContact,'The same unit makes contact on the same deck');
        for (let hit = 0; hit < 2; hit++) {
          shot.mesh.position.set(cop.mesh.position.x, cop.surfaceY + 1, cop.mesh.position.z);
          check(g.hitProjectileActor(shot), 'The same-deck shot reaches the patrol');
        }
        g.pursuitContact = false;
        g.updateAI(cop, 1/60);
        check(cop.disabledFor > 0 && !g.pursuitContact, 'A disabled patrol withdraws from contact');
        for (const car of police) car.pursuitGap = 100 + 12 * car.patrolSlot;
        g.updatePoliceHeat(6);
        check(g.heat === 4 && g.pursuit.breakaways === 1 && police.at(-1).mesh.parent === null, 'Keeping a lead recalls the most distant unit');
        hero.mesh.position.copy(start); hero.surfaceY=height;
      }
      const p=g.player;
      ui.updateHUD(g.hudState());
      if(mode.id==='sprint')check(document.querySelector('#position').textContent.includes('LAP 1 / 1'),'Sprint shows one lap');
      if (mode.id === 'time') {
        const world = g.world, pos = p.mesh.position, start = pos.clone();
        world.group.updateMatrixWorld(true);
        const rails = world.group.children.filter(o => o.name === 'Bridge guardrail');
        const roofs = world.group.children.filter(o => o.name === 'Underpass roof');
        const seenRoofs = new Set();
        check(rails.length >= 2 && roofs.length, map.id + ' has rendered roadside structures');
        for (let i = 0; i < world.samples.length; i++) {
          const at = world.samples[i], next = world.samples[(i+1) % world.samples.length];
          const across = new Vector3(next.z-at.z,0,at.x-next.x).normalize();
          const ceiling = new Raycaster(new Vector3(at.x,1,at.z),new Vector3(0,1,0),.1,15);
          for (const hit of ceiling.intersectObjects(roofs,false)) {
            check(Math.abs(hit.point.y-10.8)<.01,'Visible underside has driving clearance');
            seenRoofs.add(hit.object);
          }
          for (const offset of [-5.3,0,5.3]) {
            const lane = at.clone().addScaledVector(across,offset); lane.y=3;
            const ray = new Raycaster(lane,new Vector3(0,-1,0),0,2.5);
            check(!ray.intersectObjects(rails,false).length,map.id+' guardrail crosses active lane at '+i+', offset '+offset);
          }
        }
        check(seenRoofs.size === roofs.length,map.id+' underpasses cover the actual road');
        const originalDistance = p.courseDistance, originalBranch = p.roadBranch;
        for (const tunnel of world.tunnelSpans) {
          p.courseDistance = tunnel.center;
          p.roadBranch = null;
          g.roadLights.update(p, world);
          check(g.roadLights.material.uniforms.night.value >= .99, 'Headlights illuminate the covered road');
          p.courseDistance = (tunnel.center + tunnel.half + 20) % world.courseLength;
          g.roadLights.update(p, world);
          check(g.roadLights.material.uniforms.night.value === g.roadLights.ambientNight, 'Daylight returns beyond the portal');
        }
        p.courseDistance = originalDistance; p.roadBranch = originalBranch;
        for (const path of [world.samples, ...world.shortcutRoads.map(s => s.points)]) {
          for (const point of path) {
            pos.copy(point);
            check(world.constrainToRoad(p) && pos.equals(point), 'Main course and shortcuts stay open');
          }
        }
        // Beyond the overlapping return lane near the start of Dockyard.
        const sample = Math.floor(1.5 * world.samples.length / world.route.length);
        const a = world.samples[sample], b = world.samples[sample + 1];
        const middle = a.clone().lerp(b, .5);
        const forward = b.clone().sub(a).normalize();
        for (const side of [-1, 1]) {
          const normal = forward.clone().set(-forward.z * side, 0, forward.x * side);
          pos.copy(middle).addScaledVector(normal, 18);
          p.velocityX = normal.x * 8 + forward.x * 6;
          p.velocityZ = normal.z * 8 + forward.z * 6;
          check(!world.constrainToRoad(p), 'Shoulder is off the asphalt');
          check(Math.abs(pos.distanceTo(middle) - 13.5) < 1e-6, 'Shoulder ends three metres past the asphalt');
          check(Math.hypot(p.velocityX - forward.x * 6, p.velocityZ - forward.z * 6) < 1e-6,
            'Sliding along the edge preserves forward motion');
          pos.addScaledVector(normal, -4);
          check(world.constrainToRoad(p), 'Driver can turn back onto the road');
        }
        if (map.id === "dock") {
          const cut = world.shortcutRoads.find(road=>road.label==="CONTAINER CUT");
          const interior = cut.points[Math.floor(cut.points.length/2)];
          const main = world.projectMainRoad(interior);
          pos.set(main.x,world.roadSurfaceY,main.z);
          pos.addScaledVector(interior.clone().sub(pos).setY(0).normalize(), 21);
          p.roadBranch = null;
          world.constrainToRoad(p);
          check(!p.roadBranch && world.projectMainRoad(pos).distance <= 13.51, "Dockyard's back-road shoulder cannot trap the driver beside Container Cut");
        }
        const initialGate = p.next, initialHeading = p.mesh.rotation.y;
        const gate = world.route[initialGate];
        pos.copy(start);
        p.mesh.rotation.y = Math.atan2(gate.x - pos.x, gate.z - pos.z);
        check(g.routeCue().label === 'WRONG WAY', 'Head-up guidance warns when driving away');
        for (const road of world.shortcutRoads) {
          const entry = world.authorSegmentToRouteIndex(road.from);
          const afterEntry = (entry + 1) % world.route.length;
          const exit = world.authorSegmentToRouteIndex(road.to);
          p.next = afterEntry; p.cut = null;
          pos.copy(world.route[exit]); g.checkProgress(p);
          check(p.next === afterEntry && !p.cut, 'Jumping directly to a shortcut exit does not score');
          for (let i=4; i<road.points.length-1; i++) {
            const {point,forward} = road.gateLines[i];
            p.cut = {road,gate:i};
            world.setNextMarker(exit, road.label, road, i);
            if (world.branchIndex !== i) continue;
            pos.copy(point).addScaledVector(forward,-.1);
            g.checkProgress(p, pos.x-forward.x, pos.z-forward.z);
            check(p.cut?.gate === i, "Approaching a shortcut gate cannot retire its arch early");
            pos.copy(point);
            g.checkProgress(p, pos.x-forward.x, pos.z-forward.z);
            g.checkProgress(p);
            check(p.cut?.gate === i+1, "Crossing the shortcut gate advances exactly once");
          }
          p.cut=null;
          for (const {point,forward} of road.gateLines) {
            pos.copy(point); g.checkProgress(p, point.x-forward.x, point.z-forward.z);
            if (!p.cut) continue;
            const arch = world.branchGate, marker = world.branchIndex;
            check(arch.visible && marker >= p.cut.gate && marker - p.cut.gate < 3, 'A stable arch leads through the active shortcut');
            check(arch.position.x === road.points[marker].x && arch.position.y === road.heightProfile[marker] && arch.position.z === road.points[marker].z, 'The arch is on the driving deck');
            check(!world.markers[0].visible && world.markers[1].position.distanceTo(world.gatePosition(exit))<.01, 'The main road cannot show a competing active arch');
          }
          check(!world.branchGate.visible && world.markers[0].visible && world.markers[0].position.distanceTo(world.gatePosition(p.next))<.01, 'Main circuit guidance resumes after the junction');
          check(!p.cut && p.next === (exit + 1) % world.route.length, 'Ordered route credited: ' + road.label);
          const mid = road.points[4].clone().lerp(road.points[5], .5);
          const probeActor = { mesh: {position: mid}, cut: {road, gate: 5} };
          const groundProgress = world.lapFraction(probeActor);
          mid.y += 6;
          check(Math.abs(world.lapFraction(probeActor) - groundProgress) < 1e-10, 'Timing progress is independent of deck height');
          if (road.elevated) {
            const uphill = road.heightProfile.findIndex((height, i, all) => i > 0 && height > all[i - 1] + .3);
            check(uphill > 0, 'A level fork leads to a climb');
            const a = road.points[uphill - 1], b = road.points[uphill];
            probeActor.mesh.position = a.clone().lerp(b, .5);
            probeActor.mesh.rotation = {y: Math.atan2(a.x - b.x, a.z - b.z)};
            probeActor.surfaceY = (road.heightProfile[uphill - 1] + road.heightProfile[uphill]) / 2;
            probeActor.roadBranch = road;
            g.fireProjectile(probeActor, 'bullet');
            const bullet = g.projectiles.at(-1);
            check(bullet.dir.y > 0 && bullet.mesh.position.y > probeActor.surfaceY + .9, 'An uphill shot follows the initial ramp slope');
          }
          // Cast onto the actual rendered road triangles at both shoulders and the centre.
          const branchSurface = world.gravelMat;
          const surfaces = world.group.children.filter(mesh => mesh.material === branchSurface);
          const ray = new Raycaster(new Vector3(), new Vector3(0, -1, 0), 0, 4);
          for (let i = 1; i < road.points.length; i++) {
            const a = road.points[i-1], b = road.points[i];
            const side = b.clone().sub(a).normalize();
            for (const offset of [-7, 0, 7]) {
              const mid = a.clone().lerp(b, .5);
              mid.x += side.z * offset; mid.z -= side.x * offset;
              const surface = (road.heightProfile[i-1] + road.heightProfile[i]) / 2;
              ray.ray.origin.set(mid.x, surface + 2, mid.z);
              check(ray.intersectObjects(surfaces, false).some(hit => Math.abs(hit.point.y - surface) < .3),
                road.label + ': rendered driving surface spans the full shortcut width at segment ' + i);
            }
          }
          if (road.elevated) {
            let height = world.roadSurfaceY;
            for (let i = 1; i < road.points.length; i++) {
              for (let j = 1; j <= 16; j++) {
                const pt = road.points[i - 1].clone().lerp(road.points[i], j / 16);
                const next = world.getRoadHeightAt(pt.x, pt.z, height);
                check(Math.abs(next - height) < .9, 'Raised shortcut stays continuous: ' + road.label);
                height = next;
              }
              check(Math.abs(height - road.heightProfile[i]) < .15, 'Player rides the visible deck: ' + road.label);
            }
          }
        }
        for (const [i, road] of world.shortcutRoads.entries()) {
          const crossing = mapOverpasses(world.samples,[road])[0];
          if (!crossing) continue;
          const packet = {x:crossing.x,z:crossing.z,rotation:0,speed:0};
          g.remotePosition('bridge-fixture',{...packet,surface:i+1});
          const remote = g.remotes.get('bridge-fixture');
          remote.mesh.position.copy(remote.target.position);
          g.updateRemote(remote,1/60);
          check(remote.surfaceY > 4.5, 'An arriving LAN peer stays on the upper road');
          g.remotePosition('bridge-fixture',{...packet,surface:0});
          g.updateRemote(remote,1/60);
          check(remote.surfaceY === world.roadSurfaceY, 'The same x/z on the lower road stays below the bridge');
          g.setRemotePlayers([]);
        }
        // Sample the actual shortcut stripe where it crosses a shared lane. The
        // main pavement should cover it all the way through the fork and merge.
        const mainPavement = world.group.getObjectByName('Main road pavement');
        const stripes = world.group.children.filter(m => m.name === 'Shortcut edge line');
        const pavementRay = new Raycaster(new Vector3(), new Vector3(0,-1,0), 0, 2);
        let sharedPaint = 0;
        for (const stripe of stripes) {
          const vertices = stripe.geometry.getAttribute('position');
          for (let j = 0; j < vertices.count; j += 2) {
            const point = new Vector3().fromBufferAttribute(vertices, j);
            if (point.y > .3 || world.projectMainRoad(point).distance > 8) continue;
            pavementRay.ray.origin.copy(point).y += 1;
            const paintedLane = pavementRay.intersectObject(mainPavement, false)[0];
            check(paintedLane && paintedLane.point.y > point.y + .005, 'Shortcut edge stays under main lane paint at a level junction: ' + map.id);
            sharedPaint++;
          }
        }
        check(sharedPaint > 0, 'Covered the actual shortcut paint inside a shared lane: ' + map.id);
        const decks = world.group.children.filter(m => m.name === "Cross street pavement");
        const down = new Raycaster(new Vector3(), new Vector3(0,-1,0), 0, 22);
        check(decks.length === (map.id === 'neon' ? 2 : 1), 'Complete cross streets: ' + map.id);
        for (const {mid,forward,normal} of world.flyovers) {
          for (const along of [-82,-66,-55,-34,-16,0,16,34,55,66,82]) {
            for (const across of [-4.8,0,4.8]) {
              down.ray.origin.copy(mid).addScaledVector(forward,along).addScaledVector(normal,across).y = 15;
              const height = flyoverSurface(along);
              check(down.intersectObjects(decks,false).some(hit => Math.abs(hit.point.y-height)<.025),
                'Continuous pavement across the full width: ' + [map.id,along,across]);
            }
          }
        }
        p.next = initialGate; p.cut = null; p.mesh.rotation.y = initialHeading;
        pos.copy(start);
      }
      g.checkProgress(p);check(p.lap===0,'Starting on the line does not finish a lap');
      const laps=mode.id==='cruise'?2:required;
      for(let lap=0;lap<laps;lap++){
        // Place at each gate to isolate progression from driving skill.
        for(let gate=mode.id==='escape'?g.getaway.departureGate:0;gate<g.world.route.length;gate++){
          if (competitive) g.elapsed+=1;
          const target = g.world.gatePosition(p.next);
          const forward = g.world.gateLines[p.next].forward;
          const before = target.clone().addScaledVector(forward, -.1);
          const pending = p.next;
          p.mesh.position.copy(before);
          g.checkProgress(p, target.x - forward.x*14, target.z - forward.z*14);
          check(p.next === pending, 'Approaching the green arch cannot advance the route');
          p.mesh.position.copy(target);
          g.checkProgress(p, before.x, before.z);
          if (pending!==0) {
            const arch=g.world.passedArch;
            check(arch.visible && arch.position.distanceTo(target)<.15,"The crossed arch remains as the next one lights");
            g.world.update(1/60,g.time,target,210,false,"furled",g.actors);
            check(arch.visible && g.world.passedGlow.opacity>.5,"The camera can still see the gate at the crossing");
          }
          g.resolveRaceFinish();
        }
        if(mode.id==="escape" && lap===required-1) {
          check(g.phase==="extraction" && g.getaway.pickup.group.visible,"The getaway finishes at the helicopter");
          ui.updateHUD(g.hudState());
          check(ui.hud.dataset.getawayBeat==="landing","The pickup is visible before results");
          ui.root.querySelector('[data-action="skip-getaway"]').click();
        }
        check(p.lap===lap+1,'Each circuit counts exactly once');
        check(g.phase===(mode.id!=='cruise' && lap===required-1?'finished':'play'),`${mode.id}: correct finish lap`);
      }
      ui.updateHUD(g.hudState());
      if(mode.id==='cruise')check(document.querySelector('#position').textContent==='FREE DRIVE' && g.hudState().wanted===0,'Free Drive has no race or pursuit prompt');
      if(competitive){
        for (const gate of g.raceTiming.gates.slice(0,2)) {
          const {point,forward} = g.world.timingLines.get(gate);
          const before = point.clone().addScaledVector(forward,-1);
          const past = point.clone().addScaledVector(forward,1);
          check(Math.abs(g.world.timingFraction(gate,before.x,before.z,past)-.5) < 1e-8, 'Sector time interpolates the physical stripe');
          check(g.world.timingFraction(gate,past.x,past.z,before) === null, 'Reversing over a timing stripe does not earn a split');
        }
        check(document.querySelectorAll('.sector-sheet tbody tr').length===required,'A whole race has a timing row for every lap');
        check(document.querySelector('.finish-summary > span').textContent.includes('NEW BEST'),'Finishing establishes a solo reference time');
        await ui.start();g.phase='play';const rival=g.actors[1];
        const line = g.world.finishLine, direction = g.world.finishForward;
        rival.lap = required - 1; rival.next = 0;
        rival.mesh.position.copy(line).addScaledVector(direction, -.05);
        rival.mesh.rotation.y = Math.atan2(-direction.x, -direction.z);
        rival.speed = 24; rival.velocityX = direction.x * 24; rival.velocityZ = direction.z * 24;
        g.elapsed = 40; g.updateAI(rival, 1/60);
        check(g.phase === 'play' && rival.finishedAt != null, 'Rivals can finish without ending the solo race');
        const player = g.player;
        player.lap = required - 1; player.next = 0; g.elapsed = 43;
        player.mesh.position.copy(line).addScaledVector(direction, -.25);
        g.checkProgress(player, player.mesh.position.x - direction.x, player.mesh.position.z - direction.z);
        check(player.next === 0 && player.finishedAt == null, 'The race stays live until the stripe is crossed');
        player.mesh.position.copy(line).addScaledVector(direction, .25);
        g.checkProgress(player, line.x - direction.x, line.z - direction.z);
        g.resolveRaceFinish();
        check(g.phase === 'finished' && document.querySelector('.result h1').textContent === 'SECOND PLACE', 'Player earns second place at the stripe');
        check(document.querySelector('.classification .your-finish').textContent.includes('+3.'), 'Standings show the gap to the winner');
        await new Promise(requestAnimationFrame);
        const print=document.querySelector('.finish-photo canvas');
        check(print?.width===960 && !print.closest('details').hidden && !g.world,
          'The classified result keeps the crossing photo and releases the hidden road during the ending');
      }
      if (mode.id === 'escape') {
        await ui.start();
        g.phase = 'play';
        const parked = g.player.mesh.position.clone();
        for (let frame = 0; frame < 60 * 120 && g.phase === 'play'; frame++) g.simulate(1 / 60);
        check(g.phase==='arrest' && g.player.health>0 && g.elapsed<=12,
          map.id + ': a nearby cruiser can stop an idle driver before destroying their car');
        while(g.phase==='arrest')g.simulate(1/60);
        check(g.getaway.arrest.spoken && document.querySelector('.result h1')?.textContent==='BUSTED',
          map.id + ': the officers finish the arrest automatically');
        check(g.player.mesh.position.distanceTo(parked) < 15,
          map.id + ': pinning the player must not shove the car down the route');
      }
      results.push({map:map.id,mode:mode.id,finish:mode.id==='cruise'?'open-ended':required});
    }
    ui.map=maps.find(map=>map.id==='neon');
    ui.mode=modes.find(mode=>mode.id==='sprint');
    ui.vehicle=vehicles.find(vehicle=>vehicle.kind==='bike');
    await ui.start();
    check(g.actors.length===6 && g.actors.every(actor=>actor.spec.kind==='bike'),
      'A motorcycle meet has six motorcycle riders');
    check(new Set(g.actors.map(actor=>actor.spec.id)).size===6,'Each motorcycle has a distinct rider and machine');
    // Enter through the game loop. A direct updatePlayer() call alone bypasses
    // the production collision/timing phase and can hide a broken pickup.
    ui.vehicle=vehicles[0];ui.mode=modes.find(mode=>mode.id==='time');await ui.start();g.phase='play';
    const hero=g.player, bottle=g.bottles.items[0], dt=1/60;
    const aim=new Vector3(Math.sin(bottle.yaw),0,Math.cos(bottle.yaw));
    hero.mesh.position.set(bottle.x-aim.x*8,bottle.y,bottle.z-aim.z*8);
    hero.heading=hero.mesh.rotation.y=Math.atan2(-aim.x,-aim.z);
    hero.speed=25;hero.velocityX=aim.x*25;hero.velocityZ=aim.z*25;
    hero.boost=11;g.rememberPose(hero.mesh);g.keys={KeyW:true};
    for(let i=0;i<40 && !hero.pickupNotice;i++)g.simulate(dt);
    ui.updateHUD(g.hudState());
    check(bottle.lap===hero.lap && hero.lastRefill===36 && hero.boost>47 && !bottle.anchor.visible,
      'The racing simulation collects the canister and removes it during this lap');
    check(ui.driveNote.textContent.includes('+36%'), 'Pickup is announced on the driving HUD');
    g.keys={KeyW:true,ShiftLeft:true};
    const charged=hero.boost;
    for(let i=0;i<10;i++)g.simulate(dt);ui.updateHUD(g.hudState());
    check(hero.boosting && hero.boost<charged && ui.nitroLabel.textContent==='BOOSTING','Shift spends the collected charge');
    hero.pickupNotice=0;g.keys={KeyW:true,Space:true,KeyA:true};
    const before=hero.boost;
    for(let i=0;i<29;i++)g.simulate(dt);ui.updateHUD(g.hudState());
    check(hero.drifting && hero.driftMetres>5 && hero.boost>before+5.5*29*dt,
      'A steered handbrake slide earns more charge than passive recovery');
    check(ui.driveNote.textContent.includes('DRIFT'),'Drift distance appears on the driving HUD');
    g.keys={KeyW:true};g.simulate(dt);check(hero.lastDrift>=5,'Releasing the handbrake banks the drift');

    // Pause can arrive after progression but before the next periodic HUD tick.
    hero.next=2;g.togglePause();
    check(ui.root.querySelector('#checkpoint').textContent.includes('2 /'),'Pause freezes the authoritative checkpoint');
    g.returnToCheckpoint();
    check(hero.next===2 && hero.speed===0,'Recovering keeps the checkpoint shown on pause');

    const speeds=[];
    const original=Object.getOwnPropertyDescriptor(navigator,'getGamepads');
    try {
      for(const throttle of [.25,1]){
        ui.map=maps[0];ui.mode=modes.find(m=>m.id==='time');ui.vehicle=vehicles[0];await ui.start();g.phase='play';
        const pad={axes:[0,0],buttons:Array.from({length:17},()=>({value:0,pressed:false}))};pad.buttons[7].value=throttle;
        Object.defineProperty(navigator,'getGamepads',{configurable:true,value:()=>[pad]});
        for(let i=0;i<60;i++)g.updatePlayer(1/60);
        speeds.push(g.player.speed);
      }
      check(speeds[0]>0 && speeds[1]>speeds[0]*1.5,'Analog trigger retains partial throttle');
      const pad = index => ({index, axes:[0,0], buttons:Array.from({length:17},()=>({value:0,pressed:false}))});
      const idle = pad(0), steering = pad(1);
      Object.defineProperty(navigator,'getGamepads',{configurable:true,value:()=>[idle,steering]});
      steering.buttons[14].pressed = true;
      g.keys = {}; g.player.steerInput = 0; g.updatePlayer(1/60);
      check(g.player.steerInput < 0 && g.readGamepad() === steering, 'The active controller can steer left on its D-pad');
      steering.buttons[14].pressed = false; steering.buttons[15].pressed = true;
      g.player.steerInput = 0; g.updatePlayer(1/60);
      check(g.player.steerInput > 0, 'D-pad right steers in the opposite direction');
      Object.defineProperty(navigator,'getGamepads',{configurable:true,value:()=>{throw new DOMException('Unavailable','SecurityError');}});
      g.keys = {ArrowLeft:true}; g.player.steerInput = 0; g.updatePlayer(1/60);
      check(g.player.steerInput < 0, 'Keyboard steering works when the browser restricts controller access');
    } finally {if(original)Object.defineProperty(navigator,'getGamepads',original);else delete navigator.getGamepads;}
    ui.exitToHome();return {cases:results,analog_trigger_speeds:speeds,scope:'Gate-placement progression fixtures and synthetic gamepad; not physical device acceptance'};
  });
  assert.deepEqual(errors,[]);console.log('MODE CONTRACTS PASS',JSON.stringify(result));
} finally {await browser?.close();server.kill();}
