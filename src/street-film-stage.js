import * as THREE from "three";
import {pairedDeparture,departureStep} from "./paired-departure.js";
import {motorcyclePerformance} from "./motorcycle-performance.js";
import {filmLight} from "./film-light.js";
import {filmPhotoTexture} from "./film-photo.js";
import {filmRenderer,releaseFilmRenderer} from "./film-surface.js";
import {getawayPerformer,mouthAt,seatAt} from "./getaway-cast.js";
import {createVehicle,loadVehicleDetail,alignVehicleToSurface,disposeVehicle,seatBikePassenger} from "./vehicle.js";
import {rigBoardingDoors} from "./boarding-doors.js";
import {loadDuet,loadStreetPerformances} from "./dance-duet.js";

import {retireDraws,sceneBuildTurns,warmDraws,warmDirectionalShadows,waitForPicture} from "./course-warmup.js";
import {prepareRoadHelmet,parkRoadHelmet,passParkedHelmet} from "./riding-helmet.js";
import {createCinematicLens} from "./cinematic-lens.js";
import {dressDeck} from "./meet-deck.js";
import {buildMarlow} from "./marlow-entrance.js";
import {panorama} from "./panorama.js";
import {conversationPerformance,finishPerformances} from "./street-performances.js";
import {filmFleet} from "./fleet.js";
import {finishSeconds,hotelCut,liftStart,streetSequence} from "./street-sequence.js";
import {vehicles} from "./data.js";
import {wetStreet} from "./wet-street.js";
import {cabinPerformance} from "./cabin-performance.js";
import {meetFloor,walkingRoute} from "./meet-path.js";
import {holdDrink} from "./drink-performance.js";
import {pubGuestMovement} from "./pub-guests.js";
import {pubPhone} from "./pub-phone.js";
import {fitWatch,pubDance,pubPerformance} from "./pub-performance.js";
import {pubWalk} from "./pub-walk.js";
import {pubWall,pubObstacles,dressPub} from "./mercer-pub.js";
import {raceSideline,pubSpectators,curbSpectators} from "./race-sideline.js";
import {victoryKiss} from "./victory-kiss.js";
import {loadPubService,pubService} from "./pub-service.js";
import {conversationCamera} from "./pub-camera.js";

export const partyPlate=new URL("./cinematic/mercer-party.webp",import.meta.url).href;
export const hotelPlate=new URL("./cinematic/marlow-hotel.webp",import.meta.url).href;
const lobbyPlate=new URL("./cinematic/marlow-lobby.webp",import.meta.url).href;
const curbPlate=new URL("./cinematic/mercer-curb.webp",import.meta.url).href;
const sidePlate=new URL("./cinematic/yard-front.webp",import.meta.url).href;
const skyPlate=new URL("./horizons/neon.webp",import.meta.url).href;
const asphalt=new URL("./architecture/asphalt.webp",import.meta.url).href;
export const filmLength={finish:finishSeconds};
const {lerp,smoothstep:smooth}=THREE.MathUtils;
const v=(x=0,y=0,z=0)=>new THREE.Vector3(x,y,z);
function stepRate(t,start,end){
  const u=THREE.MathUtils.clamp((t-start)/(end-start),0,1);
  return 6*u*(1-u)/(end-start);
}

