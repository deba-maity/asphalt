import assert from 'node:assert/strict';
import {spawn} from 'node:child_process';
import {setTimeout as delay} from 'node:timers/promises';
import {mkdir,writeFile} from 'node:fs/promises';
import {chromium} from 'playwright';
const server=spawn(process.execPath,['server.js'],{env:{...process.env,PORT:'5179',HMR_PORT:'24684'},stdio:'ignore',windowsHide:true});
let browser;
try {
  for(let i=0;i<150;i++){try{if((await fetch('http://127.0.0.1:5179')).ok)break;}catch{}await delay(100);}
  browser=await chromium.launch({headless:true,args:['--use-angle=swiftshader','--enable-unsafe-swiftshader']});
  const page=await browser.newPage({viewport:{width:640,height:400}}),errors=[];
  page.on('pageerror',e=>errors.push(e.message));
  page.on('console',m=>{if(m.type()==='error')errors.push(m.text()+' '+m.location().url);});
  await page.goto('http://127.0.0.1:5179/scripts/asset-review.html');
  await page.waitForFunction(()=>window.ready,null,{timeout:90000});
  const report=await page.evaluate(async()=>{
    const THREE=await import('/node_modules/three/build/three.module.js');
    const {createVehicle,animateVehicle,alignVehicleToSurface,disposeVehicle}=await import('/src/vehicle.js');
    const {vehicles}=await import('/src/data.js');
    const {modelFootprint}=await import('/src/contact.js');
    const {World}=await import('/src/world.js');
    const probe=Object.assign(Object.create(World.prototype),{materialCache:new Map(),materials:[],textures:[]});
    const textures=[new THREE.Texture(),new THREE.Texture()];
    for(const texture of textures) texture.toJSON=()=>{throw Error("Material lookup encoded a district texture");};
    const [map,normalMap]=textures;
    const paint=probe.material({map,normalMap,color:0xffffff});
    if(probe.material({map,normalMap,color:0xffffff})!==paint ||
       probe.material({map:normalMap,normalMap:map,color:0xffffff})===paint ||
       probe.material({map,normalMap,color:0x00ff00})===paint)throw Error("Distinct district materials share a cache entry");
    for(const resource of [...probe.materials,...textures])resource.dispose();
    const {Effects}=await import('/src/effects.js');const {SkidTrails}=await import('/src/skid-trails.js');
    const scene=new THREE.Scene(),camera=new THREE.PerspectiveCamera(40,1.6,.1,200);
    const renderer=new THREE.WebGLRenderer();renderer.setSize(480,300);
    scene.add(new THREE.HemisphereLight(0xffffff,0x333333,2));
    // Exercise a cold district load after the placeholder has actually been
    // uploaded. Decoding the image in JS alone cannot detect stale GPU storage.
    const {districtTexture}=await import('/src/district-images.js');
    const image=document.createElement('canvas'); image.width=16;image.height=8;
    const ctx=image.getContext('2d');ctx.fillStyle='#00ff00';ctx.fillRect(0,0,16,8);
    let resolveImage;
    const loaded=new Promise(resolve=>{resolveImage=resolve;});
    const texture=districtTexture(image.toDataURL(),'#ff0000',resolveImage);
    const swatch=new THREE.Scene(), plane=new THREE.PlaneGeometry(2,2);
    const swatchMat=new THREE.MeshBasicMaterial({map:texture});
    swatch.add(new THREE.Mesh(plane,swatchMat));
    const ortho=new THREE.OrthographicCamera(-1,1,1,-1,.1,4);ortho.position.z=1;
    const gl=renderer.getContext(), pixel=new Uint8Array(4);
    function sampleSwatch(channel) {
      renderer.render(swatch,ortho);
      gl.readPixels(8,8,1,1,gl.RGBA,gl.UNSIGNED_BYTE,pixel);
      if(gl.getError()!==gl.NO_ERROR || pixel[channel]<250 || pixel[1-channel]>5)
        throw Error('District texture upload returned '+Array.from(pixel));
    }
    sampleSwatch(0);await loaded;sampleSwatch(1);
    texture.dispose();plane.dispose();swatchMat.dispose();
    // Read the actual post-process pixels. The same movement should stretch
    // peripheral markings while keeping the rider and brake light sharp.
    const {nitroLens}=await import('/src/nitro-lens.js');
    const exposure=nitroLens(renderer),surface=new THREE.Scene(),quad=new THREE.PlaneGeometry(2,2);
    const bands=new THREE.ShaderMaterial({vertexShader:'void main(){gl_Position=vec4(position.xy,0.,1.);}',
      fragmentShader:'void main(){float light=step(.5,fract(gl_FragCoord.x/7.));gl_FragColor=vec4(vec3(light),1.);}'});
    surface.add(new THREE.Mesh(quad,bands));
    const view=new THREE.PerspectiveCamera(60,1.6,.1,200);view.position.set(0,2,5.7);view.lookAt(0,1.1,-2);view.updateMatrixWorld();
    const rider={mesh:new THREE.Group(),spec:{kind:"bike"},speed:36,nitroPressure:0,velocityX:0,velocityZ:-36};
    function readExposure(width,height){
      renderer.render(surface,ortho);exposure.render(rider,view);
      const pixels=new Uint8Array(width*height*4);
      gl.readPixels(0,0,width,height,gl.RGBA,gl.UNSIGNED_BYTE,pixels);return pixels;
    }
    const exposureResults=[];
    for(const [width,height] of [[480,300],[240,450]]){
      renderer.setSize(width,height);view.aspect=width/height;view.updateProjectionMatrix();
      rider.nitroPressure=0;const dry=readExposure(width,height);
      rider.nitroPressure=1;rider.speed=0;const stationary=readExposure(width,height);
      rider.speed=36;const wet=readExposure(width,height);let edgeTotal=0,edgePixels=0,centreChange=0;
      const eye=new THREE.Vector3(0,1.08,0).project(view);
      const centreX=(eye.x+1)*width/2,centreY=(eye.y+1)*height/2;
      for(let y=0;y<height;y++)for(let x=0;x<width;x++){
        const i=(y*width+x)*4,change=Math.abs(wet[i]-dry[i]);
        if(dry[i]!==stationary[i])throw Error("Road exposure at a standstill");
        if((x<width*.13 || x>width*.87) && y>height*.20 && y<height*.75){edgeTotal+=change;edgePixels++;}
        if(Math.abs(x-centreX)<height*.065 && Math.abs(y-centreY)<height*.075)centreChange=Math.max(centreChange,change);
      }
      const edgeMean=edgeTotal/edgePixels;exposureResults.push({width,height,edgeMean,centreChange});
      if(edgeMean<8 || centreChange>1 || gl.getError()!==gl.NO_ERROR)
        throw Error("Nitro exposure lost its peripheral trail or softened the rider: "+JSON.stringify(exposureResults));
    }
    renderer.setSize(480,300);
    exposure.dispose();quad.dispose();bands.dispose();
    const trafficScene=new THREE.Scene(),trafficCamera=new THREE.PerspectiveCamera(37,1.6,.1,50);
    trafficScene.add(new THREE.HemisphereLight(0xffffff,0x444444,.7));
    trafficCamera.position.set(0,1.15,5.9);trafficCamera.lookAt(0,.84,0);
    for(const commuter of ["hatch","coupe"]){
      const car=createVehicle({kind:"car",commuter},"#32455a");
      trafficScene.add(car);
      const sample=(side,braking,time)=>{
        car.userData.signalSide=side;
        animateVehicle(car,0,false,time,0,braking,false,.1);
        renderer.render(trafficScene,trafficCamera);
        const pixels=new Uint8Array(480*300*4);
        gl.readPixels(0,0,480,300,gl.RGBA,gl.UNSIGNED_BYTE,pixels);
        return pixels;
      };
      const off=sample(0,false,.1),left=sample(-1,false,.1),right=sample(1,false,.1),brake=sample(0,true,.52);
      function changed(image,start,end,channel){
        let count=0;
        for(let y=0;y<300;y++)for(let x=start;x<end;x++){
          const at=(y*480+x)*4+channel;
          if(image[at]>off[at]+18)count++;
        }
        return count;
      }
      if(changed(left,0,240,1)<4 || changed(right,240,480,1)<4 || changed(brake,0,480,0)<8)
        throw Error("Civilian rear lenses must visibly indicate each side and braking: "+commuter);
      disposeVehicle(car);
    }
    const results=[];
    for(const spec of vehicles) {
      const model=createVehicle(spec,spec.color);scene.add(model);
      const measured=modelFootprint(model),baked=model.userData.footprint;
      const support=(shape,x,z)=>Math.max(...shape.points.map(p=>p.x*x+p.z*z));
      for(let k=0;k<32;k++){
        const t=k*Math.PI/16,x=Math.cos(t),z=Math.sin(t);
        if(Math.abs(support(measured,x,z)-support(baked,x,z))>.002)
          throw Error("Baked contact differs from visible body: "+spec.name);
      }
      if(Math.abs(measured.top-baked.top)>.002 || Math.abs(measured.bottom-baked.bottom)>.002)
        throw Error("Baked contact differs vertically: "+spec.name);
      const rims=model.userData.wheelExposure;
      if(!rims || rims.faces.some(face=>face.visible) || rims.faces.length!==4)throw Error("Incorrect stationary wheel exposure: "+spec.name);
      let handError=0, bootError=0;
      for(let i=0;i<180;i++){
        animateVehicle(model,35,true,i/60,Math.sin(i/45)*.6,i>140,true,1/60);
        model.updateMatrixWorld(true);
        const data=model.userData;
        if(data.rider)for(const arm of data.rider.arms){
          const expected=new THREE.Vector3(arm.side*(data.gripWidth??.46),data.gripHeight-data.handlebars.position.y,data.gripOffset??.58);
          data.handlebars.localToWorld(expected);
          handError=Math.max(handError,expected.distanceTo(arm.glove.getWorldPosition(new THREE.Vector3())));
        }
        if(data.footrest && i>80)for(const leg of data.rider.legs){
          const [x,y,z]=data.footrest;
          const expected=data.bikeParts.bodies[0].localToWorld(new THREE.Vector3(x*leg.side,y,z));
          const actual=leg.boot.localToWorld(new THREE.Vector3(0,-.057,-.060));
          bootError=Math.max(bootError,expected.distanceTo(actual));
        }
        model.traverse(o=>{if(!o.matrixWorld.elements.every(Number.isFinite))throw Error(`Invalid pose: ${spec.name}`);});
        if(data.bodies && data.bodies[0].quaternion.angleTo(data.bodies[1].quaternion)>.00001)throw Error('Detail levels disagree on suspension pose');
      }
      const moderate=rims.finish.opacity;
      animateVehicle(model,70,false,3,0,false,false,1/60);
      if(moderate<=.015 || rims.finish.opacity<moderate || rims.finish.opacity<.52 || rims.faces.some(face=>!face.visible))
        throw Error("Rim exposure does not follow angular speed: "+spec.name);
      for(let i=0;i<50;i++)animateVehicle(model,35,false,4+i/60,0,false,true,1/60);
      if(rims.rearFinish.opacity>=rims.finish.opacity*.48)
        throw Error("Holding the handbrake should resolve rear spokes while the front rims roll: "+spec.name);
      for(let i=0;i<50;i++)animateVehicle(model,35,false,5+i/60,0,false,false,1/60);
      if(model.userData.rearWheelRate<.99)throw Error("Rear tyres did not regain rolling speed: "+spec.name);
      if(bootError>.001)throw Error(`Riding boot leaves peg: ${spec.name} / ${bootError}`);
      if(handError>.00001)throw Error(`Rider hands detach: ${spec.name} / ${handError}`);
      const data = model.userData;
      if (data.rider) {
        for(let i=0;i<75;i++) animateVehicle(model, 0, false, i/60, 0, false, false, 1/60);
        model.updateMatrixWorld(true);
        const foot = data.rider.legs[0].boot.getWorldPosition(new THREE.Vector3());
        if (data.rider.footDown < .99 || foot.y > .22) throw Error("Stopped rider cannot reach the ground: "+spec.name);
        for(let i=0;i<120;i++) animateVehicle(model, 29, false, i/60, -.85, true, false, 1/60);
        const braced = data.rider.torso.position.y;
        const cast=data.castPose;
        if(!cast || cast.uniforms.weight.value<.6 ||
          cast.uniforms.tileOrigin.value.z!==cast.offsets[3].x ||
          cast.uniforms.tileOrigin.value.w!==cast.offsets[3].y)
          throw Error("Ground shadow misses the banked rider: "+spec.name);
        if (data.leanRig.rotation.z >= -.30 || data.rider.lean <= .68 || data.rider.footDown > .02)
          throw Error("Right turn must bank and move the rider toward the right: "+spec.name);
        for(let i=0;i<90;i++) animateVehicle(model, 42, true, i/60, 0, false, false, 1/60);
        if (braced - data.rider.torso.position.y < .06) throw Error("Rider braking and nitro poses overlap: "+spec.name);
      }
      if (data.activeWing) {
        for(let i=0;i<90;i++) animateVehicle(model, 40, false, i/60, 0, true, false, 1/60);
        if (data.activeWing.rotation.x > -.48) throw Error("Airbrake did not deploy: "+spec.name);
        for(let i=0;i<90;i++) animateVehicle(model, 40, false, i/60, 0, false, false, 1/60);
        if (data.activeWing.rotation.x < -.06) throw Error("Airbrake did not retract: "+spec.name);
      }
      const near=data.wheels.filter(w=>!w.lod);
      if(spec.kind!=="bike"){
        const left=near.find(w=>w.front && w.pivot.position.x<0),right=near.find(w=>w.front && w.pivot.position.x>0);
        for(let i=0;i<120;i++)animateVehicle(model,12,false,i/60,.85,false,false,1/60);
        if(left.pivot.rotation.y<=right.pivot.rotation.y+.006)throw Error("Inside front wheel misses tighter turn: "+spec.name);
        left.spin.rotation.x=0;right.spin.rotation.x=0;
        animateVehicle(model,12,false,2,.85,false,false,1/60);
        if(Math.abs(left.spin.rotation.x*left.radius)>=Math.abs(right.spin.rotation.x*right.radius))
          throw Error("Outer tyre must travel farther: "+spec.name);
        for(const acceleration of [12,-12]){
          data.acceleration=acceleration;
          for(let i=0;i<120;i++)animateVehicle(model,18,false,i/60,0,acceleration<0,false,1/60);
          if(Math.sign(data.body.rotation.x)!==Math.sign(acceleration))
            throw Error("Suspension pitches opposite the load transfer: "+spec.name);
        }
        delete data.acceleration;
      }
      // Across a crest, one axle can still be on the incline while the other
      // has reached the flat deck. Both must meet the surface at their own Z.
      if(data.leanRig)data.leanRig.rotation.z=0;
      const testDeck={points:[8,0,-8].map(z=>new THREE.Vector3(0,0,z)),heightProfile:[1.02,2.30,2.30]};
      const supportPlane=World.prototype.axleSurface({mesh:model,roadBranch:testDeck,roadSlopeX:0,roadSlopeZ:0});
      alignVehicleToSurface(model,supportPlane.y,supportPlane.slopeX,supportPlane.slopeZ);
      model.updateMatrixWorld(true);
      for(const w of near){
        const hub=w.pivot.getWorldPosition(new THREE.Vector3()),deck=2.30-Math.max(0,hub.z)*.16;
        const tyreRadius=w.radius*w.pivot.getWorldScale(new THREE.Vector3()).y;
        if(Math.abs(hub.y-tyreRadius-deck)>.036)throw Error("Tyre misses flyover crest: "+spec.name+" "+(hub.y-tyreRadius-deck));
      }
      model.rotation.y = .94;
      alignVehicleToSurface(model, 4.3, -.12, .15);
      model.updateMatrixWorld(true);
      const up = new THREE.Vector3(0,1,0).applyQuaternion(data.roadRig.getWorldQuaternion(new THREE.Quaternion()));
      if (up.distanceTo(new THREE.Vector3(.12,1,-.15).normalize())>.00001) throw Error("Ramp alignment changed with vehicle heading: "+spec.name);
      alignVehicleToSurface(model, 0);
      model.updateWorldMatrix(true,true);
      const bounds=new THREE.Box3();
      // The soft penumbra extends beyond the vehicle body by design.
      for(const part of data.roadRig.children){
        if(part.name!=="Tyre contact shadow")bounds.expandByObject(part);
      }
      if(bounds.getSize(new THREE.Vector3()).length()>12)throw Error(`Exploded model: ${spec.name}`);
      results.push({name:spec.name,handError,wheels:model.userData.wheels.length});
      disposeVehicle(model);
    }
    const {Game} = await import('/src/game.js');
    const chase = {
      player: {mesh:new THREE.Group(), spec:vehicles[0], speed:48}, phase:"play", reducedMotion:false, shake:0, keys:{}, touch:{},
      camera:new THREE.PerspectiveCamera(60,16/9,.1,550), cameraAnchor:new THREE.Vector3(),
      cameraVelocity:new THREE.Vector3(), cameraLook:new THREE.Vector3(), cameraReady:false,
    };
    for(let tick=0;tick<180;tick++){
      chase.player.mesh.position.z-=48/60;
      Game.prototype.updateCamera.call(chase,1/60);
    }
    const boom = chase.camera.position.z - chase.player.mesh.position.z;
    if(boom<7 || boom>9) throw Error("Chase camera loses the moving car: "+boom);
    chase.player.mesh.position.x+=16;
    Game.prototype.updateCamera.call(chase,1/60);
    if(Math.abs(chase.camera.position.x-chase.player.mesh.position.x)>.01) throw Error("Camera glides across a respawn");
    chase.touch.KeyC=true;
    Game.prototype.updateCamera.call(chase,1/60);
    if(!chase.lookingBack || chase.camera.position.z>=chase.player.mesh.position.z)
      throw Error("Holding the rear-view control must turn the camera around the car");
    delete chase.touch.KeyC;
    Game.prototype.updateCamera.call(chase,1/60);
    if(chase.lookingBack || chase.camera.position.z<=chase.player.mesh.position.z)
      throw Error("Releasing the rear-view control must restore the chase camera");
    const boostShots=[];
    for(const rate of [30,60,120]){
      const test={...chase,reducedMotion:false,cameraReady:false,boostPull:0,cameraAnchor:new THREE.Vector3(),
        cameraLook:new THREE.Vector3(),cameraVelocity:new THREE.Vector3(),camera:new THREE.PerspectiveCamera(57,1.6,.1,250),
        player:{mesh:new THREE.Group(),spec:{kind:"bike"},speed:31,nitroPressure:0,nitroSpool:0}};
      const step=()=>Game.prototype.updateCamera.call(test,1/rate);
      for(let i=0;i<2*rate;i++)step();
      const base=test.camera.fov,back=test.camera.position.z,sequence=[];
      for(let i=1;i<=2*rate;i++){
        const t=i/rate;test.player.boosting=true;test.player.nitroSpool=Math.min(1,t*2.2);
        test.player.nitroPressure=Math.min(1,t*.92);const last=test.camera.fov;step();
        if(Math.abs(last-test.camera.fov)>.71)throw Error("Abrupt nitro change in field of view");
        if(i===Math.round(rate*.4) || i===2*rate)sequence.push(test.camera.fov-base);
      }
      if(sequence[0]<.5 || sequence[0]>sequence[1] || test.camera.position.z-back<.30)throw Error("Missing camera pull on boost");
      test.player.boosting=false;test.player.nitroSpool=test.player.nitroPressure=0;
      for(let i=0;i<2*rate;i++)step();
      if(Math.abs(test.camera.fov-base)>.03 || Math.abs(test.camera.position.z-back)>.02)throw Error("TPP did not settle after boost");
      test.reducedMotion=true;test.player.nitroPressure=test.player.nitroSpool=1;test.player.boosting=true;
      for(let i=0;i<2*rate;i++)step();
      if(Math.abs(test.camera.fov-57)>.02 || Math.abs(test.camera.position.z-back)>.02)throw Error("Reduced motion introduced camera pull");
      boostShots.push(sequence);
    }
    if(Math.abs(boostShots[0][0]-boostShots[2][0])>.18)throw Error("Boost response changes with refresh rate");
    const streetCar=createVehicle(vehicles.find(v=>v.id==="car3"));
    scene.add(streetCar);
    camera.position.set(5,3,-8);camera.lookAt(0,.6,0);renderer.render(scene,camera);
    const closeStreet=renderer.info.render.triangles;
    camera.position.set(24,10,-60);camera.lookAt(0,.6,0);renderer.render(scene,camera);
    const farStreet=renderer.info.render.triangles;
    if(farStreet>=closeStreet*.23 || renderer.info.render.calls>10) throw Error("Distant street car still draws its close wheel assemblies");
    disposeVehicle(streetCar);
    const car=createVehicle(vehicles[0]);scene.add(car);scene.updateMatrixWorld(true);
    camera.position.set(5,3,-8);camera.lookAt(0,.6,0);renderer.render(scene,camera);
    const near=renderer.info.render.triangles;
    camera.position.set(24,10,-48);camera.lookAt(0,.6,0);renderer.render(scene,camera);
    const far=renderer.info.render.triangles;
    if(far>=near*.5)throw Error(`Distance mesh budget not reduced: ${near}/${far}`);
    const effects=new Effects(scene),skids=new SkidTrails(scene);
    effects.emit(new THREE.Vector3(0,1,0),0xffaa33,60,2);effects.update(.05);
    const actor={mesh:car,onRoad:true},world={roadSurfaceY:0};
    skids.sample(actor,world,true);car.position.z+=.5;skids.sample(actor,world,true);skids.update(.01);
    camera.position.set(5,3,-8);camera.lookAt(0,.6,0);renderer.render(scene,camera);
    const {captureFinishPhoto} = await import('/src/finish-photo.js');
    const guide = new THREE.Group(); guide.name = 'instances:routeGuidanceArrows:test'; scene.add(guide);
    const photoGame = {scene,camera,renderer,lowPower:true,player:{mesh:car,spec:vehicles[0],surfaceY:0},
      world:{group:scene,map:{name:'Test circuit',accent:'#aceeaa'},finishForward:new THREE.Vector3(0,0,1),finishLine:new THREE.Vector3()}};
    const {loadGridPerson}=await import('/src/grid-people.js');
    const starter=await loadGridPerson("starter"),staff=new THREE.Group();starter.group.add(staff);
    const oldOrientation=new THREE.Quaternion(),palm=new THREE.Vector3();
    const smooth=t=>THREE.MathUtils.smoothstep(t,0,1);
    for(let i=0;i<196;i++){
      const seconds=i/25,lift=smooth((seconds-4.8)/.93)*(1-.68*smooth((seconds-6.58)/.6));
      const wave=Math.sin((seconds-5.05)*4)*smooth((seconds-5)/.78);
      starter.walkToMark((seconds-3.99)/1.18);starter.pose(wave,lift,seconds);
      staff.rotation.set(.15-.18*lift,.10-.16*wave,1.35-.93*lift+.68*wave*lift);
      starter.holdFlag(staff);
      starter.arms.R.end.getWorldPosition(palm);
      if(palm.distanceTo(staff.getWorldPosition(new THREE.Vector3()))>.13)
        throw Error("Signal staff is outside the starter's palm");
      if(i && oldOrientation.angleTo(staff.quaternion)>.49)
        throw Error("Flag jumps between adjacent film frames at "+seconds+": "+oldOrientation.angleTo(staff.quaternion));
      oldOrientation.copy(staff.quaternion);
    }
    starter.dispose();
    const originalRender = renderer.render.bind(renderer), exposures=[];
    renderer.setDrawingBufferSize(200,350,.7);
    const originalBuffer = [renderer.domElement.width,renderer.domElement.height,true];
    renderer.render = (s,c) => {
      exposures.push([renderer.domElement.width,renderer.domElement.height,guide.visible]);
      return originalRender(s,c);
    };
    const print = captureFinishPhoto(photoGame,'Finished',12.3);
    renderer.render = originalRender;
    if(print.width!==960 || print.height!==629 || String(exposures[0])!=='1440,810,false' ||
      String(exposures[1])!==String(originalBuffer) ||
      renderer.getPixelRatio()!==.7) throw Error('Photo resolution, navigation overlay or restored race buffer: '+JSON.stringify(exposures));
    const shaders=renderer.info.programs.length;
    effects.dispose();skids.dispose();disposeVehicle(car);renderer.dispose();renderer.forceContextLoss();
    return {fleet:results,triangles:{near,far,closeStreet,farStreet},exposureResults,shaders,scope:'Software-rendered asset contracts; no desktop window, native GPU or driving acceptance'};
  });
  assert.deepEqual(errors,[],'No shader or browser errors');
  await mkdir('artifacts',{recursive:true});await writeFile('artifacts/visual-contracts.json',JSON.stringify(report,null,2));
  console.log(JSON.stringify({result:'PASS',fleet:report.fleet.length,triangles:report.triangles,shaders:report.shaders}));
} finally {await browser?.close();server.kill();}
