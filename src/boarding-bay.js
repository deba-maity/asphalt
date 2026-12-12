import {shoeSounds} from "./footsteps.js";
import * as THREE from "three";
import {motorcyclePerformance} from "./motorcycle-performance.js";
import {createVehicle, disposeVehicle, alignVehicleToSurface, seatBikePassenger} from "./vehicle.js";
import {getawayPerformer} from "./getaway-cast.js";
import {rigBoardingDoors} from "./boarding-doors.js";
import {pixelRatioFor,presentationDeadline} from "./timing.js";
import {warmDraws} from "./course-warmup.js";
import {stagedPhoto} from "./film-photo.js";
import {parkRoadHelmet} from "./riding-helmet.js";

const bayPlate=new URL("./cinematic/yard-front.webp",import.meta.url).href;
const asphalt=new URL("./architecture/asphalt.webp",import.meta.url).href;
const latchSound=new URL("./cinematic/boarding-latch.mp3",import.meta.url).href;
const clamp=THREE.MathUtils.clamp, smooth=THREE.MathUtils.smoothstep;

function walkway(points){
  const curve=new THREE.CatmullRomCurve3(points,false,"centripetal");
  return {length:curve.getLength(),at:(u,out)=>curve.getPointAt(clamp(u,0,1),out)};
}
function approachDistance(seconds,length,pace){
  const ramp=.44,run=length/pace+ramp;
  const t=clamp(seconds,0,run),left=run-t;
  if(t<ramp)return pace*t*t/(2*ramp);
  if(left<ramp)return length-pace*left*left/(2*ramp);
  return pace*(t-ramp*.5);
}