// Metres, seconds and a common ground plane keep the close-ups continuous with the wide shots.
export async function createStreetFilm(canvas,{spec,color,person,compact=false,balanced=false,capture=false,opening=false,won=false,waitForSet,cancelled}){
  const leadRole=person?.id||"mira";
  const crew=["vega","hana","sable","noor","jules","mira"].filter(id=>id!==leadRole);
  const crowdRoles=["driver",leadRole,crew[0],"courier",crew[1],crew[2],crew[3],crew[4]];
  const heroDetail=compact?null:filmFleet(spec.asset);
  const extras=vehicles.find(item=>item.id==="street-sedan");
  const competitor=vehicles.find(item=>item.asset==="touring")??extras;
  const textures=[],actors=[],cars=[],geometries=[],materials=[];
  const scene=new THREE.Scene(),camera=new THREE.PerspectiveCamera(42,1,.06,110);
  let renderer,lens,shadowKey;
  scene.environmentIntensity=.96;
  scene.background=new THREE.Color(0x222730);
  const ownMaterial=m=>(materials.push(m),m);
  const std=(color,props={})=>ownMaterial(new THREE.MeshStandardMaterial({color,roughness:.69,...props}));
  const basic=(color,props={})=>ownMaterial(new THREE.MeshBasicMaterial({color,...props}));
  const mesh=(group,g,m,x=0,y=0,z=0)=>{
    geometries.push(g);const item=new THREE.Mesh(g,m);item.position.set(x,y,z);group.add(item);return item;
  };
  let doors,soles,water,cabin,extrasCrowd,porter,service,dead=false;
  function dispose(){
    if(dead)return;dead=true;
    const release=()=>{
      service?.dispose();porter?.dispose();extrasCrowd?.dispose();water?.dispose();cabin?.dispose();doors?.dispose();soles?.dispose();
      for(const actor of actors)actor.dispose();
      for(const car of cars)disposeVehicle(car);
      for(const item of new Set([...geometries,...materials,...textures]))item.dispose();
      lens?.dispose();shadowKey?.shadow.dispose();if(renderer)releaseFilmRenderer(renderer);
    };
    if(renderer)retireDraws(renderer,release);else release();
  }
  try{
    const hasLobby=!opening && !!person;
    const plates=[partyPlate,hasLobby?hotelPlate:null,asphalt,curbPlate,sidePlate,skyPlate,hasLobby?lobbyPlate:null,opening?pubWall:null];
    plates.push(opening?new URL("./cinematic/walnut.webp",import.meta.url).href:null,
      opening?new URL("./cinematic/oxblood-leather.webp",import.meta.url).href:null,opening || hasLobby?new URL("./cinematic/brushed-brass.webp",import.meta.url).href:null,
      hasLobby?new URL("./cinematic/marlow-pavement.webp",import.meta.url).href:null,hasLobby?new URL("./cinematic/marlow-terrazzo.webp",import.meta.url).href:null,
      opening?new URL("./cinematic/vega-garage-photo.webp",import.meta.url).href:null);
    const beforeRig=capture?null:sceneBuildTurns(()=>!!cancelled?.());
    const assets=await Promise.allSettled([...crowdRoles.map((role,i)=>getawayPerformer(role,i<2 || i===5 || !opening && i===3,beforeRig)),...plates.map(url=>url?filmPhotoTexture(url):null),
      loadVehicleDetail(spec,true),loadVehicleDetail(extras,true),filmLight("meet"),heroDetail?.load(true),Promise.allSettled([opening?loadDuet():null,loadStreetPerformances(opening),!opening && person?getawayPerformer("porter",false,beforeRig):null,opening?loadPubService().catch(()=>null):null]),opening?loadVehicleDetail(competitor,true):null]);
    const performances=assets.at(-2).value??[];
    porter=performances[2]?.value;
    for(const [i,result] of assets.entries()){
      if(result.status!=="fulfilled")continue;
      if(!result.value)continue;
      if(i<crowdRoles.length)actors.push(result.value);
      else if(i<crowdRoles.length+plates.length)textures.push(result.value);
    }
    // Compact devices can load the cast while racing. Build the hotel and
    // acquire its WebGL context while the finish photo is on screen.
    if(waitForSet)await waitForSet;
    if(cancelled?.()){dispose();return null;}
    const failed=[...assets,...performances].find(a=>a.status==="rejected");if(failed)throw failed.reason;
    // A car or course can change during a download. Allocate the GPU context
    // only for the selection that will actually reach the screen.
    renderer=filmRenderer(canvas,()=>new THREE.WebGLRenderer({canvas,antialias:true,alpha:false,preserveDrawingBuffer:capture,powerPreference:"high-performance"}));
    renderer.debug.checkShaderErrors=import.meta.env.DEV;
    renderer.outputColorSpace=THREE.SRGBColorSpace;
    renderer.toneMapping=THREE.ACESFilmicToneMapping;renderer.toneMappingExposure=1.02;
    lens=compact?null:createCinematicLens(renderer);
    const [duet,takes]=performances.map(result=>result.value);
    const converse=conversationPerformance(takes.talk);
    const danceSamples=[new Float32Array(37),new Float32Array(37)];
    scene.environment=assets.at(-4).value;
    const [partyMap,hotelMap,roadMap,curbMap,sideMap,skyMap,lobbyMap,pubMap,walnut,leather,brassMap,pavingMap,tileMap,phoneMap]=assets.slice(crowdRoles.length,crowdRoles.length+plates.length).map(result=>result.value);
    scene.add(...actors.map(a=>a.root));
    const sky=panorama(skyMap);scene.add(sky);
    geometries.push(sky.geometry);materials.push(sky.material);
    for(const map of textures)map.colorSpace=THREE.SRGBColorSpace;
    const party=new THREE.Group(),hotel=new THREE.Group();scene.add(party,hotel);
    if(opening){
      dressPub(party,pubMap,{walnut,leather,brassMap,mesh,std,basic,textures,geometries});
      const template=performances[3]?.value;
      if(template)service=pubService(party,template,{mesh,std,geometries});
    }
    const spectators=curbSpectators();if(opening)spectators.push(...pubSpectators());
    extrasCrowd=raceSideline(scene,spectators,renderer);
    if(beforeRig && !await beforeRig()){dispose();return null;}
    const entrance=hasLobby?buildMarlow(hotel,hotelMap,lobbyMap,{brassMap,pavingMap,tileMap,mesh,std,basic,geometries},porter):null;
    const skyFill=new THREE.HemisphereLight(0xe7dcde,0x443940,.88),rigLights=[];
    scene.add(skyFill);
    for(const [c,k,x,y,z] of [[0xffcc98,1.76,-5,7,4],[0x92bcff,1.35,5,5,-5],[0xf3a36d,.75,-7,3,-7]]){
      const light=new THREE.DirectionalLight(c,k);light.position.set(x,y,z);scene.add(light);rigLights.push(light);
      if(!compact && !shadowKey){
        shadowKey=light;light.castShadow=true;light.shadow.mapSize.setScalar(balanced?512:1024);
        Object.assign(light.shadow.camera,{left:-8,right:8,top:8,bottom:-8,near:.1,far:30});
        light.shadow.bias=-.0005;light.shadow.normalBias=.019;
        renderer.shadowMap.enabled=true;renderer.shadowMap.type=THREE.PCFSoftShadowMap;
      }
    }
    const streetKey=new THREE.Color(0xffcfaa),insideKey=new THREE.Color(0xffd7a0);
    const streetRim=new THREE.Color(0xa0c5ff),insideRim=new THREE.Color(0xf3c597);
    const nearSign=new THREE.Color(0xe58b78),streetBounce=new THREE.Color(0xeca183);
    roadMap.wrapS=roadMap.wrapT=THREE.RepeatWrapping;roadMap.repeat.set(9,9);
    mesh(scene,new THREE.PlaneGeometry(90,75),basic(0x6e6361,{map:roadMap}),0,-.016,0).rotation.x=-Math.PI/2;
    function locationPanel(w,h,bottom,top){
      const geometry=new THREE.PlaneGeometry(w,h),uv=geometry.attributes.uv;
      for(let i=0;i<uv.count;i++)uv.setY(i,lerp(bottom,top,uv.getY(i)));
      return geometry;
    }
    function setWall(group,map,width,cut,depth){
      const height=width*941/1672;
      mesh(group,locationPanel(width,height*cut,1-cut,1),basic(0xffffff,{map,toneMapped:false}),0,height*cut/2,-8.5);
      // Keep the broad coloured reflections from the location plate, but
      // give the pavement world-scale aggregate under shoes and tyres.
      const pavement=ownMaterial(new THREE.ShaderMaterial({transparent:true,depthWrite:false,uniforms:{
        location:{value:map},aggregate:{value:roadMap},
      },vertexShader:`varying vec2 plateUV;varying vec3 ground;
        void main(){plateUV=uv;ground=(modelMatrix*vec4(position,1.)).xyz;
          gl_Position=projectionMatrix*viewMatrix*vec4(ground,1.);}`,
        fragmentShader:`uniform sampler2D location,aggregate;varying vec2 plateUV;varying vec3 ground;
        void main(){
          vec3 photo=texture2D(location,plateUV).rgb;
          float grain=dot(texture2D(aggregate,ground.xz*.51).rgb,vec3(.2126,.7152,.0722));
          float fine=clamp((grain-.035)*4.,-.12,.47);
          vec3 eye=normalize(cameraPosition-ground);
          float grazing=1.-min(1.,abs(eye.y));
          float gloss=.54+.37*grazing*grazing;
          vec3 base=vec3(.029,.029,.034)*(.65+3.*grain);
          gl_FragColor=vec4(base+photo*(gloss+fine),.94);
          #include <colorspace_fragment>
        }`}));
      const reflection=mesh(group,locationPanel(width,depth,0,1-cut),pavement,0,-.012,-8.5+depth/2);
      reflection.rotation.x=-Math.PI/2;
    }
    setWall(party,partyMap,31,.635,21);
    if(shadowKey){
      const receiver=mesh(scene,new THREE.PlaneGeometry(37,49),ownMaterial(new THREE.ShadowMaterial({opacity:.36,depthWrite:false})),0,.008,-1);
      receiver.rotation.x=-Math.PI/2;receiver.receiveShadow=true;
    }
    function shopfront(map,width,cut,x,z,yaw){
      const h=width*.5625*cut;
      mesh(scene,locationPanel(width,h,1-cut,1),basic(0xccc7ce,{map,toneMapped:false}),x,h*.5,z).rotation.y=yaw;
    }
    shopfront(curbMap,35,.65,0,13.5,Math.PI);
    for(const sign of [-1,1]){
      shopfront(sideMap,28,.73,sign*15.55,1.8,-sign*Math.PI/2);
      shopfront(curbMap,24,.65,sign*19.8,-9.05,0);
    }
    const shadowCanvas=document.createElement("canvas");shadowCanvas.width=shadowCanvas.height=96;
    const ctx=shadowCanvas.getContext("2d"),gradient=ctx.createRadialGradient(48,48,1,48,48,47);
    gradient.addColorStop(0,"rgba(12,10,16,.90)");gradient.addColorStop(.46,"rgba(12,10,16,.50)");gradient.addColorStop(1,"rgba(12,10,16,0)");
    ctx.fillStyle=gradient;ctx.fillRect(0,0,96,96);
    const shadowMap=new THREE.CanvasTexture(shadowCanvas);textures.push(shadowMap);
    const shade=basic(0x17111d,{map:shadowMap,depthWrite:false,transparent:true});
    function shadow(width,depth){
      const s=mesh(scene,new THREE.PlaneGeometry(width,depth),shade);s.rotation.x=-Math.PI/2;s.renderOrder=1;return s;
    }
    const porterShadow=porter?shadow(.95,.63):null;
    if(porterShadow)hotel.add(porterShadow);
    const steel=std(0x2b3035,{metalness:.45}), cone=std(0x14191c),gold=std(0xc88b53,{metalness:.72,roughness:.38});
    for(const x of [-6.7,6.65]){
      mesh(party,new THREE.CylinderGeometry(.27,.37,.09,16),steel,x,.045,-5.4);
      mesh(party,new THREE.CylinderGeometry(.032,.034,1.16,8),steel,x,.63,-5.4);
      mesh(party,new THREE.BoxGeometry(.64,.98,.50),steel,x,1.6,-5.4);
      for(const [dy,r] of [[-.13,.21],[.24,.097]]){
        const speaker=mesh(party,new THREE.CylinderGeometry(r,r,.035,24),cone,x,1.6+dy,-5.13);speaker.rotation.x=Math.PI/2;
      }
    }
    // A light on the speaker stand follows the dancers in a slow four-bar sweep.
    const barrel=new THREE.Group();barrel.position.set(-6.7,2.22,-5.36);party.add(barrel);
    mesh(party,new THREE.CylinderGeometry(.065,.085,.18,12),steel,-6.7,2.11,-5.36);
    const lamp=mesh(barrel,new THREE.CylinderGeometry(.122,.151,.23,16),steel);lamp.rotation.x=Math.PI/2;
    mesh(barrel,new THREE.CircleGeometry(.104,20),basic(0xf6cd9e),0,0,.121);
    const wash=new THREE.SpotLight(0xffc292,44,15,.52,.82,2);
    wash.position.copy(barrel.position);party.add(wash,wash.target);
    const boothX=-.23,boothZ=-5.64;
    mesh(party,new THREE.BoxGeometry(1.78,.10,.72),steel,boothX,1.03,boothZ);
    const discs=[];
    for(const direction of [-1,1]){
      const x=boothX+direction*.49;
      mesh(party,new THREE.BoxGeometry(.49,.058,.51),steel,x,1.11,boothZ);
      const disc=mesh(party,new THREE.CylinderGeometry(.19,.19,.016,32),cone,x,1.15,boothZ);
      mesh(disc,new THREE.BoxGeometry(.055,.006,.019),gold,.067,.012,0);discs.push(disc);
    }
    dressDeck(party,discs,boothX,boothZ,{mesh,std,basic,textures,geometries});
    const meters=[],knobs=[],led=basic(0xe2a68a,{toneMapped:false});
    for(const s of [-1,1]){
      const slider=mesh(party,new THREE.BoxGeometry(.050,.025,.043),gold,boothX+.17*s,1.15,boothZ+.04);knobs.push(slider);
      for(let j=0;j<6;j++)meters.push(mesh(party,new THREE.PlaneGeometry(.019,.026),basic(j>3?0xed9855:0x68c5ae,{toneMapped:false}),boothX+.08*s,1.148,boothZ-.12+.032*j));
    }
    for(const m of meters)m.rotation.x=-Math.PI/2;
    for(let k=0;k<5;k++)mesh(party,new THREE.BoxGeometry(.022,.016,.08),led,boothX-.078+k*.04,1.14,boothZ+.08);
    const headphones=new THREE.Group();scene.add(headphones);
    const band=mesh(headphones,new THREE.TorusGeometry(.103,.016,6,18,Math.PI),cone);band.scale.y=1.17;
    for(const direction of [-1,1])mesh(headphones,new THREE.SphereGeometry(.045,10,8),steel,direction*.098,-.023,0).scale.set(.49,1,.84);
    const phone=new THREE.Group();scene.add(phone);
    mesh(phone,new THREE.BoxGeometry(.075,.15,.014),steel);
    mesh(phone,new THREE.PlaneGeometry(.065,.135),basic(0x889caf),0,0,.008);

    if(beforeRig && !await beforeRig()){dispose();return null;}
    const car=createVehicle(spec,color,false,!!heroDetail),parked=createVehicle(extras,opening?"#376d51":"#713c52");
    cars.push(car,parked);scene.add(car);party.add(parked);
    car.rotation.y=Math.PI/2;parked.rotation.y=.73;parked.position.set(-7.55,0,-5.48);
    alignVehicleToSurface(car);alignVehicleToSurface(parked);
    let rival=null,rivalRest=0,rivalShadow=null;
    if(opening){
      rival=createVehicle(competitor,"#cb7e3c");alignVehicleToSurface(rival);
      rivalRest=rival.position.y;rival.position.set(10.9,rivalRest,4.77);
      cars.push(rival);party.add(rival);
      rivalShadow=shadow(3.4,5.7);rival.rotation.y=Math.PI/2;rivalShadow.rotation.z=rival.rotation.y;
      rivalShadow.position.set(rival.position.x,.009,rival.position.z);
    }
    water=wetStreet(party,car,rival,!compact && !balanced && !!lens,opening?partyMap:null);
    const carRest=car.position.y;doors=spec.kind==="bike"?null:rigBoardingDoors(car);
    const motorcycle=car.userData.rider?motorcyclePerformance(car):null;
    if(motorcycle)for(const actor of actors)prepareRoadHelmet(actor);
    const biker=car.userData.rider?.lod;let pillion=biker && person?seatBikePassenger(car,person):null;
    const carShadow=shadow(3.65,6.1);carShadow.rotation.z=car.rotation.y;
    const extraShadow=shadow(3.4,5.5);extraShadow.position.set(-7.55,.006,-5.48);extraShadow.rotation.z=parked.rotation.y;
    const places=[[-4.25,-1.55,.90,"dance"],[-2.87,-1.42,-.98,"dance"],[3.7,-1.84,-.92,"drink"],[4.65,-2.35,-.65,"dance"],
      [-.81,-4.55,.48,"dance"],[.45,-4.08,-.96,"drink"],[2.06,-3.30,-.52,"dance"],[-5.08,-2.78,.93,"drink"]];
    const feet=actors.map(()=>shadow(1.14,.76));
    const soleGeometry=new THREE.PlaneGeometry(1,1);geometries.push(soleGeometry);
    soles=new THREE.InstancedMesh(soleGeometry,shade,actors.length*2);scene.add(soles);
    soles.instanceMatrix.setUsage(THREE.DynamicDrawUsage);soles.frustumCulled=false;soles.renderOrder=2;
    const footprint=new THREE.Object3D(),heel=v(),toe=v();
    const cupMaterial=std(0xddc5a7,{transparent:true,opacity:.31,depthWrite:false,roughness:.13,metalness:.18});
    const rim=std(0xe1d9bd,{metalness:.56}),drink=std(0xad672b,{roughness:.23}),ice=std(0xdadfce,{roughness:.18,transparent:true,opacity:.75});
    function makeCup(){
      const cup=new THREE.Group();scene.add(cup);
      mesh(cup,new THREE.CylinderGeometry(.040,.031,.107,20,1,true),cupMaterial,0,.012,0).renderOrder=3;
      mesh(cup,new THREE.TorusGeometry(.039,.003,6,14),rim,0,.066,0).rotation.x=Math.PI/2;
      cup.userData.liquid=mesh(cup,new THREE.CylinderGeometry(.034,.029,.074,20),drink,0,.004,0);
      const cube=mesh(cup.userData.liquid,new THREE.BoxGeometry(.025,.024,.022),ice,.008,.036,0);cube.rotation.set(.25,.40,.36);
      return cup;
    }
    if(opening){
      places[3]=[2.12,-4.70,1.08,"drink"];
      places[2]=[3.68,-2.10,1.98,"drink"];places[4]=[4.57,-2.52,-1.10,"drink"];
    }
    const cups=places.slice(0,actors.length-3).map(loc=>loc[3]==="drink"?makeCup():null);
    const local=v(),look=v(),joined=v(),driver=actors[0];let guest=actors[1];
    cabin=doors?cabinPerformance(car,doors):null;
    if(beforeRig && !await beforeRig()){dispose();return null;}
    const ending=opening?null:finishPerformances(takes,driver,actors[3],guest);
    const kissPerformance=!opening && person?victoryKiss(driver,guest,samplePerson):null;
    let kiss=won?kissPerformance:null;
    const front=spec.kind==="bike"?.57:doors.halfWidth+.43;
    const partyCarZ=(opening || motorcycle) ? .94 : Math.min(.94,2.37-front-.08);
    const nose=Math.min(...car.userData.footprint.points.map(p=>p.z));
    const walkAround=Math.min(-2.75,.15+nose-.49),doorX=doors?.doorZ??0;
    const grip=v();
    const greeting={x:-1.90,z:.38},coDriverMark={x:-.95,z:-.68};
    const bounds=car.userData.footprint.points.map(p=>p.z),boundsMin=Math.min(...bounds),boundsMax=Math.max(...bounds);
    const carBlock=[1.05+Math.min(...bounds)-.18,1.05+Math.max(...bounds)+.18,partyCarZ-front+.20,partyCarZ+front-.20];
    const cameraHull=new THREE.Box3(v(carBlock[0],0,carBlock[2]),v(carBlock[1],spec.kind==="bike"?1.24:1.61,carBlock[3]));
    const sight=new THREE.Ray(),intercept=v();
    const pubCameraBlocks=[cameraHull,
      new THREE.Box3(v(-8.30,0,-6.90),v(-5.12,1.53,-4.58)),
      new THREE.Box3(v(.21,0,-3.42),v(.51,3.36,-3.09)),
      new THREE.Box3(v(7.57,0,-3.42),v(7.87,3.36,-3.09)),
      new THREE.Box3(v(-16,0,-8.75),v(16,6,-7.91))];
    const floor=meetFloor([carBlock,[-8.2,-5.14,-6.82,-4.64],...pubObstacles]);
    const people=new Map(crowdRoles.flatMap((role,i)=>role!=="driver" && role!=="courier"?[[role,actors[i]]]:[]));
    const pub=pubWalk(floor,driver,people,camera);
    const frameConversation=conversationCamera(people,pubCameraBlocks);
    const pubGuests=new Map([...people.keys()].map(role=>[role,pubGuestMovement(role,floor)]));
    if(people.has("sable"))fitWatch(people.get("sable"),{mesh,std});
    const dancers=opening?pubDance(duet,pubGuests):null;
    const handset=opening?pubPhone(scene,phoneMap,{mesh,std,basic}):null;
    const tableGlass=opening?makeCup():null;
    const pubActing=opening?pubPerformance(driver,pubGuests,tableGlass):null;
    pubActing?.parkGlass();
    const entryWalk={x:-2.93,z:2.84,eyeX:-2.93,eyeZ:2.84,yaw:2.80,distance:0,pace:0,vx:0,vz:0,age:0,partner:null};
    const pubCamera={role:null,side:1,since:0,exit:-Infinity,lastLine:null,from:v(),target:v()};
    let lastPubAge=-Infinity,lastPubAspect=0;
    let doorPaths=null,doorPlan=null,walkCameraSide=-1,leftPub=false;
    const doorStarts=[null,null];
    const exitPaths=[],exitFoot=v(),aheadFoot=v(),behindFoot=v();
    const faceGuest=Math.atan2(-1.14,-.18);
    const turnToward=(a,b,w)=>a+Math.atan2(Math.sin(b-a),Math.cos(b-a))*w;
    function finishWalk(t,i,off,end){
      const actor=i?guest:driver;
      let path=exitPaths[i];
      if(!path){
        const a=motorcycle?motorcycle.stand(!!i,-1,v()):v(.15+doorX,0,partyCarZ+(i?-front:front));
        a.y=0;
        const b=i?v(-2.17,0,2.37):v(-1.03,0,2.55);
        const points=i && !motorcycle?[a,v(walkAround,0,partyCarZ-front-.10),v(walkAround,0,2.13),b]:[a,b];
        const clear=(p,q)=>{
          for(let j=0;j<=4;j++){
            const x=lerp(p.x,q.x,j/4),z=lerp(p.z,q.z,j/4);
            if(x>.15+boundsMin-.16 && x<.15+boundsMax+.16 && Math.abs(z-partyCarZ)<front-.23)return false;
          }
          return true;
        };
        path=exitPaths[i]=walkingRoute(points,clear,.78);
      }
      const startYaw=motorcycle?Math.PI*1.5-.36:i?Math.PI:0;
      const destinationYaw=i?faceGuest+Math.PI:-2.53;
      const length=path.getLength(),duration=end-off,u=THREE.MathUtils.clamp((t-off)/duration,0,1);
      const ramp=.19,area=1-ramp;
      const unit=u<ramp?u*u/(2*ramp*area):u>1-ramp?1-(1-u)**2/(2*ramp*area):(u-ramp*.5)/area;
      const pace=length/duration*Math.min(1,u/ramp,(1-u)/ramp)/area;
      path.getPoint(unit,exitFoot);
      path.getPoint(Math.max(0,unit-.10/Math.max(length,.1)),behindFoot);
      path.getPoint(Math.min(1,unit+.25/Math.max(length,.1)),aheadFoot);
      const heading=Math.atan2(aheadFoot.x-behindFoot.x,aheadFoot.z-behindFoot.z);
      const leave=turnToward(startYaw,heading,smooth(t,off,off+Math.min(.65,duration*.49)));
      const yaw=turnToward(leave,destinationYaw,smooth(t,end-Math.min(.79,duration*.5),end));
      samplePerson(actor,t,exitFoot.x,0,exitFoot.z,yaw,length*unit,pace);
    }
    function boardingPaths(){
      if(doorPaths)return doorPaths;
      const destinations=[0,1].map(i=>motorcycle?motorcycle.stand(i,-1,v()):v(1.05+doorX,0,partyCarZ+(i?-front:front)));
      doorPaths=[greeting,coDriverMark].map((p,i)=>{
        const door=destinations[i];
        const bystanders=[...people.values()].filter(a=>a!==guest && a.root.visible).map(a=>a.root.position.clone())
          .filter(mark=>Math.hypot(mark.x-p.x,mark.z-p.z)>.54 && Math.hypot(mark.x-door.x,mark.z-door.z)>.54);
        const clearAisle=(x,z)=>bystanders.every(mark=>Math.hypot(x-mark.x,z-mark.z)>.49);
        if(person){
          const other=1-i,marks=[i?greeting:coDriverMark,destinations[other]];
          const clearMark=(x,z,mark)=>Math.hypot(x-mark.x,z-mark.z)>.57;
          const separate=floor.route(p,door,(x,z)=>clearAisle(x,z) && marks.every(mark=>clearMark(x,z,mark)));
          if(separate)return separate;
          // In a narrow booth one partner may have to leave first. Keep at
          // least one end of the other walk clear so they can pass in order.
          for(const corner of i?[marks[1],marks[0]]:marks){
            const beside=floor.route(p,door,(x,z)=>clearAisle(x,z) && clearMark(x,z,corner));
            if(beside)return beside;
          }
        }
        return floor.route(p,door,clearAisle)??floor.route(p,door);
      });
      return doorPaths;
    }
    function selectPartner(chosen){
      const state=pub.state;
      if(state){greeting.x=state.x;greeting.z=state.z;leftPub=true;}
      if(chosen){
        const other=people.get(chosen.id),i=actors.indexOf(other);
        if(motorcycle)passParkedHelmet(guest,other,car);
        coDriverMark.x=other.root.position.x;coDriverMark.z=other.root.position.z;
        [actors[1],actors[i]]=[other,guest];guest=other;
        if(biker && chosen.id!==person?.id){if(pillion)pillion.visible=false;pillion=seatBikePassenger(car,chosen);}
      }
      person=chosen;doorPaths=doorPlan=null;doorStarts.fill(null);pub.end();
      walkCameraSide=greeting.z<partyCarZ-.72?1:-1;
      doorPlan=pairedDeparture(boardingPaths(),!!chosen);
      return doorPlan.seconds;
    }
    function walkTogether(t,depart){
      const clock=t-depart;
      const distance=driver.root.position.distanceTo(guest.root.position);
      const nearby=1-smooth(distance,1.9,3.0);
      for(let i=0;i<2;i++){
        const actor=i?guest:driver,other=i?driver:guest,wait=doorPlan.parts[i].wait;
        const glance=smooth(clock,.03+i*.20,.42+i*.20)*(1-smooth(clock,Math.max(.63,wait)+i*.34,Math.max(1.34,wait+.45)+i*.34))*nearby;
        if(glance>.01){
          other.bones.Bip01LEye.getWorldPosition(look);actor.attend(look,glance*(i?.78:.62));
          actor.speak(null,0,.22*glance);
        }
        if(wait<.63)continue;
        const yieldHand=smooth(clock,.04,.33)*(1-smooth(clock,wait-.17,wait+.16));
        if(yieldHand<.01)continue;
        actor.bones.Bip01LHand.getWorldPosition(joined);
        actor.root.localToWorld(look.set(.28,1.00,.26));joined.lerp(look,.66*yieldHand);
        actor.reachFor("L",joined);actor.grasp("L",.19*yieldHand);
      }
    }
    function doorWalk(actor,side,t,depart,board){
      if(!doorPlan || Math.abs(doorPlan.seconds-(board-depart))>.001)doorPlan=pairedDeparture(boardingPaths(),!!person,board-depart);
      const part=doorPlan.parts[side],{path,length:distance,duration}=part;if(!path)return;
      const {age,elapsed,q,fraction,pace}=departureStep(part,t-depart);
      if(!doorStarts[side]){
        doorStarts[side]={yaw:actor.root.rotation.y,left:actor.bones.Bip01LFoot.getWorldPosition(v()),right:actor.bones.Bip01RFoot.getWorldPosition(v())};
      }
      const pos=path.getPointAt(fraction,local),direction=path.getTangentAt(Math.min(.9999,fraction),look);
      const yaw=Math.atan2(direction.x,direction.z),endYaw=motorcycle?car.rotation.y+Math.PI-.36:side?Math.PI:0;
      const turn=smooth(elapsed,duration-.17,duration+.34);
      const start=doorStarts[side],delta=Math.atan2(Math.sin(yaw-start.yaw),Math.cos(yaw-start.yaw));
      const face=start.yaw+delta*smooth(age,-.03,.53)+Math.atan2(Math.sin(endYaw-yaw),Math.cos(endYaw-yaw))*turn;
      samplePerson(actor,t,pos.x,0,pos.z,face,distance*fraction,pace);
      if(age<.52 && Math.abs(delta)>.30){
        const lift=smooth(age,.10,.47),plant=1-smooth(age,.31,.52),foot=delta>0?"R":"L";
        actor.stepFoot(foot,delta>0?start.right:start.left,.06*Math.sin(lift*Math.PI),plant);
        actor.bones["Bip01"+(delta>0?"L":"R")+"Foot"].getWorldPosition(joined);joined.y+=.07*Math.sin(lift*Math.PI);
        actor.stepFoot(delta>0?"L":"R",joined,.11*Math.sin(lift*Math.PI),plant);
      }
      if(motorcycle && q>.70){
        if(side)driver.bones.Bip01Spine2.getWorldPosition(look);
        else car.userData.rider.arms[0].glove.getWorldPosition(look);
        actor.attend(look,smooth(q,.70,.97)*(side?.61:.72));
      }
      if(doors && q>.76){
        const hand=side?"R":"L",amount=smooth(t,board-.98,board-.12);
        doors.handle(side?1:-1,look);actor.attend(look,.78*turn);
        actor.bones["Bip01"+hand+"Hand"].getWorldPosition(joined).lerp(look,amount);
        actor.reachFor(hand,joined);actor.grasp(hand,amount*.72);
      }
    }
    function samplePerson(actor,t,x,y,z,yaw,dist,pace,gesture={}){
      actor.root.visible=true;actor.root.position.set(x,y,z);actor.root.rotation.set(0,yaw,0);actor.pose(t,dist,pace,gesture);
    }
    function walk(actor,t,from,to,u,duration,yaw,gesture={}){
      const q=THREE.MathUtils.clamp(u,0,1),d=Math.hypot(to[0]-from[0],to[1]-from[1]);
      const ramp=.13,den=1-ramp;
      const fraction=q<ramp?q*q/(2*ramp*den):q>1-ramp?1-(1-q)**2/(2*ramp*den):(q-ramp/2)/den;
      const pace=d/duration*Math.min(1,q/ramp,(1-q)/ramp)/den;
      samplePerson(actor,t,lerp(from[0],to[0],fraction),0,lerp(from[1],to[1],fraction),yaw,d*fraction,pace,gesture);
    }
    function crowd(t,finish,grid,roaming=false){
      const dj=roaming?actors[3]:actors.at(-1),bpm=t*Math.PI*116/60;
      samplePerson(dj,t,boothX+.056*Math.sin(bpm),0,boothZ-.40,.04,0,0,{dance:.40,beat:bpm,look:.24*Math.sin(t*1.87)});
      const scratch=.52+.40*Math.sin(bpm*1.5),cue=smooth(t,1.06,1.36)*(1-smooth(t,1.83,2.22));
      look.set(boothX-.47+.13*Math.sin(scratch*3.3),1.18,boothZ-.11*Math.cos(scratch*3.3));
      dj.reachFor("R",look);dj.grasp("R",.24);
      for(const [i,knob] of knobs.entries())knob.position.z=boothZ-.025+.074*Math.sin(bpm*.14+i)-.08*cue;
      look.copy(knobs[1].position);look.y+=.035;dj.reachFor("L",look);
      for(const [i,m] of meters.entries())m.visible=i%6 < 3.8+1.8*Math.sin(bpm*2+(i<6?0:.72));
      dj.bones.Bip01Head.getWorldPosition(headphones.position);headphones.position.y+=.085;headphones.rotation.y=dj.root.rotation.y;
      discs.forEach((d,i)=>d.rotation.y=t*3.49+(i?0:.90*Math.sin(bpm*1.5)*cue));
      if(roaming)return;
      for(let i=2;i<actors.length-1;i++){
        const [x,z,facing,action]=places[i-2],actor=actors[i],phase=t+(i*1.831);
        const beat=t*(116/60)*Math.PI+(i%3)*.32;
        const excitement=finish?(won?1:.52)*smooth(t,3+i*.15,5+i*.15)*(1-smooth(t,8.55+i*.15,10.0+i*.12)):0;
        const sipping=action==="drink"?(i===4 && !finish?smooth(t,4.9,5.96)*(1-smooth(t,6.5,7.35)):.5-.5*Math.cos(phase*.95)):0;
        const groove=(action==="dance"?.86:.23)*(1-excitement);
        const approachStart=3.13+i*.29,approachEnd=6.60+i*.15;
        const gather=finish && i<5,approach=gather?smooth(t,approachStart,approachEnd):0;
        const towardX=(.1-x)*.20,towardZ=(partyCarZ+.48-z)*.35,travel=Math.hypot(towardX,towardZ);
        const cheers=!finish && (i===4 || i===6),sign=i===4?1:-1,delay=i===4?0:.24;
        const reachIn=cheers?smooth(t,3.63+delay,4.83+delay):0,relax=cheers?smooth(t,6.90+delay,8.02+delay):0;
        const gatherStep=gather?smooth(t,approachStart-.59,approachStart)*(1-smooth(t,approachEnd,approachEnd+.52)):0;
        const cheersStep=cheers?smooth(t,3.18+delay,3.61+delay)*(1-smooth(t,8.10+delay,8.60+delay)):0;
        const dancing=groove*(1-Math.max(gatherStep,cheersStep)),shuffle=dancing*.15*Math.sin(beat*.5+i);
        const step=(reachIn-relax)*.155,metres=travel*approach+(reachIn+relax)*.155;
        const pace=(gather?travel*stepRate(t,approachStart,approachEnd):0)+
          (cheers?.155*(stepRate(t,3.63+delay,4.83+delay)+stepRate(t,6.90+delay,8.02+delay)):0);
        const cheer=excitement*(.50+.48*(.5+.5*Math.sin(phase*2.1)));
        const restingYaw=turnToward(facing,Math.atan2(-x,partyCarZ-z),excitement)+dancing*.14*Math.sin(beat*.5+i);
        const heading=turnToward(restingYaw,Math.atan2(towardX,towardZ),gatherStep);
        samplePerson(actor,phase,x+shuffle+towardX*approach+sign*step*.906,0,z+.05*dancing*Math.sin(beat+i)+towardZ*approach-sign*step*.423,
          heading,metres,pace,{dance:dancing>.018?dancing:0,drink:sipping*(1-excitement),cheer,look:.18*Math.sin(phase*.63),beat:beat+i*.18});
        const ready=finish?0:smooth(t,grid-1.60+i*.055,grid+.73+i*.055);
        if(duet && !finish && (i===2 || i===3)){
          const role=i-2,sample=danceSamples[role];duet(role,t,sample);
          actor.root.position.set(lerp(-3.56+sample[0],x+.14*ready,ready),0,lerp(-1.92+sample[1],z-.30*ready,ready));
          const startYaw=Math.atan2(-3.65-actor.root.position.x,2.48-actor.root.position.z);
          actor.root.rotation.y=sample[2]+Math.atan2(Math.sin(startYaw-sample[2]),Math.cos(startYaw-sample[2]))*ready;
          actor.pose(t,.45*ready,Math.sin(ready*Math.PI)*.69);
          if(ready<1)actor.bodyTake(sample,1-ready);
        }
        if(excitement>.15 && i%3===0){
          const gap=.055+.23*(.5+.5*Math.sin(phase*8.3));
          for(const [side,sign] of [["L",1],["R",-1]]){
            look.set(sign*gap,1.26+.07*Math.cos(phase*2.3),.37);
            actor.reachFor(side,actor.root.localToWorld(look));
          }
        }
        if(i===5 && finish && t>=5.2){
          const lift=smooth(t,5.2,6.35);
          look.set(-.235,1.14+.32*lift,.28+.09*lift);
          actor.reachFor("R",actor.root.localToWorld(look));
          actor.bones.Bip01RHand.getWorldPosition(phone.position);
          phone.position.y+=.056;phone.rotation.y=actor.root.rotation.y;phone.visible=true;
        }
        const cup=cups[i-2];if(cup){
          const toast=!finish && (i===4 || i===6)?smooth(t,3.84,4.65)*(1-smooth(t,5.96,6.95)):0;
          let tilt=-.07-sipping*.46;
          if(toast){
            const sign=i===4?-1:1,meet=smooth(t,4.73,5.34)*(1-smooth(t,5.39,5.90));
            look.set(4.125+sign*(.025+.18*(1-meet)),1.32+.079*meet,-2.30-sign*.018);
            actor.bones.Bip01RHand.getWorldPosition(joined).lerp(look,toast);actor.reachFor("R",joined);
            actor.grasp("R",.78*toast);
            look.set(i===4?4.57:3.68,1.54,i===4?-2.52:-2.10);actor.attend(look,.86*toast);
            actor.speak(null,0,.74*toast);tilt=lerp(tilt,sign*(.11+.06*meet),toast);
            const offhand=smooth(t,4.24,4.87)*(1-smooth(t,5.57,6.2));
            actor.root.localToWorld(look.set(.20,1.08+.11*offhand,.18+.07*offhand));
            actor.bones.Bip01LHand.getWorldPosition(joined).lerp(look,toast*.83);
            actor.reachFor("L",joined);actor.grasp("L",toast*.26);
          }
          actor.bones.Bip01RHand.getWorldPosition(look);
          actor.bones.Bip01RFinger21.getWorldPosition(joined);
          look.lerp(joined,.57);look.y+=.021;
          const sip=sipping*(1-excitement)*(1-toast);
          holdDrink(actor,cup,look,sip,.039,.066,tilt*(1-sip));
          const ripple=toast?Math.sin((t-5.34)*31)*Math.exp(-Math.max(0,t-5.34)*7.0)*smooth(t,5.33,5.37):0;
          cup.userData.liquid.rotation.set(.36*sip,0,-tilt*.54+.083*ripple);
        }
      }
    }
    function atCar(t,which,out,open,cabinClock=0,launch=0,arrival=false){
      const actor=which?guest:driver,side=which?1:-1;
      if(motorcycle){motorcycle.perform(actor,!!which,1-out,t);return;}
      const seat=doors?doors.halfWidth*.32:0,doorZ=doors?.doorZ??(which?.50:-.05);
      local.set(side*lerp(seat,front,out),0,doorZ-.09*Math.sin(out*Math.PI));car.localToWorld(local);
      samplePerson(actor,t,local.x,-(doors?.63:.28)*(1-out),local.z,car.rotation.y+side*lerp(Math.PI,.5*Math.PI,out),0,0,
        {crouch:doors?(1-out)*(.12+.75*Math.sin(out*Math.PI)):1-out,climb:doors?Math.sin(out*Math.PI)*.26:Math.sin(out*Math.PI)*.87,reach:Math.sin(out*Math.PI)*.68});
      if(out>.36 && out<.94 && doors){
        look.set(side*(doors.halfWidth+.48*open),.80,doors.doorZ+.25);car.localToWorld(look);actor.reachFor(which?"R":"L",look);
      }
      if(doors){
        const seated=1-out,sideSign=which?1:-1;
        actor.enterSeat(seated,sideSign);
        const threshold=front,inside=seat;
        const strength=Math.sin(seated*Math.PI);
        for(const [index,foot] of (which?["L","R"]:["R","L"]).entries()){
          const across=smooth(seated,.08+index*.21,.69+index*.19);
          look.set(sideSign*lerp(threshold+(index?.08:-.04),inside+(index?.10:-.08),across),
            .075+.19*Math.sin(across*Math.PI)+across*.10,doorZ+.12*index-.27*across);
          actor.stepFoot(foot,car.localToWorld(look),.14*Math.sin(across*Math.PI),strength);
        }
        const hand=which?"R":"L",grip=smooth(out,.48,.70)*(arrival?1-smooth(out,.92,1):1);
        if(grip){
          doors.handle(sideSign,look);
          actor.bones["Bip01"+hand+"Hand"].getWorldPosition(joined).lerp(look,grip);
          actor.reachFor(hand,joined);actor.grasp(hand,grip*.78);
        }
      }
      if(cabin)cabin.sit(actor,which,1-smooth(out,.04,.64),cabinClock,launch,arrival,!!person);
      actor.root.visible=!!doors || out>.07;
    }
    function positionCar(x,z,heading=Math.PI/2){
      car.position.set(x,carRest,z);
      // Reset all three axes before adding this frame's suspension travel.
      car.rotation.set(0,heading,0,"YXZ");car.updateWorldMatrix(true,false);
      carShadow.position.set(x,.009,z);carShadow.rotation.z=heading;
    }

    const noGeometry=new THREE.Group();
    const shotFrustum=new THREE.Frustum(),shotMatrix=new THREE.Matrix4(),castBounds=new THREE.Sphere();
    let focusDistance=4,lastShadowSet=null,openingInsert=false;
    function cameraAt(x,y,z,tx,ty,tz,fov){
      focusDistance=Math.hypot(tx-x,ty-y,tz-z);
      camera.position.set(x,y,z);camera.lookAt(tx,ty,tz);camera.fov=fov;camera.updateProjectionMatrix();
    }
    function draw(kind,t,sequence=streetSequence(person),cue=null,reduced=false,liveLine=null,poseOnly=false){
      cabin?.reset();
      const finish=kind==="finish",carrying=finish && !!kiss && t>=liftStart,inHotel=carrying && t>=hotelCut;
      const entry=opening && !finish && !leftPub && !person && !pub.state && t<=2.16;
      entryWalk.age=t;
      const walking=pub.state || (entry?entryWalk:null);
      if(motorcycle){
        if(!finish && (walking || t<sequence.board) || finish && t>=6.05)parkRoadHelmet(driver,car,false);
        if(!finish && (walking || t<sequence.board) || finish && (!person || t>=4.89))parkRoadHelmet(guest,car,true);
      }
      party.visible=!inHotel;hotel.visible=inHotel;extraShadow.visible=!inHotel;
      car.visible=!inHotel;for(const c of cups)if(c)c.visible=!inHotel;
      phone.visible=false;if(handset)handset.phone.visible=false;headphones.visible=!inHotel;
      const clock=walking?walking.age:reduced?2.4:t;
      const cheer=finish?.12+(won?.81:.40)*smooth(t,3.12,7.40)*(1-smooth(t,8.65,12.33)):
        walking?.partner ? .025 :
        walking ? .073+.050*Math.sin(clock*.46) : .15+.55*smooth(t,3.7,6.8);
      extrasCrowd.update(reduced?0:clock,cheer);
      service?.update(clock,reduced);
      if(!inHotel){
        const sweep=clock*(116/60)*Math.PI/8;
        wash.target.position.set(-3.6+1.10*Math.sin(sweep),.78,-1.55+.57*Math.sin(sweep*2.0));
        barrel.lookAt(wash.target.position);wash.intensity=44+7*Math.cos(sweep*.50);
        crowd(walking?walking.age:reduced && !finish?2.4:t,finish,sequence.grid,!!walking||leftPub);
      }
      for(let i=2;i<actors.length;i++)actors[i].root.visible=!inHotel;
      guest.root.visible=!!person || opening && (!leftPub || !!walking);driver.root.visible=true;

      if(leftPub && !walking){
        pubActing?.parkGlass();
        for(const cup of cups)if(cup)cup.visible=false;
        for(const [id,actor] of people){
          if(actor===guest)continue;
          const {place,yaw,metres}=pubGuests.get(id).state;
          samplePerson(actor,t,place.x,0,place.z,yaw,metres,0,{dance:id==="sable"?.26:0,beat:t*3.5});
        }
      }
      if(!finish && !walking){
        const {depart,board,grid}=sequence;
        const startX=-2.93,startZ=2.84,stopX=greeting.x,stopZ=greeting.z,guestX=coDriverMark.x,guestZ=coDriverMark.z;
        const approach=smooth(t,3.85,7.10),turn=smooth(t,4.5,7.23);
        const driverYaw=Math.atan2(guestX-stopX,guestZ-stopZ);
        const guestYaw=Math.atan2(stopX-guestX,stopZ-guestZ);
        const cuePhase=cue?smooth(t,cue.start,cue.end):0;
        const acknowledgement=Math.sin(Math.PI*smooth(cuePhase,.60,.94));
        const seatTime=THREE.MathUtils.clamp((t-board)/1.92,0,1);
        const boarding=doors?seatAt("seat",seatTime):smooth(seatTime,0,1);
        const open=smooth(t,board-.78,board+.05)*(1-smooth(t,board+1.75,grid-.06));
        positionCar(1.05,partyCarZ);
        if(rival){
          const stageIn=smooth(t,depart-.30,grid-.16);
          const x=10.9-9.35*stageIn;
          rival.position.set(x,rivalRest,4.05+.72*(1-stageIn));
          rival.rotation.y=Math.PI/2-.085*Math.sin(stageIn*Math.PI);
          rivalShadow.position.set(x,.009,rival.position.z);
          for(const wheel of rival.userData.wheels??[])if(wheel.spin)wheel.spin.rotation.x=-stageIn*26;
        }
        doors?.open(open,open);
        if(t<depart){
          if(t<7.10){
            const travelYaw=Math.atan2(stopX-startX,stopZ-startZ);
            const yaw=turnToward(travelYaw,driverYaw,smooth(t,5.96,7.10));
            const glance=Math.atan2(Math.sin(driverYaw-yaw),Math.cos(driverYaw-yaw));
            walk(driver,t,[startX,startZ],[stopX,stopZ],(t-3.85)/3.25,3.25,yaw,{look:glance*.72*turn});
          }else{
            const speaking=cue?.speaker==="Driver";
            samplePerson(driver,t,stopX,0,stopZ,driverYaw,0,0,{talk:speaking?.54:.06,
              look:speaking?.04:.09*Math.sin(t*1.4),nod:cue && person && cue.speaker===person.name ? .12*acknowledgement : 0,mouth:speaking?mouthAt(cue.id,t-cue.start):0});
            const line=sequence.lines.find(l=>l.speaker==="Driver" && t>=l.start-.26 && t<l.end+.16);
            converse(driver,t,line,0);
          }
          if(person){
            const speaking=!!cue && cue.speaker===person.name;
            samplePerson(guest,t,guestX,0,guestZ,lerp(-.13,guestYaw,turn),0,0,
              {look:turn*.06*Math.sin(t*1.52),nod:cue?.id==="driver-deal" ? .13*acknowledgement : 0,talk:speaking?.52:.08,mouth:speaking?mouthAt(cue.id,t-cue.start):0});
            if(t>=7.10){
              const line=sequence.lines.find(l=>l.speaker===person.name && t>=l.start-.26 && t<l.end+.16);
              converse(guest,t,line,1);
            }
            const flirt=cue?.id.endsWith("-stakes"),gesture=flirt?Math.sin(cuePhase*Math.PI):0;
            if(gesture){
              guest.bones.Bip01RHand.getWorldPosition(joined);
              guest.root.localToWorld(look.set(-.17,1.20,.22));joined.lerp(look,gesture*.65);
              guest.reachFor("R",joined);guest.grasp("R",gesture*.24);
            }
            if(t>5.0){
              driver.bones.Bip01REye.getWorldPosition(look);guest.attend(look,.78*turn);
              guest.bones.Bip01LEye.getWorldPosition(look);driver.attend(look,.80*turn);
              guest.speak(speaking?cue.id:null,speaking?t-cue.start:0,flirt?.59:.28);
              if(cue?.speaker==="Driver")driver.speak(cue.id,t-cue.start,.21);
            }
          }
        }else if(t<board){
          doorWalk(driver,0,t,depart,board);
          if(person){doorWalk(guest,1,t,depart,board);walkTogether(t,depart);}
        }else{
          atCar(t,0,1-(motorcycle?smooth(t,board+.02,board+2.20):boarding),open,t-grid,0);
          if(person)atCar(t,1,1-(motorcycle?smooth(t,board+1.23,board+3.81):boarding),open,t-grid,0);
        }
        if(biker)biker.visible=false;if(pillion)pillion.visible=false;
        if(t<1.13){
          const u=reduced?.52:smooth(t,0,1.13);
          cameraAt(-4.10+.75*u,1.65+.18*u,5.76-.70*u,1.14-.45*u,1.45,-3.54,53-3*u);
        }else if(t<2.02){
          const u=reduced?.45:smooth(t,1.13,2.02);
          cameraAt(boothX-.71+.22*u,1.57+.15*u,boothZ+.73-.18*u,boothX-.12,1.17,boothZ-.06,45);
        }else if(t<3.92){
          const u=reduced?.52:smooth(t,2.02,3.92);
          const a=actors[2].root.position,b=actors[3].root.position,x=(a.x+b.x)*.5,z=(a.z+b.z)*.5;
          cameraAt(x-2.16+.67*u,.98+.49*u,z+1.93+.37*u,x,1.05+.18*u,z,45);
        }else if(kind==="pub-intro" && t<5.67){
          const move=smooth(t,3.92,5.67);
          cameraAt(2.16+.22*move,1.61+.045*move,-5.10-.16*move,3.46,1.38,-6.91,camera.aspect<1?46:36);
        }else if(kind==="pub-intro"){
          const move=smooth(t,5.67,6.93);
          cameraAt(-4.35+.29*move,1.58+.04*move,1.16-.17*move,-.81,1.27,-4.15,camera.aspect<1?58:47);
        }else if(t<7.35){
          const u=reduced?.50:approach,p=driver.root.position;
          cameraAt(p.x-.52-.18*u,1.49+.16*u,p.z+1.64+.30*u,lerp(p.x,guestX,.71),1.33,lerp(p.z,guestZ,.71),47);
        }else if(t<depart && person){
          // Keep both shoulder cameras on the same side when the player chooses an approach.
          // Hold on the last speaker through a pause until the other person answers.
          const shotLine=cue??sequence.lines.findLast(line=>line.start<=t);
          const ux=Math.sin(guestYaw),uz=Math.cos(guestYaw),sx=uz,sz=-ux;
          const mx=(stopX+guestX)*.5,mz=(stopZ+guestZ)*.5;
          if(shotLine?.id==="driver-deal"){
            cameraAt(mx+2.72*sx,1.54,mz+2.72*sz,mx,1.33,mz,43);
          }else if(shotLine?.speaker==="Driver"){
            cameraAt(stopX-1.72*ux+.87*sx,1.63,stopZ-1.72*uz+.87*sz,stopX,1.49,stopZ,33);
          }else{
            const drift=reduced?0:.11*smooth(t,7.35,depart);
            cameraAt(guestX+1.72*ux+(.87+drift)*sx,1.61,guestZ+1.72*uz+(.87+drift)*sz,guestX,1.47,guestZ,32);
          }
        }else if(t<board-.3){
          const u=smooth(t,depart,board);
          const a=driver.root.position,b=person?guest.root.position:a;
          const mx=(a.x+b.x)*.5,mz=(a.z+b.z)*.5;
          const length=camera.aspect<1?1.28:1;
          const fromBar=walkCameraSide===1;
          cameraAt(mx+(fromBar?3.72:-2.85+.64*u)*length,fromBar?1.85+.29*u:1.48+.16*u,mz+(fromBar?.96:3.72+.34*u)*length,mx+.08,1.03,mz,camera.aspect<1?58:47);
        }else if(t<grid){
          const u=smooth(t,board,grid);
          if(motorcycle){
            if(person && t>=board+1.22){
              // Stay broadside so her shoulder never hides the spare on the
              // tail. Follow it up to her eyes, then settle back onto the bike.
              const lift=smooth(t,board+1.62,board+2.70),settled=smooth(t,board+2.90,grid);
              cameraAt(.85+.18*lift+.09*settled,1.64+.09*lift,3.68-.12*settled,
                1.45+.04*lift-.19*settled,1.09+.12*lift-.14*settled,partyCarZ+.29,50+2*settled);
            }else cameraAt(-1.58+.23*u,1.24+.14*u,2.79-.12*u,.99+.16*u,1.04,partyCarZ+.02,49);
          }else cameraAt(-2.31+.29*u,1.36,4.01-.22*u,1.05+.12*u,1.03,partyCarZ,43);
        }
      }else if(walking && !finish){
        positionCar(1.05,partyCarZ);doors?.open(0,0);
        if(biker)biker.visible=false;if(pillion)pillion.visible=false;
      }else if(!carrying){
        const arrive=smooth(t,0,3.05),x=lerp(5.8,.15,arrive);
        positionCar(x,partyCarZ);
        for(const w of car.userData.wheels??[])if(w.spin)w.spin.rotation.x=-arrive*17;
        const left=smooth(t,2.85,3.72)*(1-smooth(t,5.41,6.64));
        const right=smooth(t,3.18,4.09)*(1-smooth(t,5.89,7.22));
        doors?.open(left,right);
        const offDriver=motorcycle?6.05:5.42,offGuest=motorcycle?4.89:5.94;
        const d=smooth(t,motorcycle?3.92:3.28,offDriver),g=smooth(t,motorcycle?2.94:3.70,offGuest);
        if(t<=offDriver)atCar(t,0,d,left,t,0,true);
        if(person && t<=offGuest)atCar(t,1,g,right,t,0,true);
        const closeup=kiss && t>=10.25;
        if(biker)biker.visible=false;if(pillion)pillion.visible=false;
        if(t>offDriver && !closeup){
          if(t<7.17)finishWalk(t,0,offDriver,7.17);
          if(t>=7.17){
            const u=t-7.17,show=smooth(u,0,.57)*(1-smooth(u,2.10,3.18));
            samplePerson(driver,t,-1.03,0,2.55,turnToward(-2.53,faceGuest,smooth(u,2.03,3.08)),0,0,
              {cheer:show*.62,talk:.53,look:.36*Math.sin(u*1.4)});
            if(show>.02){
              // A tap to the chest, then a one-handed salute to the people by the kerb.
              const salute=smooth(u,.48,1.21);
              look.set(-.13-.29*salute,1.38+.40*salute,.20+.09*Math.sin(u*3.7));
              driver.reachFor("R",driver.root.localToWorld(look));
            }
          }
        }
        if(person && t>offGuest && !closeup){
          if(t<10.25)finishWalk(t,1,offGuest,motorcycle?9.64:10.25);
          else{
            samplePerson(guest,t,-2.17,0,2.37,1.41,0,0,{talk:.60,look:-.12+.10*Math.sin(t*2.5),mouth:mouthAt(person.id+(won?"-victory":"-yard-loss"),t-10.24)});
            const gesture=smooth(t,10.26,10.93)*(1-smooth(t,11.64,12.83));
            look.set(.30+.17*gesture,1.07+.24*gesture,.25);
            guest.reachFor("L",guest.root.localToWorld(look));
          }
        }
        if(person && t>=10.25){
          if(kiss)kiss(t);
          else{
            guest.speak(person.id+"-yard-loss",t-10.24,.22);
            driver.bones.Bip01REye.getWorldPosition(look);guest.attend(look,.68);
            guest.bones.Bip01LEye.getWorldPosition(look);driver.attend(look,.57);
          }
        }
        if(won)ending.highFive(t,walk);
        if(t<3.05){cameraAt(-3.78+t*.26,.87,6.35-t*.23,x+.24,.76,partyCarZ,43);}
        else if(t<6.58){const u=(t-3.05)/3.53;cameraAt(-2.42+u*.5,1.12+u*.22,4.9-.39*u,-.16,1.04,1.93,47);}
        else if(t<8.64){
          const u=smooth(t,6.58,8.64);
          cameraAt(-2.26+.83*u,1.31+.18*u,6.35-.42*u,-1.39,1.36+.12*Math.sin(u*Math.PI),3.16,42);
        }
        else if(t<10.26){const u=(t-8.94)/1.32;cameraAt(-1.81+u*.22,1.64,3.49-u*.16,-2.82,1.24,-.78,51);}
        else if(kiss){
          const a=driver.bones.Bip01LEye.getWorldPosition(local),b=guest.bones.Bip01REye.getWorldPosition(look);
          const x=(a.x+b.x)*.5,y=(a.y+b.y)*.5,z=(a.z+b.z)*.5;
          const push=smooth(t,10.58,13.31),release=smooth(t,14.60,16.15);
          if(camera.aspect<1 && t<12.18){
            // Hear the invitation over the driver's shoulder. On a tall
            // screen this leaves the speaker's face and the hand reaching in view.
            cameraAt(b.x+1.25,b.y+.035,b.z+1.14,b.x+.09,b.y-.10,b.z,44);
          }else{
            const lensAngle=41-10*push+1.6*release;
            const distance=Math.max(2.55-1.34*push+.54*release,
              (Math.abs(a.x-b.x)+.49)/(2*camera.aspect*Math.tan(THREE.MathUtils.degToRad(lensAngle*.5))));
            const bearing=lerp(.12,-.24,push);
            cameraAt(x+distance*Math.sin(bearing),1.63-.075*push,z+distance*Math.cos(bearing),x,y-.105+.035*push,z,lensAngle);
          }
        }else cameraAt(-.62,1.57,4.88,-1.69,1.37,2.44,44);
      }else{
        const age=t-liftStart;
        ending.carryToHotel(age,inHotel);
        if(!inHotel){positionCar(.15,partyCarZ);doors?.open(0,0);}
        if(biker)biker.visible=false;if(pillion)pillion.visible=false;
        if(age<2.7)driver.speak("driver-walk",age-.19,.38);
        guest.speak(null,0,.42+.20*smooth(age,.85,1.56));
        if(inHotel){
          entrance.update(driver,guest,t);
          if(porterShadow)porterShadow.position.set(porter.root.position.x,.014,porter.root.position.z);
        }
        const p=driver.root.position,portrait=camera.aspect<1;
        guest.bones.Bip01Spine2.getWorldPosition(look);
        const mx=lerp(p.x,look.x,.40),mz=lerp(p.z,look.z,.40);
        if(!inHotel){
          const push=reduced?0:smooth(age,1.16,2.66);
          cameraAt(mx+.19+.17*push,1.26+.13*push,mz-2.71+.14*push,
            mx,1.01+.15*push,mz,portrait?58:44);
        }else if(p.z>-7.80){
          const enter=smooth(-p.z,3.55,7.80);
          cameraAt(mx+1.16+.41*enter,1.52+.06*enter,mz+2.80-.24*enter,
            mx-.12,1.27,mz-.84,portrait?58:43);
        }else{
          const step=smooth(-p.z,7.80,10.27);
          cameraAt(mx+.81-.27*step,1.54,mz-2.12+.11*step,
            mx,1.35+.07*step,mz-.03,portrait?52:35);
        }
      }
      if(!finish && !walking && camera.aspect<1){
        if(t>=1.13 && t<2.02){
          cameraAt(boothX-.52,1.69,boothZ+.88,boothX-.08,1.22,boothZ-.02,51);
        }else if(t<3.92){
          const a=actors[2].root.position,b=actors[3].root.position;
          const x=(a.x+b.x)*.5,z=(a.z+b.z)*.5;
          cameraAt(x-1.60,1.27,z+3.32,x,1.04,z,53);
        }else if(t<7.35){
          const p=driver.root.position;
          cameraAt(p.x-.54,1.70,p.z+1.68,-1.32,1.25,-.60,60);
        }else if(t<sequence.depart && person){
          camera.fov+=9;camera.updateProjectionMatrix();
        }else if(motorcycle && t>=sequence.board-.30 && t<sequence.grid){
          camera.fov+=14;camera.updateProjectionMatrix();
        }else if(t>=sequence.board-.30 && t<sequence.grid){
          cameraAt(-2.78,1.47,4.69,.38,1.02,1.58,54);
        }
      }
      if(!finish && !walking && t>=4.22 && t<5.92){
        const beat=reduced?.6:smooth(t,4.22,5.92),portrait=camera.aspect<1;
        cameraAt(4.23+.18*beat,1.40+.07*beat,-.24-.22*beat,4.12,1.40,-2.30,portrait?55:36);
      }
      if(doors && !walking && ((!finish && t>=sequence.board+1.92 && t<sequence.grid+.06) || (finish && t>=1.90 && t<3.05))){
        // The lens rides under the windshield. The same people who came to the car
        // look across to one another before the cut back to the starter.
        const shift=finish?.7:smooth(t,sequence.board+1.92,sequence.grid);
        const portrait=camera.aspect<1;
        const closeSeat=person && !finish?1:-1;
        const x=portrait?closeSeat*.13:lerp(.14,.045,shift);
        car.localToWorld(local.set(x,doors.seatY+.73,doors.doorZ-.19));
        const subjectX=portrait?closeSeat*doors.halfWidth*.37:person?-.03:-doors.halfWidth*.37;
        car.localToWorld(look.set(subjectX,doors.seatY+.66,doors.seatZ-.045));
        cameraAt(local.x,local.y,local.z,look.x,look.y,look.z,portrait?60:67);
      }
      if(walking && !finish){
        const w=walking;cue=liveLine;dancers.update(w,pub.destination,reduced);
        samplePerson(driver,w.age,w.x,0,w.z,w.yaw,w.distance,w.pace,{hurry:w.pace>2?1:0,look:w.look||0});

        for(const cup of cups)if(cup)cup.visible=false;
        // Once a conversation shot settles, the previous frustum can exclude
        // distant performers. Routing and the positions of all six guests keep
        // advancing, including through a cut back to the player's shoulder.
        const settled=w.partner && pubCamera.role===w.partner && w.age-pubCamera.since>.68 &&
          lastPubAspect===camera.aspect && w.age>=lastPubAge && w.age-lastPubAge<.14 &&
          (!cue || pubCamera.lastLine?.id===cue.id);
        lastPubAge=w.age;lastPubAspect=camera.aspect;
        for(const [role,actor] of people){
          const speaking=w.partner===role,listen=speaking && !cue?.driver;
          const posture=pubGuests.get(role).update(w,pub.destination===role,reduced);
          const {place,near}=posture,phase=w.age+role.charCodeAt(0)*.56;
          if(settled && !speaking && role!=="jules"){
            castBounds.center.set(place.x,1.01,place.z);castBounds.radius=2.10;
            if(!shotFrustum.intersectsSphere(castBounds) && Math.hypot(place.x-w.x,place.z-w.z)>3.2){
              actor.root.position.set(place.x,0,place.z);actor.root.rotation.y=posture.yaw;actor.root.visible=false;
              continue;
            }
          }
          const dance=posture.gesture*(role==="sable"?.57:role==="hana"?.20:0);
          samplePerson(actor,phase,place.x,0,place.z,posture.yaw,posture.metres,posture.pace,{
            dance:dance>.026?dance:0,beat:phase*3.52,look:.13*Math.sin(phase*.82)*(1-near)+THREE.MathUtils.clamp(posture.turn*.25,-.37,.37),
          });
          const dancing=dancers.perform(actor,posture);
          pubActing.social(actor,posture,w,reduced,dancing);
          if(!speaking)continue;
          converse(actor,w.age,listen?cue:null,1);converse(driver,w.age,cue?.driver?cue:null,0);
          pubActing.dialogue(actor,w,cue,reduced);
        }
        handset.perform(people.get("vega"),driver,w,pubGuests.get("vega").state.near,cue,reduced);
        const other=w.partner && people.get(w.partner).root.position;
        if(other){
          const dx=other.x-w.x,dz=other.z-w.z;
          const len=Math.max(.1,Math.hypot(dx,dz)),ux=dx/len,uz=dz/len,portrait=camera.aspect<1;
          if(pubCamera.role!==w.partner){
            pubCamera.role=w.partner;pubCamera.since=w.age;pubCamera.lastLine=null;
            pubCamera.from.copy(camera.position);camera.getWorldDirection(pubCamera.target);
            pubCamera.target.multiplyScalar(focusDistance).add(pubCamera.from);
            // Pick the shoulder that faces the open yard and hold this side
            // of the actors' eyeline through both halves of the conversation.
            pubCamera.side=(dx*.88-dz*.33>=0)?1:-1;
          }
          if(cue)pubCamera.lastLine=cue;
          const shot=pubCamera.lastLine;
          const single=shot && !shot.id.endsWith("-hello") && shot.id!=="driver-deal";
          let fov=portrait?49:38;
          const distance=Math.max(1.84,(len+.62)/(2*camera.aspect*Math.tan(THREE.MathUtils.degToRad(fov*.5))));
          const role=single?(shot.driver?"driver":"guest"):"pair";
          const take=w.partner+"/"+pubCamera.since+"/"+role+"/"+portrait;
          pubCamera.side=frameConversation({driver,guest:w.partner,role,shot:take,portrait,distance,preferred:pubCamera.side,ux,uz},local,look);
          if(single)fov=portrait?43:30;
          if(!reduced && handset.framePhoto(cue,w.age,portrait,local,look))fov=portrait?34:31;
          const settle=reduced?1:smooth(w.age-pubCamera.since,0,.58);
          if(settle<1){local.lerp(pubCamera.from,1-settle);look.lerp(pubCamera.target,1-settle);}
          cameraAt(local.x,local.y,local.z,look.x,look.y,look.z,fov);
        }else{
          if(pubCamera.role){
            pubCamera.exit=w.age;pubCamera.from.copy(camera.position);camera.getWorldDirection(pubCamera.target);
            pubCamera.target.multiplyScalar(focusDistance).add(pubCamera.from);pubCamera.role=null;
          }
          if(openingInsert && !entry){
            pubCamera.exit=w.age;pubCamera.from.copy(camera.position);camera.getWorldDirection(pubCamera.target);
            pubCamera.target.multiplyScalar(focusDistance).add(pubCamera.from);
          }
          openingInsert=false;
          const travel=reduced?0:Math.sin(w.distance*5.55)*Math.min(.015,w.pace*.006);
          const orbit=w.orbit||0,pitch=w.pitch||0,c=Math.cos(orbit),s=Math.sin(orbit);
          look.set(w.x+.10*c-.91*s+w.vx*.12,1.18-.32*pitch,w.z-.10*s-.91*c+w.vz*.11);
          local.set(w.eyeX+.27*c+2.55*s,1.77+travel+pitch,w.eyeZ-.27*s+2.55*c);
          sight.origin.set(w.x,1.48,w.z);sight.direction.copy(local).sub(sight.origin).normalize();
          if(Math.abs(orbit)+Math.abs(pitch)>.015){
            // Pull in along the sightline when orbiting past a post or a
            // parked vehicle. A shorter lens arm keeps the player visible.
            let length=local.distanceTo(sight.origin);
            for(const obstacle of pubCameraBlocks){
              if(!sight.intersectBox(obstacle,intercept))continue;
              length=Math.min(length,Math.max(.45,intercept.distanceTo(sight.origin)-.19));
            }
            sight.at(length,local);
          }else if(sight.intersectBox(cameraHull,intercept) && intercept.distanceToSquared(sight.origin)<local.distanceToSquared(sight.origin)){
            local.y+=.92;local.z-=.48;
          }
          const released=reduced?1:smooth(w.age-pubCamera.exit,0,.40);
          if(released<1){local.lerp(pubCamera.from,1-released);look.lerp(pubCamera.target,1-released);}
          let lensAngle=camera.aspect<1?60:52;
          if(entry && !reduced && t<.88){
            const a=pubGuests.get("hana").state.place,b=pubGuests.get("sable").state.place;
            const x=(a.x+b.x)*.5,z=(a.z+b.z)*.5,slide=smooth(t,0,.88);
            local.set(x+1.10-.29*slide,1.52+.035*slide,z+2.85-.12*slide);
            look.set(x,1.20,z);lensAngle=camera.aspect<1?53:38;openingInsert=true;
          }else if(entry && service && !reduced && t<1.68){
            // From the dance floor to the kitchen pass, then back over the
            // player's shoulder. All three cameras share the playable room.
            const slide=smooth(t,.88,1.68);
            local.set(2.18+.12*slide,1.68-.018*slide,-5.16-.07*slide);
            look.set(3.46,1.38,-6.91);lensAngle=camera.aspect<1?46:36;openingInsert=true;
          }else if(entry && !reduced){
            const along=1-smooth(t,service?1.68:.88,2.15);
            local.x-=.42*along;local.y+=.15*along;
            look.x+=.14*along;look.z-=1.52*along;
          }
          cameraAt(local.x,local.y,local.z,look.x,look.y,look.z,lensAngle);
        }
      }
      if(!finish && !walking && t>=sequence.depart && t<sequence.grid){
        camera.updateMatrixWorld();driver.bones.Bip01Spine2.getWorldPosition(local);local.applyMatrix4(camera.matrixWorldInverse);
        const frontDepth=-local.z;
        for(let i=2;i<actors.length;i++){
          const actor=actors[i];actor.bones.Bip01Head.getWorldPosition(local);local.applyMatrix4(camera.matrixWorldInverse);
          if(-local.z>0 && -local.z<Math.min(frontDepth-.23,2.30) && Math.abs(local.x)<.72 && Math.abs(local.y)<1.03){
            actor.root.visible=false;if(cups[i-2])cups[i-2].visible=false;if(i===actors.length-1)headphones.visible=false;
          }
        }
      }
      // The cool street and the shaded hotel canopy stay continuous under
      // a travelling camera. Fade the exterior fill as the lobby lamps take over.
      const interior=inHotel?smooth(-driver.root.position.z,5.70,9.28):0;
      const byBar=walking?1/(1+.12*((walking.x-4.05)**2+(walking.z+5.29)**2)):0;
      const [keyLight,rimLight,bounceLight]=rigLights;
      keyLight.color.copy(streetKey).lerp(insideKey,interior);keyLight.intensity=1.71+.18*interior-.22*byBar;
      rimLight.color.copy(streetRim).lerp(insideRim,interior);rimLight.intensity=1.17-.58*interior;
      bounceLight.color.copy(streetBounce).lerp(nearSign,byBar);bounceLight.intensity=.69-.40*interior;
      skyFill.intensity=.84+.075*byBar-.19*interior;
      camera.updateMatrixWorld();
      shotFrustum.setFromProjectionMatrix(shotMatrix.multiplyMatrices(camera.projectionMatrix,camera.matrixWorldInverse));
      for(const [i,actor] of actors.entries()){
        // Animated skin bounds vary too much for the bind-pose sphere. A
        // generous standing volume also keeps a nearby off-camera shadow.
        if(actor.root.visible){
          castBounds.center.copy(actor.root.position);castBounds.center.y+=.92;
          castBounds.radius=shadowKey?1.68:1.26;
          if(!shotFrustum.intersectsSphere(castBounds))actor.root.visible=false;
        }
        if(actor.root.visible)actor.settleHair(walking?walking.age:t);
        const foot=feet[i];foot.visible=actor.root.visible;foot.position.set(actor.root.position.x,.012,actor.root.position.z);
        for(const [j,side] of ["L","R"].entries()){
          if(actor.root.visible){
            actor.bones["Bip01"+side+"Foot"].getWorldPosition(heel);
            actor.bones["Bip01"+side+"Toe0"].getWorldPosition(toe);
            const lift=smooth(Math.min(heel.y-.075,toe.y-.032),.005,.18);
            footprint.position.lerpVectors(heel,toe,.48);footprint.position.y=.017;
            footprint.rotation.order="YXZ";footprint.rotation.set(-Math.PI/2,Math.atan2(toe.x-heel.x,toe.z-heel.z),0);
            footprint.scale.set(.25*(1-lift),.40*(1-lift),1);
          }else footprint.scale.set(0,0,0);
          footprint.updateMatrix();soles.setMatrixAt(i*2+j,footprint.matrix);
        }
      }
      soles.instanceMatrix.needsUpdate=true;
      if(shadowKey && lastShadowSet!==inHotel){
        // Three draws shadows before it updates a scene's lighting state.
        // Prime that state on each change of set, including the first shot.
        renderer.compile(noGeometry,camera,scene);lastShadowSet=inHotel;
      }
      if(!inHotel)water.draw(t,{opening:!finish,launch:0,arrival:finish?t:0,
        mirrorVisible:finish?t<1.91 || t>3.05 && t<10.26:t<1.14 || t>=2.02 && t<7.35,
        reduced,height:renderer.domElement.height});
      const fStop=walking?(walking.partner?9:5):inHotel?8:finish?7:t<3.92?8:t>=sequence.depart?5:11.0;
      if(poseOnly)return fStop;
      expose(fStop);
    }
    function expose(fStop){
      if(lens)lens.render(scene,camera,focusDistance,fStop);else renderer.render(scene,camera);
    }
    function resize(w,h){
      // Preserve the horizontal composition on wide displays. Portrait cameras follow the active pair.
      if(w>h){w=Math.min(w,h*16/9);h=w*9/16;}
      else h=Math.min(h,w*1.90);
      const scale=Math.min(1,(compact?840:1440)/w,Math.sqrt((compact?330000:balanced?640000:960000)/(w*h)));
      const width=Math.max(1,Math.round(w*scale)),height=Math.max(1,Math.round(h*scale));
      const resized=canvas.width!==width || canvas.height!==height,aspect=w/h;
      const reframed=camera.aspect!==aspect;
      if(resized)renderer.setSize(width,height,false);
      if(reframed){camera.aspect=aspect;camera.updateProjectionMatrix();}
      return resized || reframed;
    }
    const warmViewport=new THREE.Vector4();
    function smallExposure(fStop){
      // The same actors, shaders and textures enter the GPU at the shot's
      // true aspect. Keep hidden fill small while a different camera is live.
      renderer.getViewport(warmViewport);
      const scale=Math.min(1,208/Math.max(warmViewport.z,warmViewport.w));
      renderer.setViewport(0,0,Math.max(1,Math.round(warmViewport.z*scale)),Math.max(1,Math.round(warmViewport.w*scale)));
      try{expose(fStop);}finally{renderer.setViewport(warmViewport);}
    }
    function rehearse(kind,t,sequence){
      smallExposure(draw(kind,t,sequence,null,false,null,true));
    }
    function shotMeshes(){
      const meshes=[];
      scene.traverseVisible(object=>{
        if(object.geometry && object.material && camera.layers.test(object.layers))meshes.push(object);
      });
      return meshes;
    }
    // The street uses a moving spot. Behind the hotel doors a point light
    // replaces it. Both light lists need their own linked material variants.
    // The cabin insert and the mid-dismount helmet transfer expose different
    // surfaces from either parked pose. The porter opens a second lobby view.
    const vehicleInsert=motorcycle?4.14:2.35;
    const streetViews=[0,1.48,vehicleInsert,5.35,7.62,...(person?[11.42,13.82,17.62]:[10.37])];
    const lobbyViews=person?[hotelCut+.1,20.22,21.06,22.52,24.16]:[];
    const finishSets=person?[lobbyViews,streetViews]:[streetViews];
    let viewIndex=0,warmShot=null;
    const visibleInSet=new Set();
    function linkFinish(behindRace){
      const views=finishSets[0];
      if(!views)return true;
      // Limit compilation to what can appear in this light setup. Walking
      // through the hidden set would link the entire hotel against street lights.
      if(viewIndex<views.length){
        draw("finish",views[viewIndex++],undefined,null,false,null,true);
        for(const mesh of shotMeshes())visibleInSet.add(mesh);
        return false;
      }
      if(!warmShot){
        const shadows=warmDirectionalShadows(renderer,scene,camera,visibleInSet,materials,true);
        const colour=warmDraws(renderer,scene,camera,visibleInSet,lens?.compile,[],true);
        warmShot=smallBatch=>shadows(smallBatch) && colour(smallBatch);
      }
      if(!warmShot(behindRace))return false;
      finishSets.shift();visibleInSet.clear();viewIndex=0;warmShot=null;
      return !finishSets.length;
    }
    async function exposeFinish(){
      // Integrated drivers can spend a full video frame or more building a
      // pipeline on its first actual draw, even after successful linking.
      // Complete those draws under the finish cover before its clock starts.
      const times=won && person?[...lobbyViews,...streetViews]:[0,1.48,vehicleInsert,5.35,7.62,person?11.65:10.37];
      for(const time of times){
        if(dead || cancelled?.())return;
        rehearse("finish",time);
        await waitForPicture(renderer,()=>dead || !!cancelled?.());
      }
    }
    let warmOpening=null;
    function prepareOpening(behindMenu=false){
      extrasCrowd?.update(0,.22);
      if(!warmOpening){
        party.visible=true;hotel.visible=false;
        const shadows=warmDirectionalShadows(renderer,scene,camera,[scene],materials);
        const colour=warmDraws(renderer,scene,camera,[scene],lens?.compile);
        warmOpening=smallBatch=>shadows(smallBatch) && colour(smallBatch);
      }
      return warmOpening(behindMenu);
    }
    await extrasCrowd?.ready;
    extrasCrowd?.reveal();
    if(cancelled?.()){dispose();return null;}
    return {draw,rehearse,resize,pub,driver,...(capture?{camera,guests:people}:{}),get companion(){return person?guest:null;},selectPartner,dispose,linkFinish,exposeFinish,prepareOpening,
      waitForPicture:()=>waitForPicture(renderer,()=>dead || !!cancelled?.()),
      outcome(value){won=value;kiss=won?kissPerformance:null;}};
  }catch(error){dispose();throw error;}
}
