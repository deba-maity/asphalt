import * as THREE from "three";
import {createVehicle, disposeVehicle, alignVehicleToSurface, seatBikePassenger} from "./vehicle.js";
import {getawayPerformer} from "./getaway-cast.js";
import {rigBoardingDoors} from "./boarding-doors.js";
import {pixelRatioFor} from "./timing.js";
import {playCrewVoice} from "./street-meet.js";

const gaitFiles=import.meta.glob("./cinematic/gait-*.webp",{eager:true,import:"default",query:"?url"});
const cabinFiles=import.meta.glob("./cinematic/boarded-*.webp",{eager:true,import:"default",query:"?url"});
const standing=import.meta.glob("./cinematic/walk-*.webp",{eager:true,import:"default",query:"?url"});
const beltLines={mira:"Eyes on the road, handsome.",vega:"Sounds good. Let’s roll.",hana:"I’ve got the turns. You drive.",
  sable:"I’ll call the cut. You take it.",jules:"I’m in. Make this one count.",noor:"Ready when you are."};
const bayPlate=new URL("./cinematic/paddock.webp",import.meta.url).href;
const asphalt=new URL("./architecture/asphalt.webp",import.meta.url).href;
const steps=new URL("./cinematic/paddock-step.mp3",import.meta.url).href;
const latchSound=new URL("./cinematic/boarding-latch.mp3",import.meta.url).href;
const clamp=THREE.MathUtils.clamp, smooth=THREE.MathUtils.smoothstep;

function walkway(points){
  const lengths=[0];
  for(let i=1;i<points.length;i++)lengths.push(lengths[i-1]+points[i].distanceTo(points[i-1]));
  return (t,out)=>{
    const distance=clamp(t,0,1)*lengths.at(-1);
    let i=1;while(i<lengths.length-1 && distance>lengths[i])i++;
    return out.lerpVectors(points[i-1],points[i],(distance-lengths[i-1])/(lengths[i]-lengths[i-1]));
  };
}