// The stage and loading code share the race WebGL context. This scene exists
// only between choosing a co-driver and the starter dropping the flag.
export function openBoardingBay(layer,game,{spec,color,person,back,ready}) {
  const screen=document.createElement("section"), bike=spec.kind==="bike";
  screen.className="screen boarding-bay";screen.tabIndex=-1;
  screen.setAttribute("aria-label","Walk "+person.name+" back to the "+spec.name);
  screen.innerHTML='<div class="bay-view"></div><header class="bay-top"><button class="back" type="button">← Yard</button><span></span><button type="button" class="bay-skip" data-action="skip-boarding">Skip scene ↗</button></header>'+
    '<footer class="bay-footer"><div><small class="bay-crew"></small><h2></h2><p></p></div></footer>';
  layer.replaceChildren(screen);
  const host=screen.querySelector(".bay-view"), title=screen.querySelector("h2"), help=screen.querySelector("p");

  screen.querySelector(".bay-top span").textContent=spec.name;
  screen.querySelector(".bay-crew").textContent="YOU + "+person.name.toUpperCase();
  const events=new AbortController(), opts={signal:events.signal};
  let closed=false,frame=0,last=0,lastPaint=0,phase="walk",t=0,walk=0,companion=0;
  let prepare,firstPicture=true;
  screen.setAttribute("aria-busy","true");
  let walkTime=0,walkPace=0,guestPace=0;
  const shoes=shoeSounds();
  let latchOpen=false,latchClosed=false,latch;
  const listen=(node,type,fn)=>node.addEventListener(type,fn,opts);

  const point=(x,y,z)=>new THREE.Vector3(x,y,z);
  game.clearPreview();game.prepareRenderer();
  const renderer=game.renderer,oldExposure=renderer.toneMappingExposure,oldShadows=renderer.shadowMap.enabled;
  renderer.shadowMap.enabled=false;renderer.toneMappingExposure=1.10;
  const canvas=renderer.domElement;canvas.className="bay-canvas";host.append(canvas);
  const scene=new THREE.Scene();scene.background=new THREE.Color(0x303337);
  const camera=new THREE.PerspectiveCamera(38,1,.05,85);
  const props=new THREE.Group();scene.add(props);
  const textures=[],materials=[],geometries=[],loads=[];
  function texture(url) {
    const map=stagedPhoto(url,loads);textures.push(map);return map;
  }
  function prop(geometry,material,x,y,z) {
    geometries.push(geometry);materials.push(material);
    const mesh=new THREE.Mesh(geometry,material);mesh.position.set(x,y,z);props.add(mesh);return mesh;
  }
  const plate=texture(bayPlate);
  // The lower half of this photograph depicts the apron. Only project its
  // upper half onto the wall; the real floor meets the photographed sills.
  plate.wrapS=THREE.RepeatWrapping;plate.repeat.set(1.65,.72);plate.offset.y=.28;
  const wall=prop(new THREE.PlaneGeometry(60,6.4),new THREE.MeshBasicMaterial({map:plate,toneMapped:false}),-6,3.18,0);
  wall.rotation.y=Math.PI/2;
  const road=texture(asphalt);road.wrapS=road.wrapT=THREE.RepeatWrapping;road.repeat.set(11,11);
  const floor=prop(new THREE.PlaneGeometry(60,60),new THREE.MeshStandardMaterial({map:road,color:0x45474b,roughness:.60,metalness:.13}),0,-.012,0);
  floor.rotation.x=-Math.PI/2;
  const stripe=new THREE.MeshStandardMaterial({color:0xbba683,roughness:.85});
  for(const x of [-2.25,2.25]) prop(new THREE.BoxGeometry(.055,.009,6.8),stripe,x,-.004,0);
  prop(new THREE.BoxGeometry(4.55,.009,.055),stripe,0,-.004,-3.4);
  const hemi=new THREE.HemisphereLight(0xf4dfcb,0x536371,1.68);scene.add(hemi);
  const key=new THREE.DirectionalLight(0xffe3bd,2.25);key.position.set(4,7,-4);scene.add(key);
  const rim=new THREE.DirectionalLight(0xc3e7fb,2.05);rim.position.set(-6,4,5);scene.add(rim);
  const rubber=new THREE.MeshStandardMaterial({color:0x242628,roughness:.82});
  const tyre=new THREE.TorusGeometry(.29,.12,10,32);
  const steel=new THREE.MeshStandardMaterial({color:0x6d7270,roughness:.64,metalness:.56});
  const amber=new THREE.MeshStandardMaterial({color:0xb17c39,roughness:.71});
  for(const z of [-5.7,5.9]){
    for(let i=0;i<3;i++){
      const spare=prop(tyre,rubber,-4.92,.13+i*.225,z);
      spare.rotation.x=Math.PI/2+(i===2?.035:0);
    }
    prop(new THREE.CylinderGeometry(.10,.13,1.03,12),amber,-4.82,.51,z+1.03);
    prop(new THREE.CylinderGeometry(.108,.108,.08,12),steel,-4.82,.84,z+1.03);
  }
  scene.environment=game.environment;scene.environmentIntensity=1.20;
  loads.push(game.studioLighting().then(env=>{if(!closed && env)scene.environment=env;}));
  const car=createVehicle(spec,color);alignVehicleToSurface(car,0);scene.add(car);
  if(car.userData.rider)car.userData.rider.lod.visible=false;
  const pillion=bike?seatBikePassenger(car,person):null;
  if(pillion)pillion.visible=false;
  const doors=bike?null:rigBoardingDoors(car),motorcycle=bike?motorcyclePerformance(car):null;
  const width=doors?.halfWidth??.51, doorZ=doors?.doorZ??-.09;
  const tail=Math.max(...car.userData.footprint.points.map(p=>p.z));
  const driverPath=walkway([point(.13,0,tail+4.7),point(-width-.57,0,tail+1.08),motorcycle?motorcycle.stand(false,-1,point()):point(-width-.43,0,doorZ)]);
  const passengerPath=walkway([point(1.35,0,tail+5.15),point(bike?-.52:width+.72,0,tail+.97),motorcycle?motorcycle.stand(true,-1,point()):point(width+.52,0,doorZ+.12)]);
  const shadowCanvas=document.createElement("canvas");shadowCanvas.width=64;shadowCanvas.height=64;
  const ctx=shadowCanvas.getContext("2d"),shade=ctx.createRadialGradient(32,32,1,32,32,32);
  shade.addColorStop(0,"rgba(255,255,255,.75)");shade.addColorStop(1,"rgba(255,255,255,0)");ctx.fillStyle=shade;ctx.fillRect(0,0,64,64);
  const shadowMap=new THREE.CanvasTexture(shadowCanvas);textures.push(shadowMap);
  for(const [z,color] of [[-5,0xe49c62],[1.7,0x58bbc8],[8.3,0xe383a4]]){
    const glow=new THREE.MeshBasicMaterial({map:shadowMap,color,transparent:true,opacity:.16,
      depthWrite:false,blending:THREE.AdditiveBlending});
    const pool=prop(new THREE.PlaneGeometry(8,5.8),glow,-3.4,.004,z);pool.rotation.x=-Math.PI/2;
  }
  function contactShadow() {
    const shadow=prop(new THREE.PlaneGeometry(.76,.44),new THREE.MeshBasicMaterial({map:shadowMap,color:0x151115,transparent:true,depthWrite:false}),0,.009,0);
    shadow.rotation.x=-Math.PI/2;
    return shadow;
  }
  const driverShadow=contactShadow(), guestShadow=contactShadow();
  let actorDriver,actorGuest;
  for(const role of [person.id,"driver"]){
    loads.push(getawayPerformer(role).then(actor=>{
      if(closed){actor.dispose();return;}
      if(role==="driver")actorDriver=actor;else actorGuest=actor;
      if(bike)parkRoadHelmet(actor,car,role!=="driver");
      scene.add(actor.root);
    }));
  }
  Promise.allSettled([...loads,car.userData.shadowReady]).then(()=>{
    if(closed)return;
    if(!actorDriver || !actorGuest){finish();return;}
    prepare=warmDraws(renderer,scene,camera,[scene]);wake();
  });
  const tangent=point(0,0,0),previousPoint=point(0,0,0);
  const left=point(0,0,0),right=point(0,0,0);
  const focus=point(0,0,0), eye=point(0,0,0), endLeft=point(0,0,0), endRight=point(0,0,0);
  const viewRight=point(0,0,0),viewUp=point(0,0,0),relative=point(0,0,0);
  const hull=car.userData.footprint;
  driverPath.at(1,endLeft);passengerPath.at(1,endRight);
  function cue(sound,volume,pitch=1){
    if(!game.audio.enabled || document.hidden)return;
    sound.volume=volume;sound.playbackRate=pitch;sound.currentTime=0;sound.play().catch(()=>{});
  }
  function copy(){
    screen.dataset.beat=phase;
    if(phase==="walk"){
      title.textContent=spec.name;
      help.textContent="";
    }else{
      title.textContent=bike?"Mounting up":"Boarding the "+spec.name;
      help.textContent="";
    }
  }
  function advance(dt){
    if(phase==="walk"){
      const delta=dt*(game.reducedMotion?2.2:1);
      walkTime+=delta;
      const next=approachDistance(walkTime,driverPath.length,1.62)/driverPath.length;
      const nextGuest=approachDistance(Math.max(0,walkTime-.19),passengerPath.length,1.57)/passengerPath.length;
      walkPace=delta?(next-walk)*driverPath.length/delta:0;
      guestPace=delta?(nextGuest-companion)*passengerPath.length/delta:0;
      walk=next;companion=nextGuest;
      if(walk>=.999 && companion>=.999){phase="board";t=0;copy();}
    }else if(phase==="board"){
      t+=dt*(game.reducedMotion?2.2:1);
      if(t>.12 && !latchOpen){
        latchOpen=true;screen.dataset.shot=bike?"mount":"open";
        if(!bike){latch??=new Audio(latchSound);cue(latch,.34,1.17);}
      }
      if(t>1.28 && screen.dataset.shot!=="seated" && !latchClosed){
        screen.dataset.shot="seated";help.textContent=person.name+(bike?" swings onto the pillion.":" slides into the passenger seat.");
      }
      if(t>2.5 && !latchClosed){
        latchClosed=true;screen.dataset.shot="ready";
        if(!bike){latch??=new Audio(latchSound);cue(latch,.61,.91);}
        help.textContent="";
      }
      if(t>=2.8 && screen.dataset.shot==="ready"){
        screen.dataset.shot=bike?"pillion":"cabin";

        title.textContent=person.name;help.textContent="";

      }
      const tail=.65;
      if(t>=(bike?4.05:2.8)+tail*(game.reducedMotion?2.2:1)){finish();return;}
    }
  }
  function render(){
    driverPath.at(walk,left);passengerPath.at(companion,right);
    const boarding=phase==="board";
    if(boarding && !bike){
      const enterLeft=smooth(t,.72,1.67),enterRight=smooth(t,.97,2.04);
      left.x=THREE.MathUtils.lerp(endLeft.x,bike?0:-width*.36,enterLeft);
      right.x=THREE.MathUtils.lerp(endRight.x,bike?0:width*.36,enterRight);
      left.z+=enterLeft*(bike?-.19:-.09);right.z+=enterRight*(bike?.09:-.1);
      left.y=enterLeft*(bike?.56:Math.max(.09,doors.seatY-.32));
      right.y=enterRight*(bike?.62:Math.max(.09,doors.seatY-.32));
      doors?.open(smooth(t,.09,.72)*(1-smooth(t,1.88,2.49)),smooth(t,.30,.89)*(1-smooth(t,2.08,2.70)));
    }
    const walking=phase==="walk";
    driverShadow.position.set(left.x,.012,left.z);
    guestShadow.position.set(right.x,.012,right.z);
    driverShadow.visible=!!actorDriver && (!boarding || t<1.35);
    guestShadow.visible=!!actorGuest && (!boarding || t<1.65);
    if(actorDriver && boarding && motorcycle)motorcycle.perform(actorDriver,false,smooth(t,.02,2.24),t);
    else if(actorDriver){
      const seated=boarding?smooth(t,.72,1.67):0;
      actorDriver.root.visible=!bike || !boarding || t<1.6;
      driverPath.at(Math.min(1,walk+.012),tangent);driverPath.at(Math.max(0,walk-.012),previousPoint);tangent.sub(previousPoint);
      const yaw=Math.atan2(tangent.x,tangent.z),facing=bike?Math.PI-.36:Math.PI/2,toDoor=Math.atan2(Math.sin(facing-yaw),Math.cos(facing-yaw));
      actorDriver.root.rotation.y=yaw+toDoor*(boarding?1:smooth(walk,.84,1));
      actorDriver.root.position.copy(left);actorDriver.root.position.y=-seated*(bike?.18:.58);
      actorDriver.pose(walkTime+t,walk*driverPath.length,walking?walkPace:0,{crouch:seated,reach:boarding?smooth(t,0,.5)*(1-smooth(t,1.4,2.1)):0});
    }
    if(actorGuest && boarding && motorcycle)motorcycle.perform(actorGuest,true,smooth(t,1.27,3.86),t);
    else if(actorGuest){
      const seated=boarding?smooth(t,.97,2.04):0;
      actorGuest.root.visible=!bike || !boarding || t<1.98;
      passengerPath.at(Math.min(1,companion+.012),tangent);passengerPath.at(Math.max(0,companion-.012),previousPoint);tangent.sub(previousPoint);
      const yaw=Math.atan2(tangent.x,tangent.z),facing=bike?Math.PI-.36:-Math.PI/2,toDoor=Math.atan2(Math.sin(facing-yaw),Math.cos(facing-yaw));
      actorGuest.root.rotation.y=yaw+toDoor*(boarding?1:smooth(companion,.82,1));
      actorGuest.root.position.copy(right);actorGuest.root.position.y=-seated*(bike?.20:.56);
      actorGuest.pose(walkTime+t,companion*passengerPath.length,walking?guestPace:0,{crouch:seated,reach:boarding?smooth(t,.15,.68)*(1-smooth(t,1.5,2.15)):0});
    }
    const portrait=camera.aspect<.95;
    const travel=game.reducedMotion?1:smooth(walk,0,1);
    focus.set(.15,portrait?1.03:.87,THREE.MathUtils.lerp((tail+5.15)*.45,doorZ+.12,travel));
    eye.set(portrait?THREE.MathUtils.lerp(.32,.76,travel):.94,.18,portrait?THREE.MathUtils.lerp(.96,-.62,travel):-.36).normalize();
    viewRight.set(eye.z,0,-eye.x).normalize();viewUp.crossVectors(eye,viewRight).normalize();
    const tan=Math.tan(THREE.MathUtils.degToRad(camera.fov*.5));
    let distance=portrait?5.3:6.45;
    function include(x,y,z,padding=0){
      relative.set(x-focus.x,y-focus.y,z-focus.z);
      const depth=relative.dot(eye), horizontal=Math.abs(relative.dot(viewRight))+padding;
      distance=Math.max(distance,depth+horizontal/(tan*camera.aspect*.89),depth+Math.abs(relative.dot(viewUp))/(tan*.69));
    }
    for(const p of hull.points){include(p.x,.05,p.z);include(p.x,car.position.y+hull.top,p.z);}
    for(const p of [left,right]){include(p.x,p.y,p.z,.34);include(p.x,p.y+1.84,p.z,.34);}
    eye.multiplyScalar(distance).add(focus);
    camera.position.copy(eye);camera.lookAt(focus);
    shoes.sync(actorDriver,game.audio.enabled,.21);shoes.sync(actorGuest,game.audio.enabled,.15);
    renderer.render(scene,camera);
  }
  function tick(now){
    frame=0;if(closed || document.hidden || game.displayLost)return;
    if(firstPicture && !prepare?.()){frame=requestAnimationFrame(tick);return;}
    const dt=last?Math.min(.12,(now-last)/1000):0;last=now;
    advance(dt);if(closed)return;
    const due=presentationDeadline(lastPaint,now,1000/(game.lowPower?30:60));
    if(due!==null){
      render();lastPaint=due;
      if(firstPicture){firstPicture=false;prepare=null;screen.removeAttribute("aria-busy");}
    }
    frame=requestAnimationFrame(tick);
  }
  function wake(){
    if(!closed && !document.hidden && !frame){last=0;lastPaint=0;frame=requestAnimationFrame(tick);}
  }
  function resize(){
    const rect=host.getBoundingClientRect();if(!rect.width || !rect.height)return;
    camera.aspect=rect.width/rect.height;camera.updateProjectionMatrix();
    renderer.setPixelRatio(pixelRatioFor(rect.width,rect.height,devicePixelRatio,game.lowPower?1:1.4,game.lowPower?360000:710000,1150));
    renderer.setSize(rect.width,rect.height,false);wake();
  }
  function close(){
    if(closed)return;closed=true;cancelAnimationFrame(frame);events.abort();observer.disconnect();shoes.pause();latch?.pause();
    actorDriver?.dispose();actorGuest?.dispose();doors?.dispose();game.gpuResources.remember(car);disposeVehicle(car);
    for(const m of new Set(materials))m.dispose();for(const g of new Set(geometries))g.dispose();
    for(const map of textures)map.dispose();
    renderer.renderLists.dispose();game.stage.append(canvas);canvas.className="game-canvas";
    renderer.toneMappingExposure=oldExposure;renderer.shadowMap.enabled=oldShadows;game.resize();
  }
  function finish(){if(!closed){close();ready();}}
  function goBack(){if(!closed){close();back();}}
  const observer=new ResizeObserver(resize);observer.observe(host);
  listen(screen.querySelector(".back"),"click",goBack);listen(screen.querySelector(".bay-skip"),"click",finish);
  listen(document,"visibilitychange",()=>{cancelAnimationFrame(frame);frame=0;
    if(document.hidden){shoes.pause();latch?.pause();}else wake();
  });
  car.userData.shadowReady?.then(wake);
  resize();copy();screen.focus({preventScroll:true});wake();
  return {close,controller(_pad,accept,backPressed,skip){
    if(backPressed)goBack();else if(skip || accept)finish();
  },disconnect(){}};
}