// The stage and loading code share the race WebGL context. This scene exists
// only between choosing a co-driver and the starter dropping the flag.
export function openBoardingBay(layer,game,{spec,color,person,back,ready}) {
  const screen=document.createElement("section"), bike=spec.kind==="bike";
  screen.className="screen boarding-bay";screen.tabIndex=-1;
  screen.setAttribute("aria-label","Walk "+person.name+" back to the "+spec.name);
  screen.innerHTML='<div class="bay-view"></div><header class="bay-top"><button class="back" type="button">← Grid</button><span></span><button type="button" class="bay-skip" data-action="skip-boarding">Skip scene ↗</button></header>'+
    '<footer class="bay-footer"><div><small class="bay-crew"></small><h2></h2><p></p></div><button type="button" class="primary bay-action"></button></footer>';
  layer.replaceChildren(screen);
  const host=screen.querySelector(".bay-view"), title=screen.querySelector("h2"), help=screen.querySelector("p");
  let inside=null,boardVoice=null;
  if(!bike){
    inside=new Image();inside.alt=person.name+" buckled into the front passenger seat.";
    inside.className="bay-cabin";inside.src=cabinFiles["./cinematic/boarded-"+person.id+".webp"];inside.hidden=true;
    screen.insertBefore(inside,screen.querySelector("header"));
  }
  const action=screen.querySelector(".bay-action");
  screen.querySelector(".bay-top span").textContent=spec.name;
  screen.querySelector(".bay-crew").textContent="YOU + "+person.name.toUpperCase();
  const events=new AbortController(), opts={signal:events.signal};
  let closed=false, frame=0,last=0,lastPaint=0,phase="walk",t=0,walk=0,companion=0,auto=false,padAxis=0;
  let latchOpen=false,latchClosed=false,stepIndex=0,foot,latch;
  const keys=new Set();
  const listen=(node,type,fn)=>node.addEventListener(type,fn,opts);
  if(inside) listen(inside,"load",()=>{if(screen.dataset.shot==="cabin")inside.hidden=false;});
  const point=(x,y,z)=>new THREE.Vector3(x,y,z);
  game.clearPreview();game.prepareRenderer();
  const renderer=game.renderer,oldExposure=renderer.toneMappingExposure,oldShadows=renderer.shadowMap.enabled;
  renderer.shadowMap.enabled=false;renderer.toneMappingExposure=1.10;
  const canvas=renderer.domElement;canvas.className="bay-canvas";host.append(canvas);
  const scene=new THREE.Scene();scene.background=new THREE.Color(0x303337);
  const camera=new THREE.PerspectiveCamera(38,1,.05,85);
  const props=new THREE.Group();scene.add(props);
  const loader=new THREE.TextureLoader(),textures=[],materials=[],geometries=[];
  function texture(url) {
    const map=loader.load(url,()=>wake(),undefined,()=>wake());
    map.colorSpace=THREE.SRGBColorSpace;textures.push(map);return map;
  }
  function prop(geometry,material,x,y,z) {
    geometries.push(geometry);materials.push(material);
    const mesh=new THREE.Mesh(geometry,material);mesh.position.set(x,y,z);props.add(mesh);return mesh;
  }
  const plate=texture(bayPlate);
  // The lower half of this photograph depicts the apron. Only project its
  // upper half onto the wall; the real floor meets the photographed sills.
  plate.wrapS=THREE.RepeatWrapping;plate.repeat.set(3,.51);plate.offset.y=.49;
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
  game.studioLighting().then(env=>{if(!closed){scene.environment=env;wake();}}).catch(()=>{});
  const car=createVehicle(spec,color);alignVehicleToSurface(car,0);scene.add(car);
  if(car.userData.rider)car.userData.rider.lod.visible=false;
  const pillion=bike?seatBikePassenger(car,person):null;
  if(pillion)pillion.visible=false;
  const doors=bike?null:rigBoardingDoors(car);
  const width=doors?.halfWidth??.51, doorZ=doors?.doorZ??-.09;
  const tail=Math.max(...car.userData.footprint.points.map(p=>p.z));
  const driverPath=walkway([point(.13,0,tail+4.7),point(-width-.57,0,tail+1.08),point(-width-.43,0,doorZ)]);
  const passengerPath=walkway([point(1.35,0,tail+5.15),point(width+.72,0,tail+.97),point(width+.52,0,bike?.35:doorZ+.12)]);
  const shadowCanvas=document.createElement("canvas");shadowCanvas.width=64;shadowCanvas.height=64;
  const ctx=shadowCanvas.getContext("2d"),shade=ctx.createRadialGradient(32,32,1,32,32,32);
  shade.addColorStop(0,"rgba(255,255,255,.75)");shade.addColorStop(1,"rgba(255,255,255,0)");ctx.fillStyle=shade;ctx.fillRect(0,0,64,64);
  const shadowMap=new THREE.CanvasTexture(shadowCanvas);textures.push(shadowMap);
  for(const [z,color] of [[-5,0xe49c62],[1.7,0x58bbc8],[8.3,0xe383a4]]){
    const glow=new THREE.MeshBasicMaterial({map:shadowMap,color,transparent:true,opacity:.16,
      depthWrite:false,blending:THREE.AdditiveBlending});
    const pool=prop(new THREE.PlaneGeometry(8,5.8),glow,-3.4,.004,z);pool.rotation.x=-Math.PI/2;
  }
  function character(id,height) {
    const map=texture(gaitFiles["./cinematic/gait-"+id+".webp"]);map.repeat.set(.25,1);
    const mat=new THREE.SpriteMaterial({map,toneMapped:false,alphaTest:.075,depthWrite:false});
    const sprite=new THREE.Sprite(mat);sprite.center.set(.5,0);sprite.scale.set(height*300/432,height,1);scene.add(sprite);materials.push(mat);
    const shadow=prop(new THREE.PlaneGeometry(.76,.44),new THREE.MeshBasicMaterial({map:shadowMap,color:0x151115,transparent:true,depthWrite:false}),0,.009,0);
    shadow.rotation.x=-Math.PI/2;
    const idle=id==="driver"?null:texture(standing["./cinematic/walk-"+id+".webp"]);
    return {sprite,shadow,map,idle,height};
  }
  const driver=character("driver",1.84),guest=character(person.id,1.73);
  let actorDriver;
  getawayPerformer("driver").then(actor=>{
    if(closed){actor.dispose();return;}actorDriver=actor;scene.add(actor.root);wake();
  }).catch(()=>{});
  const tangent=point(0,0,0),previousPoint=point(0,0,0);
  const left=point(0,0,0),right=point(0,0,0);
  const focus=point(0,0,0), eye=point(0,0,0), endLeft=point(0,0,0), endRight=point(0,0,0);
  const viewRight=point(0,0,0),viewUp=point(0,0,0),relative=point(0,0,0);
  const hull=car.userData.footprint;
  driverPath(1,endLeft);passengerPath(1,endRight);
  function pose(actor,pos,cell,visible=true,atRest=false){
    actor.sprite.visible=visible;actor.shadow.visible=visible;
    const idle=atRest && actor.idle?.image;
    actor.sprite.material.map=idle?actor.idle:actor.map;
    actor.sprite.scale.x=actor.height*(idle?idle.width/idle.height:300/432);
    actor.map.offset.x=cell*.25;actor.sprite.position.copy(pos);
    actor.shadow.position.set(pos.x,.012,pos.z);
  }
  function cue(sound,volume,pitch=1){
    if(!game.audio.enabled || document.hidden)return;
    sound.volume=volume;sound.playbackRate=pitch;sound.currentTime=0;sound.play().catch(()=>{});
  }
  function copy(){
    screen.dataset.beat=phase;
    if(phase==="walk"){
      title.textContent="Walk "+person.name+" to the "+spec.name;
      help.textContent=matchMedia("(pointer: coarse)").matches?"Tap your vehicle to walk over together.":"Walk with W or →, or click your vehicle.";
      action.textContent="Walk to "+(bike?"bike":"car");
    }else if(phase==="door"){
      title.textContent=bike?"Your bike is ready.":"You’ve reached the doors.";
      help.textContent=person.name+(bike?" is waiting by the pillion seat.":" is at the passenger side.");
      action.textContent=bike?"Get on together":"Get in together";
    }else{
      title.textContent=bike?"Mounting up":"Boarding the "+spec.name;
      help.textContent=person.name+(bike?" settles behind you.":" takes the passenger seat.");
      action.hidden=true;
    }
  }
  function interact(){
    if(closed)return;
    if(phase==="walk"){
      if(game.reducedMotion){walk=companion=1;phase="door";copy();}
      else auto=true;
    }else if(phase==="door"){phase="board";t=0;keys.clear();padAxis=0;copy();}
    wake();
  }
  function advance(dt){
    if(phase==="walk"){
      const digital=(keys.has("KeyW")||keys.has("ArrowUp")||keys.has("KeyD")||keys.has("ArrowRight")?1:0)-
        (keys.has("KeyS")||keys.has("ArrowDown")||keys.has("KeyA")||keys.has("ArrowLeft")?1:0);
      const amount=auto?1:(digital || padAxis);
      walk=clamp(walk+dt*amount/3.3,0,1);
      const diff=walk-companion;companion+=Math.sign(diff)*Math.min(Math.abs(diff),dt*.36);
      if(walk>=.999 && companion>=.999){phase="door";auto=false;copy();}
      const n=Math.floor(walk*14);
      if(n!==stepIndex){stepIndex=n;foot??=new Audio(steps);cue(foot,.21,n%2?.95:1.06);}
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
        help.textContent="Next stop, the starting grid.";
      }
      if(t>=2.8 && screen.dataset.shot==="ready"){
        screen.dataset.shot=bike?"pillion":"cabin";
        if(inside?.naturalWidth)inside.hidden=false;
        title.textContent=person.name;help.textContent="“"+beltLines[person.id]+"”";
        boardVoice=playCrewVoice(person,"board",game.audio.enabled,boardVoice);
      }
      const tail=clamp(Number.isFinite(boardVoice?.duration)?boardVoice.duration+.18:2.35,2.35,3.8);
      if(t>=2.8+tail*(game.reducedMotion?2.2:1)){finish();return;}
    }
  }
  function render(){
    driverPath(walk,left);passengerPath(companion,right);
    const boarding=phase==="board";
    if(boarding){
      const enterLeft=smooth(t,.72,1.67),enterRight=smooth(t,.97,2.04);
      left.x=THREE.MathUtils.lerp(endLeft.x,bike?0:-width*.36,enterLeft);
      right.x=THREE.MathUtils.lerp(endRight.x,bike?0:width*.36,enterRight);
      left.z+=enterLeft*(bike?-.19:-.09);right.z+=enterRight*(bike?.09:-.1);
      left.y=enterLeft*(bike?.56:Math.max(.09,doors.seatY-.32));
      right.y=enterRight*(bike?.62:Math.max(.09,doors.seatY-.32));
      doors?.open(smooth(t,.09,.72)*(1-smooth(t,1.88,2.49)),smooth(t,.30,.89)*(1-smooth(t,2.08,2.70)));
      if(bike && car.userData.rider)car.userData.rider.lod.visible=t>=1.60;
      if(pillion)pillion.visible=t>=1.98;
    }
    const stride=[0,1,2,1];
    const walking=phase==="walk" && (auto || keys.size || Math.abs(padAxis)>.1);
    const cell=(p,offset)=>walking?stride[(Math.floor(p*28)+offset)%4]:1;
    pose(driver,left,boarding && t>.70?3:cell(walk,0),!boarding || t<(bike?1.6:1.86));
    if(actorDriver){
      const seated=boarding?smooth(t,.72,1.67):0;
      driver.sprite.visible=false;actorDriver.root.visible=!boarding || t<(bike?1.6:1.88);
      driverPath(Math.min(1,walk+.012),tangent);driverPath(Math.max(0,walk-.012),previousPoint);tangent.sub(previousPoint);
      const yaw=Math.atan2(tangent.x,tangent.z),toDoor=Math.atan2(Math.sin(Math.PI/2-yaw),Math.cos(Math.PI/2-yaw));
      actorDriver.root.rotation.y=yaw+toDoor*(boarding?1:smooth(walk,.84,1));
      actorDriver.root.position.copy(left);actorDriver.root.position.y=-seated*(bike?.18:.58);
      actorDriver.pose(walk*3.3+t,walk*(tail+5.2),walking?1.5:0,{crouch:seated,reach:boarding?smooth(t,0,.5)*(1-smooth(t,1.4,2.1)):0});
    }
    pose(guest,right,boarding && t>.93?3:cell(companion,2),!boarding || t<(bike?1.98:2.20),!walking && !boarding);
    if(boarding){driver.shadow.visible=t<1.35;guest.shadow.visible=t<1.65;}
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
    if(!inside || inside.hidden)renderer.render(scene,camera);
  }
  function tick(now){
    frame=0;if(closed || document.hidden || game.displayLost)return;
    const dt=last?Math.min(.12,(now-last)/1000):0;last=now;
    advance(dt);if(closed)return;
    if(now-lastPaint>=1000/(game.lowPower?24:30)-1 || phase==="door"){render();lastPaint=now;}
    if(phase==="board" || (phase==="walk" && (auto || keys.size || padAxis || Math.abs(walk-companion)>.001)))frame=requestAnimationFrame(tick);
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
    if(closed)return;closed=true;cancelAnimationFrame(frame);events.abort();observer.disconnect();foot?.pause();latch?.pause();boardVoice?.pause();
    actorDriver?.dispose();doors?.dispose();game.gpuResources.remember(car);disposeVehicle(car);
    for(const m of new Set(materials))m.dispose();for(const g of new Set(geometries))g.dispose();for(const map of textures)map.dispose();
    renderer.renderLists.dispose();game.stage.append(canvas);canvas.className="game-canvas";
    renderer.toneMappingExposure=oldExposure;renderer.shadowMap.enabled=oldShadows;game.resize();
  }
  function finish(){if(!closed){close();ready();}}
  function goBack(){if(!closed){close();back();}}
  const observer=new ResizeObserver(resize);observer.observe(host);
  listen(screen.querySelector(".back"),"click",goBack);listen(screen.querySelector(".bay-skip"),"click",finish);
  listen(action,"click",interact);listen(host,"click",interact);
  listen(window,"keydown",e=>{
    if(["ArrowUp","ArrowRight","KeyD","KeyW","KeyA","KeyS","ArrowDown","ArrowLeft"].includes(e.code)){
      e.preventDefault();auto=false;keys.add(e.code);wake();
    }else if(e.code==="KeyE" || (["Enter","Space"].includes(e.code) && !e.target.closest("button"))){
      e.preventDefault();if(!e.repeat)interact();
    }
  });
  listen(window,"keyup",e=>keys.delete(e.code));listen(window,"blur",()=>{keys.clear();padAxis=0;});
  listen(document,"visibilitychange",()=>{cancelAnimationFrame(frame);frame=0;keys.clear();padAxis=0;if(!document.hidden)wake();});
  car.userData.shadowReady?.then(wake);
  resize();copy();screen.focus({preventScroll:true});wake();
  return {close,controller(pad,accept,backPressed,skip){
    if(skip){finish();return;}if(backPressed){goBack();return;}
    if(accept)interact();
    const axes=pad.axes || [],x=axes[0]||0,y=-(axes[1]||0);
    const value=pad.buttons[12]?.pressed || pad.buttons[15]?.pressed?1:pad.buttons[13]?.pressed || pad.buttons[14]?.pressed?-1:Math.abs(x)>Math.abs(y)?x:y;
    padAxis=Math.abs(value)>.22?value:0;if(padAxis){auto=false;wake();}
  },disconnect(){padAxis=0;}};
}
