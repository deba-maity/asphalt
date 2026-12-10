import * as THREE from "three";
import {RGBELoader} from "three/addons/loaders/RGBELoader.js";
import {getawayPerformer,mouthAt,seatAt} from "./getaway-cast.js";
import {createVehicle,loadVehicleDetail,alignVehicleToSurface,disposeVehicle,seatBikePassenger} from "./vehicle.js";
import {rigBoardingDoors} from "./boarding-doors.js";
import {loadDuet,loadStreetPerformances} from "./dance-duet.js";
import {createCinematicLens} from "./cinematic-lens.js";
import {dressDeck} from "./meet-deck.js";
import {marlowDesk} from "./marlow-desk.js";
import {buildMarlow} from "./marlow-entrance.js";
import {conversationPerformance,finishPerformances} from "./street-performances.js";
import {filmFleet} from "./fleet.js";
import {finishSeconds,streetSequence} from "./street-sequence.js";
import {maps,vehicles} from "./data.js";
import {wetStreet} from "./wet-street.js";
import {cabinPerformance} from "./cabin-performance.js";
import {printRouteNotes} from "./route-notes.js";

export const partyPlate=new URL("./cinematic/mercer-party.webp",import.meta.url).href;
export const hotelPlate=new URL("./cinematic/marlow-hotel.webp",import.meta.url).href;
const lobbyPlate=new URL("./cinematic/marlow-lobby.webp",import.meta.url).href;
const curbPlate=new URL("./cinematic/mercer-curb.webp",import.meta.url).href;
const sidePlate=new URL("./cinematic/yard-front.webp",import.meta.url).href;
const streetLight=new URL("./cinematic/meet-light.hdr",import.meta.url).href;
const skyPlate=new URL("./horizons/neon.webp",import.meta.url).href;
const asphalt=new URL("./architecture/asphalt.webp",import.meta.url).href;
export const filmLength={finish:finishSeconds};
const {lerp,smoothstep:smooth}=THREE.MathUtils;
const v=(x=0,y=0,z=0)=>new THREE.Vector3(x,y,z);

// Metres, seconds and a common ground plane keep the close-ups continuous with the wide shots.
export async function createStreetFilm(canvas,{spec,color,person,district=maps[0],compact=false,capture=false,opening=false,won=false}){
  const leadRole=person?.id||"mira";
  const crew=["vega","hana","sable","noor","jules","mira"].filter(id=>id!==leadRole);
  const crowdRoles=["driver",leadRole,crew[0],"courier",crew[1],crew[2],crew[3],crew[4]];
  const heroDetail=compact?null:filmFleet(spec.asset);
  const extras=vehicles.find(item=>item.id==="street-sedan");
  const competitor=vehicles.find(item=>item.asset==="touring")??extras;
  const loader=new THREE.TextureLoader(),textures=[],actors=[],cars=[],geometries=[],materials=[];
  const renderer=new THREE.WebGLRenderer({canvas,antialias:true,alpha:false,preserveDrawingBuffer:capture,powerPreference:"high-performance"});
  renderer.outputColorSpace=THREE.SRGBColorSpace;
  renderer.toneMapping=THREE.ACESFilmicToneMapping;renderer.toneMappingExposure=1.02;
  const scene=new THREE.Scene(),camera=new THREE.PerspectiveCamera(42,1,.06,110);
  const lens=compact?null:createCinematicLens(renderer);
  let env,shadowKey;
  scene.environmentIntensity=.96;
  scene.background=new THREE.Color(0x222730);
  const ownMaterial=m=>(materials.push(m),m);
  const std=(color,props={})=>ownMaterial(new THREE.MeshStandardMaterial({color,roughness:.69,...props}));
  const basic=(color,props={})=>ownMaterial(new THREE.MeshBasicMaterial({color,...props}));
  const mesh=(group,g,m,x=0,y=0,z=0)=>{
    geometries.push(g);const item=new THREE.Mesh(g,m);item.position.set(x,y,z);group.add(item);return item;
  };
  let doors,soles,water,cabin,concierge,dead=false;
  function dispose(){
    if(dead)return;dead=true;concierge?.dispose();water?.dispose();cabin?.dispose();doors?.dispose();soles?.dispose();
    for(const actor of actors)actor.dispose();
    for(const car of cars)disposeVehicle(car);
    for(const item of new Set([...geometries,...materials,...textures]))item.dispose();
    lens?.dispose();shadowKey?.shadow.dispose();env?.dispose();renderer.dispose();renderer.forceContextLoss();
  }
  try{
    const plates=[partyPlate,opening?null:hotelPlate,asphalt,curbPlate,sidePlate,skyPlate,opening?null:lobbyPlate];
    const assets=await Promise.allSettled([...crowdRoles.map((role,i)=>getawayPerformer(role,i<2 || i===5 || !opening && i===3)),...plates.map(url=>url?loader.loadAsync(url):null),
      loadVehicleDetail(spec,true),loadVehicleDetail(extras),new RGBELoader().loadAsync(streetLight),heroDetail?.load(true),Promise.all([opening?loadDuet():null,loadStreetPerformances(opening)]),opening?loadVehicleDetail(competitor,true):null]);
    for(const [i,result] of assets.entries()){
      if(result.status!=="fulfilled")continue;
      if(i<crowdRoles.length)actors.push(result.value);
      else if(i<crowdRoles.length+plates.length && result.value)textures.push(result.value);
    }
    const failed=assets.find(a=>a.status==="rejected");if(failed)throw failed.reason;
    const [duet,takes]=assets.at(-2).value;
    const converse=conversationPerformance(takes.talk);
    const danceSamples=[new Float32Array(37),new Float32Array(37)];
    const hdr=assets.at(-4).value;
    const pmrem=new THREE.PMREMGenerator(renderer);
    env=pmrem.fromEquirectangular(hdr);scene.environment=env.texture;hdr.dispose();pmrem.dispose();
    const [partyMap,hotelMap,roadMap,curbMap,sideMap,skyMap,lobbyMap]=assets.slice(crowdRoles.length,crowdRoles.length+plates.length).map(result=>result.value);
    scene.add(...actors.map(a=>a.root));
    scene.background=skyMap;skyMap.mapping=THREE.EquirectangularReflectionMapping;
    for(const map of textures)map.colorSpace=THREE.SRGBColorSpace;
    const party=new THREE.Group(),hotel=new THREE.Group();scene.add(party,hotel);
    const entrance=opening?null:buildMarlow(hotel,hotelMap,lobbyMap,{mesh,std,basic});
    if(!opening){
      concierge=await getawayPerformer("lookout",true).catch(()=>null);
      if(concierge)hotel.add(concierge.root);
    }
    const desk=opening?null:marlowDesk(hotel,concierge,{mesh,std,basic,textures});
    scene.add(new THREE.HemisphereLight(0xffe5d2,0x4b3f48,1.02));
    for(const [c,k,x,y,z] of [[0xffcc98,1.76,-5,7,4],[0x92bcff,1.35,5,5,-5],[0xf3a36d,.75,-7,3,-7]]){
      const light=new THREE.DirectionalLight(c,k);light.position.set(x,y,z);scene.add(light);
      if(!compact && !shadowKey){
        shadowKey=light;light.castShadow=true;light.shadow.mapSize.set(1024,1024);
        Object.assign(light.shadow.camera,{left:-8,right:8,top:8,bottom:-8,near:.1,far:30});
        light.shadow.bias=-.0005;light.shadow.normalBias=.019;
        renderer.shadowMap.enabled=true;renderer.shadowMap.type=THREE.PCFSoftShadowMap;
      }
    }
    roadMap.wrapS=roadMap.wrapT=THREE.RepeatWrapping;roadMap.repeat.set(9,9);
    mesh(scene,new THREE.PlaneGeometry(90,75),basic(0x6e6361,{map:roadMap}),0,-.016,0).rotation.x=-Math.PI/2;
    function setWall(group,map,width,cut,depth){
      const height=width*941/1672;
      const top=map.clone();top.repeat.y=cut;top.offset.y=1-cut;top.needsUpdate=true;textures.push(top);
      mesh(group,new THREE.PlaneGeometry(width,height*cut),basic(0xffffff,{map:top,toneMapped:false}),0,height*cut/2,-8.5);
      const floor=map.clone();floor.repeat.y=1-cut;floor.needsUpdate=true;textures.push(floor);
      const reflection=mesh(group,new THREE.PlaneGeometry(width,depth),basic(0xe7e5ed,{map:floor,toneMapped:false,transparent:true,opacity:.83}),0,-.012,-8.5+depth/2);
      reflection.rotation.x=-Math.PI/2;
    }
    setWall(party,partyMap,31,.635,21);
    if(shadowKey){
      const receiver=mesh(scene,new THREE.PlaneGeometry(37,49),ownMaterial(new THREE.ShadowMaterial({opacity:.36,depthWrite:false})),0,.008,-1);
      receiver.rotation.x=-Math.PI/2;receiver.receiveShadow=true;
    }
    function shopfront(map,width,cut,x,z,yaw){
      const top=map.clone();top.repeat.y=cut;top.offset.y=1-cut;top.needsUpdate=true;textures.push(top);
      const h=width*.5625*cut;
      mesh(scene,new THREE.PlaneGeometry(width,h),basic(0xccc7ce,{map:top,toneMapped:false}),x,h*.5,z).rotation.y=yaw;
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
    mesh(party,new THREE.BoxGeometry(1.65,.86,.45),cone,boothX,.48,boothZ);
    const discs=[];
    for(const direction of [-1,1]){
      const x=boothX+direction*.49;
      mesh(party,new THREE.BoxGeometry(.49,.058,.51),steel,x,1.11,boothZ);
      const disc=mesh(party,new THREE.CylinderGeometry(.19,.19,.016,32),cone,x,1.15,boothZ);
      mesh(disc,new THREE.BoxGeometry(.055,.006,.019),gold,.067,.012,0);discs.push(disc);
    }
    dressDeck(party,discs,boothX,boothZ,{mesh,std,basic,textures});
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

    const car=createVehicle(spec,color,false,!!heroDetail),parked=createVehicle(extras,"#713c52");
    cars.push(car,parked);scene.add(car);party.add(parked);
    car.rotation.y=Math.PI/2;parked.rotation.y=.73;parked.position.set(-7.55,0,-5.48);
    alignVehicleToSurface(car);alignVehicleToSurface(parked);
    let rival=null,rivalRest=0,rivalShadow=null;
    if(opening){
      rival=createVehicle(competitor,"#cb7e3c");alignVehicleToSurface(rival);
      rivalRest=rival.position.y;cars.push(rival);party.add(rival);
      rivalShadow=shadow(3.4,5.7);rival.rotation.y=Math.PI/2;rivalShadow.rotation.z=rival.rotation.y;
    }
    water=wetStreet(party,car,rival,!compact && !!lens);
    const carRest=car.position.y;doors=spec.kind==="bike"?null:rigBoardingDoors(car);
    const biker=car.userData.rider?.lod,pillion=biker && person?seatBikePassenger(car,person):null;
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
      places[3]=[-3.65,2.48,1.3,"starter"];
      places[2]=[3.68,-2.10,1.98,"drink"];places[4]=[4.57,-2.52,-1.10,"drink"];
    }
    const cups=places.slice(0,actors.length-3).map(loc=>loc[3]==="drink"?makeCup():null);
    const local=v(),look=v(),joined=v(),driver=actors[0],guest=actors[1];
    cabin=doors?cabinPerformance(car,doors):null;
    const ending=finishPerformances(takes,driver,actors[3],guest);
    const partyCarZ=.94,front=spec.kind==="bike"?.57:doors.halfWidth+.43;
    const nose=Math.min(...car.userData.footprint.points.map(p=>p.z));
    const walkAround=Math.min(-2.75,.15+nose-.49),doorX=doors?.doorZ??0;
    // The flag is held in the starter's hand. The free edge lags behind the pole on the downstroke.
    const starter=actors[5],flag=new THREE.Group();
    party.add(flag);
    mesh(flag,new THREE.CylinderGeometry(.012,.014,1.16,12),gold,0,.41,0);
    const silk=new THREE.PlaneGeometry(.94,.61,18,10);
    const check=document.createElement("canvas");check.width=128;check.height=80;
    const ink=check.getContext("2d");
    for(let row=0;row<5;row++)for(let col=0;col<8;col++){
      ink.fillStyle=(row+col)%2?"#22242b":"#eee9dc";ink.fillRect(col*16,row*16,16,16);
    }
    const checks=new THREE.CanvasTexture(check);checks.colorSpace=THREE.SRGBColorSpace;textures.push(checks);
    const cloth=mesh(flag,silk,std(0xffffff,{map:checks,side:THREE.DoubleSide,roughness:.88}),.47,.65,0);
    const clothRest=silk.attributes.position.array.slice();
    const grip=v(),poleAxis=v(),up=v(0,1,0);
    const routeCard=new THREE.Group();scene.add(routeCard);
    let foldedMap=null,mapRest=null,handout,print;
    const propKind=person?.id;
    if(propKind==="mira" || propKind==="hana"){
      print=printRouteNotes(district);
      const map=print.texture;textures.push(map);
      const paper=new THREE.PlaneGeometry(.245,.168,8,4),corners=paper.attributes.position;
      for(let i=0;i<corners.count;i++)corners.setZ(i,.013*Math.abs(corners.getX(i)/.1225));
      paper.computeVertexNormals();foldedMap=paper;mapRest=corners.array.slice();
      handout=mesh(routeCard,paper,std(0xffffff,{map,side:THREE.DoubleSide}),.09,.002,.036);
      handout.rotation.x=-.74;
    }else if(propKind==="jules"){
      mesh(routeCard,new THREE.CylinderGeometry(.042,.031,.12,16),std(0xb98553));
      mesh(routeCard,new THREE.CylinderGeometry(.045,.045,.014,16),cone,0,.067,0);
    }else if(propKind==="vega"){
      mesh(routeCard,new THREE.BoxGeometry(.022,.17,.010),gold);
      mesh(routeCard,new THREE.TorusGeometry(.024,.007,6,14,4.6),gold,0,.10,0);
    }else if(propKind==="sable"){
      mesh(routeCard,new THREE.CylinderGeometry(.032,.032,.014,20),steel).rotation.x=Math.PI/2;
      mesh(routeCard,new THREE.CircleGeometry(.025,20),basic(0xc3c1a5),0,0,.009);
    }else if(propKind==="noor"){
      mesh(routeCard,new THREE.SphereGeometry(.070,16,8),cone).scale.set(.70,1,.30);
    }
    function waveFlag(t,sequence){
      const localTime=t-sequence.grid;
      const lift=smooth(localTime,-.25,1.45),strike=smooth(localTime,2.28,2.93);
      const anticipate=smooth(localTime,1.70,2.25)*(1-strike);
      const recover=smooth(localTime,2.96,3.70),reach=lift*(1-strike);
      samplePerson(starter,t,-3.65-.12*anticipate-.38*strike,0,2.48+.18*anticipate+.43*strike,
        1.34-.22*lift-.46*strike+.16*recover,0,0,
        {look:.13*Math.sin(t*.9),crouch:.16*anticipate+.34*strike*(1-recover),talk:localTime>0 && localTime<1.45?.24:0,
         mouth:mouthAt("party-call",localTime-.15)});
      starter.speak("party-call",localTime-.15,.16);
      if(lift>.01){
        const signal=smooth(localTime,-.10,.70)*(1-smooth(localTime,1.68,2.45));
        look.set(.25+.32*signal,1.03+.41*signal,.14+.24*signal);
        starter.reachFor("L",starter.root.localToWorld(look));
        // The starter steps back as the flag falls. The rear shoe stays planted until the front foot takes weight.
        look.set(-3.50-.31*smooth(localTime,2.72,3.53),.09+.11*Math.sin(Math.PI*smooth(localTime,2.72,3.53)),2.47+.39*smooth(localTime,2.72,3.53));
        starter.stepFoot("L",look,.10*(1-recover),smooth(localTime,1.68,2.20)*(1-recover));
      }
      look.set(-.20-.30*lift+.12*strike,.83+1.04*reach+.21*strike,.14+.29*strike);
      starter.reachFor("R",starter.root.localToWorld(look));starter.grasp("R",.78);
      starter.bones.Bip01RFinger11.getWorldPosition(grip);starter.bones.Bip01RFinger02.getWorldPosition(look);
      flag.position.copy(grip.lerp(look,.38));
      poleAxis.set(-.24-.43*lift, -.91+2.0*lift-1.22*strike, .16+.50*strike).normalize();
      flag.quaternion.setFromUnitVectors(up,poleAxis);flag.rotateY(-1.16);
      const unfurl=.28+.72*lift;cloth.scale.x=unfurl;cloth.position.x=.47*unfurl;
      const vertices=silk.attributes.position;
      for(let i=0;i<vertices.count;i++){
        const x=clothRest[i*3],y=clothRest[i*3+1],edge=x/.94+.5;
        const snap=smooth(localTime-edge*.19,2.34,2.88)*(1-smooth(localTime-edge*.19,3.04,3.71));
        const ripple=Math.sin(t*7-edge*8+y*3)+.84*snap*Math.sin(localTime*13-edge*5.8);
        vertices.setXYZ(i,x-edge*edge*.045*(1+Math.cos(t*5)),y-edge*edge*(.17-.20*strike)+edge*.036*ripple,
          edge*(.074+.18*strike)*ripple+edge*edge*.20*strike);
      }
      vertices.needsUpdate=true;silk.computeVertexNormals();
    }
    const greeting={x:-1.90,z:.38},coDriverMark={x:-.95,z:-.68};
    let walking=null,driverPath=null;
    const carLeft=1.05-Math.abs(nose)-.25;
    function walkToDriverDoor(actor,t,depart,board){
      if(!driverPath){
        const sideZ=partyCarZ+front,corner=Math.min(greeting.x,carLeft-.26);
        driverPath=new THREE.CatmullRomCurve3([
          v(greeting.x,0,greeting.z),v(corner,0,sideZ-.28),
          v(corner+.33,0,sideZ+.10),v(1.05+doorX,0,sideZ)
        ]);
      }
      const q=THREE.MathUtils.clamp((t-depart)/(board-depart),0,1),ramp=.12,steady=1-ramp;
      const fraction=q<ramp?q*q/(2*ramp*steady):q>1-ramp?1-(1-q)**2/(2*ramp*steady):(q-ramp/2)/steady;
      const pos=driverPath.getPointAt(fraction,local),direction=driverPath.getTangentAt(fraction,look);
      const distance=driverPath.getLength(),pace=distance/(board-depart)*Math.min(1,q/ramp,(1-q)/ramp)/steady;
      samplePerson(actor,t,pos.x,0,pos.z,Math.atan2(direction.x,direction.z),distance*fraction,pace);
    }
    function approach(input,dt,time){
      if(!person)return null;
      const magnitude=Math.hypot(input.x,input.z);
      if(!walking && magnitude<.18)return null;
      if(!walking)walking={x:driver.root.position.x,z:driver.root.position.z,yaw:driver.root.rotation.y,distance:0,pace:0,vx:0,vz:0,idle:0,age:time,eyeX:driver.root.position.x,eyeZ:driver.root.position.z};
      const state=walking;
      let dx=input.x,dz=input.z,pace=input.run?3.4:1.75;
      state.age+=dt;state.idle=magnitude>.18?0:state.idle+dt;
      if(state.idle>1.65){
        dx=greeting.x-state.x;dz=greeting.z-state.z;
        if(state.x>carLeft-.12){
          if(state.z<partyCarZ-front+.14){dx=carLeft-.25-state.x;dz=Math.min(0,partyCarZ-front-.12-state.z);}
          else if(state.z>partyCarZ+front-.14){dx=carLeft-.25-state.x;dz=Math.max(0,partyCarZ+front+.12-state.z);}
          else{dx=0;dz=1;}
        }
      }
      const length=Math.hypot(dx,dz);
      const speed=length>.12?pace*(state.idle>1.65?Math.min(1,length/.68):Math.min(1,length)):0;
      const ease=1-Math.exp(-(speed?7.2:11)*dt);
      state.vx=lerp(state.vx,length?dx/length*speed:0,ease);
      state.vz=lerp(state.vz,length?dz/length*speed:0,ease);
      state.pace=0;
      if(Math.hypot(state.vx,state.vz)>.022 && dt>0){
        const x=THREE.MathUtils.clamp(state.x+state.vx*dt,-5.55,5.7);
        const z=THREE.MathUtils.clamp(state.z+state.vz*dt,-1.25,6.3);
        // Keep the walker outside the parked hatch and its open-door area.
        const insideCar=(x,z)=>Math.abs(x-1.05)<Math.abs(nose)+.25 && Math.abs(z-partyCarZ)<front-.14;
        const nx=insideCar(x,state.z)?state.x:x,nz=insideCar(nx,z)?state.z:z;
        const stride=Math.hypot(nx-state.x,nz-state.z);
        state.pace=stride/dt;state.distance+=stride;state.x=nx;state.z=nz;
        const desired=Math.atan2(state.vx,state.vz);
        state.yaw+=Math.atan2(Math.sin(desired-state.yaw),Math.cos(desired-state.yaw))*(1-Math.exp(-11*dt));
      }
      const follow=1-Math.exp(-7.6*dt);
      state.eyeX=lerp(state.eyeX,state.x,follow);state.eyeZ=lerp(state.eyeZ,state.z,follow);
      const separation=Math.hypot(state.x-coDriverMark.x,state.z-coDriverMark.z);
      if(separation<1.36 || state.idle>1.65 && Math.hypot(state.x-greeting.x,state.z-greeting.z)<.20){
        greeting.x=state.x;greeting.z=state.z;walking=null;return "arrived";
      }
      if(state.idle>8 || state.idle>2.0 && !state.pace){walking=null;return "arrived";}
      return "walking";
    }
    function samplePerson(actor,t,x,y,z,yaw,dist,pace,gesture={}){
      actor.root.visible=true;actor.root.position.set(x,y,z);actor.root.rotation.y=yaw;actor.pose(t,dist,pace,gesture);
    }
    function walk(actor,t,from,to,u,duration,gesture={}){
      const q=THREE.MathUtils.clamp(u,0,1),d=Math.hypot(to[0]-from[0],to[1]-from[1]);
      const ramp=.13,den=1-ramp;
      const fraction=q<ramp?q*q/(2*ramp*den):q>1-ramp?1-(1-q)**2/(2*ramp*den):(q-ramp/2)/den;
      const pace=d/duration*Math.min(1,q/ramp,(1-q)/ramp)/den;
      samplePerson(actor,t,lerp(from[0],to[0],fraction),0,lerp(from[1],to[1],fraction),Math.atan2(to[0]-from[0],to[1]-from[1]),d*fraction,pace,gesture);
    }
    function crowd(t,finish,grid){
      const dj=actors.at(-1),bpm=t*Math.PI*116/60;
      samplePerson(dj,t,boothX+.056*Math.sin(bpm),0,boothZ-.40,.04,0,0,{dance:.40,beat:bpm,look:.24*Math.sin(t*1.87)});
      const scratch=.52+.40*Math.sin(bpm*1.5),cue=smooth(t,1.06,1.36)*(1-smooth(t,1.83,2.22));
      look.set(boothX-.47+.13*Math.sin(scratch*3.3),1.18,boothZ-.11*Math.cos(scratch*3.3));
      dj.reachFor("R",look);dj.grasp("R",.24);
      for(const [i,knob] of knobs.entries())knob.position.z=boothZ-.025+.074*Math.sin(bpm*.14+i)-.08*cue;
      look.copy(knobs[1].position);look.y+=.035;dj.reachFor("L",look);
      for(const [i,m] of meters.entries())m.visible=i%6 < 3.8+1.8*Math.sin(bpm*2+(i<6?0:.72));
      dj.bones.Bip01Head.getWorldPosition(headphones.position);headphones.position.y+=.085;headphones.rotation.y=dj.root.rotation.y;
      discs.forEach((d,i)=>d.rotation.y=t*3.49+(i?0:.90*Math.sin(bpm*1.5)*cue));
      for(let i=2;i<actors.length-1;i++){
        const [x,z,facing,action]=places[i-2],actor=actors[i],phase=t+(i*1.831);
        const beat=t*(116/60)*Math.PI+(i%3)*.32;
        const excitement=finish?(won?1:.52)*smooth(t,3+i*.15,5+i*.15)*(1-smooth(t,8.55+i*.15,10.0+i*.12)):0;
        const sipping=action==="drink"?(i===4 && !finish?smooth(t,4.9,5.96)*(1-smooth(t,6.5,7.35)):.5-.5*Math.cos(phase*.95)):0;
        const groove=(action==="dance"?.86:.23)*(1-excitement);
        const shuffle=groove*.15*Math.sin(beat*.5+i);
        const approach=finish && i<5?smooth(t,3.13+i*.29,6.60+i*.15):0;
        const towardX=(.1-x)*.20,towardZ=(partyCarZ+.48-z)*.35;
        const walking=approach>.005 && approach<.995;
        const meters=Math.hypot(towardX,towardZ)*approach;
        const cheer=excitement*(.50+.48*(.5+.5*Math.sin(phase*2.1)));
        const sway=.055*groove*Math.cos(beat*2);
        samplePerson(actor,phase,x+shuffle+towardX*approach,-.025+Math.abs(sway)*.40,z+.05*groove*Math.sin(beat+i)+towardZ*approach,
          lerp(facing,Math.atan2(-x,partyCarZ-z),excitement)+groove*.14*Math.sin(beat*.5+i),meters,walking?.91:0,
          {dance:groove,drink:sipping*(1-excitement),cheer,look:.18*Math.sin(phase*.63),beat:beat+i*.18});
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
          const toast=finish?0:smooth(t,3.84,4.65)*(1-smooth(t,5.96,6.95));
          let tilt=-.07-sipping*.46;
          if(toast){
            const sign=i===4?-1:1,meet=smooth(t,4.73,5.34)*(1-smooth(t,5.39,5.90));
            look.set(4.125+sign*(.035+.18*(1-meet)),1.32+.079*meet,-2.30-sign*.018);
            actor.bones.Bip01RHand.getWorldPosition(joined).lerp(look,toast);actor.reachFor("R",joined);
            actor.grasp("R",.78*toast);
            look.set(i===4?4.57:3.68,1.54,i===4?-2.52:-2.10);actor.attend(look,.86*toast);
            actor.speak(null,0,.74*toast);tilt=lerp(tilt,sign*(.11+.06*meet),toast);
          }
          const hand=actor.bones.Bip01RHand;
          hand.getWorldPosition(cup.position);
          actor.bones.Bip01RFinger21.getWorldPosition(joined);
          cup.position.lerp(joined,.57);cup.position.y+=.021;cup.rotation.z=tilt;
          const ripple=toast?Math.sin((t-5.34)*31)*Math.exp(-Math.max(0,t-5.34)*7.0)*smooth(t,5.33,5.37):0;
          cup.userData.liquid.rotation.z=-tilt*.68+.083*ripple;
        }
      }
    }
    function atCar(t,which,out,open,cabinClock=0,launch=0,arrival=false){
      const actor=which?guest:driver,side=which?1:-1;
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
        const hand=which?"R":"L",grip=smooth(out,.48,.70)*(1-smooth(out,.92,1));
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
    let focusDistance=4;
    function cameraAt(x,y,z,tx,ty,tz,fov){
      focusDistance=Math.hypot(tx-x,ty-y,tz-z);
      camera.position.set(x,y,z);camera.lookAt(tx,ty,tz);camera.fov=fov;camera.updateProjectionMatrix();
    }
    function draw(kind,t,sequence=streetSequence(person),cue=null,reduced=false){
      cabin?.reset();
      const finish=kind==="finish",inHotel=finish && t>=13.0;
      const inside=inHotel && t>=18.90;
      party.visible=!inHotel;hotel.visible=inHotel;extraShadow.visible=!inHotel;
      car.visible=!inHotel;for(const c of cups)if(c)c.visible=!inHotel;
      phone.visible=false;headphones.visible=!inHotel;
      if(!inHotel){
        const clock=walking?walking.age:reduced?2.4:t;
        const sweep=clock*(116/60)*Math.PI/8;
        wash.target.position.set(-3.6+1.10*Math.sin(sweep),.78,-1.55+.57*Math.sin(sweep*2.0));
        barrel.lookAt(wash.target.position);wash.intensity=44+7*Math.cos(sweep*.50);
        crowd(walking?walking.age:reduced && !finish?2.4:t,finish,sequence.grid);
      }
      for(let i=2;i<actors.length;i++)actors[i].root.visible=!inHotel;
      guest.root.visible=!!person;driver.root.visible=true;
      flag.visible=!finish;routeCard.visible=false;
      if(!finish){
        const {depart,board,grid,drop}=sequence;
        const startX=-2.93,startZ=2.84,stopX=greeting.x,stopZ=greeting.z,guestX=coDriverMark.x,guestZ=coDriverMark.z;
        const approach=smooth(t,3.85,7.10),turn=smooth(t,4.5,7.23);
        const driverYaw=Math.atan2(guestX-stopX,guestZ-stopZ);
        const guestYaw=Math.atan2(stopX-guestX,stopZ-guestZ);
        const cuePhase=cue?smooth(t,cue.start,cue.end):0;
        const acknowledgement=Math.sin(Math.PI*smooth(cuePhase,.60,.94));
        const seatTime=THREE.MathUtils.clamp((t-board)/1.92,0,1);
        const boarding=doors?seatAt("seat",seatTime):smooth(seatTime,0,1);
        const open=smooth(t,board-.78,board+.05)*(1-smooth(t,board+1.75,grid-.06));
        const launch=Math.max(0,t-drop),travel=4.55*launch*launch;
        positionCar(1.05-travel,partyCarZ);
        car.rotateX(.024*smooth(launch,0,.21)*(1-smooth(launch,.40,1.03)));
        for(const wheel of car.userData.wheels??[])if(wheel.spin)wheel.spin.rotation.x=-travel/.33;
        if(rival){
          const stageIn=smooth(t,depart-.30,grid-.16);
          const rivalTravel=4.1*Math.max(0,launch-.07)**2,x=10.9-9.35*stageIn-rivalTravel;
          rival.position.set(x,rivalRest,4.05+.72*(1-stageIn));
          rival.rotation.y=Math.PI/2-.085*Math.sin(stageIn*Math.PI);
          rivalShadow.position.set(x,.009,rival.position.z);
          for(const wheel of rival.userData.wheels??[])if(wheel.spin)wheel.spin.rotation.x=-stageIn*26-rivalTravel/.34;
        }
        doors?.open(open,open);
        if(t<depart){
          walk(driver,t,[startX,startZ],[stopX,stopZ],(t-3.85)/3.25,3.25,{look:.11*turn});
          driver.root.rotation.y=lerp(Math.atan2(stopX-startX,stopZ-startZ),driverYaw,approach);
          if(t>=7.10){
            const speaking=cue?.speaker==="Driver";
            samplePerson(driver,t,stopX,0,stopZ,driverYaw,0,0,{talk:speaking?.54:.06,
              look:speaking?.04:.09*Math.sin(t*1.4),nod:cue && person && cue.speaker===person.name ? .12*acknowledgement : 0,mouth:speaking?mouthAt(cue.id,t-cue.start):0});
            const line=sequence.lines.find(l=>l.speaker==="Driver" && t>=l.start-.26 && t<l.end+.16);
            converse(driver,t,line,0);
          }
          if(person){
            const speaking=!!cue && cue.speaker===person.name, hello=cue?.id.endsWith("-intro");
            samplePerson(guest,t,guestX,0,guestZ,lerp(-.13,guestYaw,turn),0,0,
              {look:turn*.06*Math.sin(t*1.52),nod:cue?.id==="driver-invite" ? .13*acknowledgement : 0,talk:speaking?.52:.08,mouth:speaking?mouthAt(cue.id,t-cue.start):0});
            if(t>=7.10){
              const line=sequence.lines.find(l=>l.speaker===person.name && t>=l.start-.26 && t<l.end+.16);
              converse(guest,t,line,1);
            }
            if(cue?.id.endsWith("-yard-brief") && propKind!=="mira" && propKind!=="hana"){
              const point=Math.sin(Math.PI*smooth(cuePhase,.10,.80));
              look.set(.24+.17*point,1.02+.27*point,.22+.24*point);
              guest.reachFor("L",guest.root.localToWorld(look));
            }
            const joining=cue?.id.endsWith("-ride"),gesture=hello || joining?Math.sin(Math.PI*smooth(t,cue.start,cue.end)):0;
            const hasMap=propKind==="mira" || propKind==="hana",showMap=hasMap && cue?.id.endsWith("-yard-brief")?Math.sin(Math.PI*cuePhase):0;
            const fold=hasMap?smooth(t,depart-2.48,depart-1.36):0,stow=smooth(t,depart-.99,depart-.17);
            if(foldedMap){
              const pos=foldedMap.attributes.position,angle=fold*2.90;
              for(let i=0;i<pos.count;i++){
                const x=mapRest[3*i],z=mapRest[3*i+2];
                if(x>0)pos.setXYZ(i,x*Math.cos(angle),mapRest[3*i+1],z+x*Math.sin(angle));
              }
              pos.needsUpdate=true;foldedMap.computeVertexNormals();
            }
            look.set(-.22+.075*showMap,1.03+.20*gesture+.30*showMap+.17*fold,.28+.05*gesture+.10*showMap);
            if(hasMap){look.x+=.115*showMap;look.lerp(local.set(-.18,.99,.095),stow);}
            guest.reachFor("R",guest.root.localToWorld(look));guest.grasp("R",.50);
            guest.bones.Bip01RFinger11.getWorldPosition(routeCard.position);
            guest.bones.Bip01RFinger02.getWorldPosition(local);routeCard.position.lerp(local,.42);
            routeCard.rotation.set(0,guest.root.rotation.y+.28,0);routeCard.rotateX(-.24-.18*showMap);routeCard.rotateZ(-.10+.19*gesture);
            const crease=hasMap?smooth(t,depart-2.74,depart-2.30)*(1-smooth(t,depart-1.38,depart-.83)):0;
            if(showMap>.02 || crease>.01){
              const weight=Math.max(crease,smooth(showMap,.02,.48));
              let x=.105,y=.045,z=.018;
              if(crease){x=.11*Math.cos(fold*2.9);z+=.11*Math.sin(fold*2.9);}
              else{
                const trace=smooth(cuePhase,.15,.73);
                x=lerp(print.from[0],print.turn[0],trace)*.245;
                y=lerp(print.from[1],print.turn[1],trace)*.168;
              }
              handout.localToWorld(look.set(x,y,z));
              handout.localToWorld(joined.set(x+.043,y+.058,z+.066));
              guest.bones.Bip01LHand.getWorldPosition(local);
              const reach=local.distanceTo(guest.bones.Bip01LFinger12.getWorldPosition(grip))+.017;
              joined.sub(look).setLength(reach).add(look);
              local.lerp(joined,weight);
              guest.reachFor("L",local);guest.pointAt("L",look,weight);guest.grasp("L",crease?.64:.71*showMap,!crease);
            }
            routeCard.visible=!(hasMap && stow>.95);
            if(t>5.0){
              guest.bones.Bip01LEye.getWorldPosition(look);
              look.lerp(routeCard.position,showMap*.83);driver.attend(look,.83*turn);
              driver.bones.Bip01REye.getWorldPosition(look);
              look.lerp(routeCard.position,showMap*.68);guest.attend(look,.82*turn);
              const smile=(cue?.id==="driver-invite" || joining)?Math.sin(cuePhase*Math.PI)*.65:.12;
              guest.speak(speaking?cue.id:null,speaking?t-cue.start:0,smile);
              if(cue?.speaker==="Driver")driver.speak(cue.id,t-cue.start,.21);
            }
          }
        }else if(t<board){
          const carX=1.05+doorX;
          walkToDriverDoor(driver,t,depart,board);
          if(person)walk(guest,t,[guestX,guestZ],[carX,partyCarZ-front],(t-depart-.24)/(board-depart-.24),board-depart-.24);
        }else{
          atCar(t,0,1-boarding,open,t-grid,launch);
          if(person)atCar(t,1,1-boarding,open,t-grid,launch);
        }
        if(biker)biker.visible=boarding>.87;if(pillion)pillion.visible=boarding>.87;
        waveFlag(t,sequence);
        if(t<1.13){
          const u=reduced?.52:smooth(t,0,1.13);
          cameraAt(-6.73+1.26*u,1.02+.48*u,4.82-.57*u,-1.17-.65*u,1.12,-2.44,51-3*u);
        }else if(t<2.02){
          const u=reduced?.45:smooth(t,1.13,2.02);
          cameraAt(boothX-.71+.22*u,1.57+.15*u,boothZ+.73-.18*u,boothX-.12,1.17,boothZ-.06,45);
        }else if(t<3.92){
          const u=reduced?.52:smooth(t,2.02,3.92);
          const a=actors[2].root.position,b=actors[3].root.position,x=(a.x+b.x)*.5,z=(a.z+b.z)*.5;
          cameraAt(x-2.16+.67*u,.98+.49*u,z+1.93+.37*u,x,1.05+.18*u,z,45);
        }else if(t<7.35){
          const u=reduced?.50:approach,p=driver.root.position;
          cameraAt(p.x-.52-.18*u,1.49+.16*u,p.z+1.64+.30*u,lerp(p.x,guestX,.71),1.33,lerp(p.z,guestZ,.71),47);
        }else if(t<depart && person){
          // Keep both shoulder cameras on the same side when the player chooses an approach.
          // Hold on the last speaker through a pause until the other person answers.
          const shotLine=cue??sequence.lines.findLast(line=>line.start<=t);
          const ux=Math.sin(guestYaw),uz=Math.cos(guestYaw),sx=uz,sz=-ux;
          const mx=(stopX+guestX)*.5,mz=(stopZ+guestZ)*.5;
          const explained=shotLine?.id.endsWith("-yard-brief")?t-shotLine.start:0;
          if((propKind==="mira" || propKind==="hana") && explained>.82 && explained<2.32){
            const a=smooth(explained,.82,2.32),card=handout.getWorldPosition(local);
            cameraAt(card.x+.40*ux-.32*sx,card.y+.54,card.z+.40*uz-.32*sz,card.x,card.y+.015,card.z,35+3*a);
          }else if(shotLine?.id.endsWith("-yard-ride") || shotLine?.id.endsWith("-yard-intro") && t-shotLine.start<.85){
            cameraAt(mx+2.72*sx,1.54,mz+2.72*sz,mx,1.33,mz,43);
          }else if(shotLine?.speaker==="Driver"){
            cameraAt(stopX-1.72*ux+.87*sx,1.63,stopZ-1.72*uz+.87*sz,stopX,1.49,stopZ,33);
          }else{
            const drift=reduced?0:.11*smooth(t,7.35,depart);
            cameraAt(guestX+1.72*ux+(.87+drift)*sx,1.61,guestZ+1.72*uz+(.87+drift)*sz,guestX,1.47,guestZ,32);
          }
        }else if(t<board-.3){
          const u=smooth(t,depart,board);
          cameraAt(-3.73+.71*u,1.50,4.50-.43*u,-.60+1.07*u,1.12,.48+.43*u,46);
        }else if(t<grid){
          const u=smooth(t,board,grid);
          cameraAt(-2.31+.29*u,1.36,4.01-.22*u,1.05+.12*u,1.03,partyCarZ,43);
        }else if(t<grid+1.25){
          const u=reduced?0:smooth(t,grid,grid+1.25);
          cameraAt(-1.34-.14*u,1.54,3.12,-3.56,1.49,2.42,42);
        }else if(t<drop+.12 || reduced){
          const u=reduced?0:smooth(t,grid+1.25,drop);
          cameraAt(-8.72+.19*u,1.33+.07*u,3.69-.16*u,-.45,1.17,2.38,44);
        }else{
          const speed=smooth(launch,.12,1.06);
          const pass=smooth(launch,.52,1.58);
          cameraAt(-3.38-.95*speed,.44+.36*pass,-1.64-.40*pass,
            1.05-travel-.61+1.35*pass,.54+.13*pass,partyCarZ,49+5*speed);
        }
      }else if(!inHotel){
        const arrive=smooth(t,0,3.05),x=lerp(5.8,.15,arrive);
        positionCar(x,partyCarZ);
        for(const w of car.userData.wheels??[])if(w.spin)w.spin.rotation.x=-arrive*17;
        const left=smooth(t,2.85,3.72)*(1-smooth(t,5.41,6.64));
        const right=smooth(t,3.18,4.09)*(1-smooth(t,5.89,7.22));
        doors?.open(left,right);
        const d=smooth(t,3.28,5.42),g=smooth(t,3.70,5.94);
        atCar(t,0,d,left,t,0,true);if(person)atCar(t,1,g,right,t,0,true);
        if(biker)biker.visible=d<.24;if(pillion)pillion.visible=g<.22;
        if(t>5.42){
          walk(driver,t,[.15+doorX,partyCarZ+front],[-1.03,2.55],(t-5.42)/1.75,1.75);
          if(t>=7.17){
            const u=t-7.17,show=smooth(u,0,.57)*(1-smooth(u,2.10,3.18));
            samplePerson(driver,t,-1.03,0,2.55,-2.53+.76*smooth(u,2.45,3.94),0,0,
              {cheer:show*.62,talk:.53,look:.36*Math.sin(u*1.4)});
            if(show>.02){
              // A tap to the chest, then a one-handed salute to the people by the kerb.
              const salute=smooth(u,.48,1.21);
              look.set(-.13-.29*salute,1.38+.40*salute,.20+.09*Math.sin(u*3.7));
              driver.reachFor("R",driver.root.localToWorld(look));
            }
          }
        }
        if(person && t>5.94){
          if(t<7.98)walk(guest,t,[.15+doorX,partyCarZ-front],[walkAround,partyCarZ-front-.10],(t-5.94)/2.04,2.04);
          else if(t<9.73)walk(guest,t,[walkAround,partyCarZ-front-.10],[walkAround,2.13],(t-7.98)/1.75,1.75);
          else if(t<10.25)walk(guest,t,[walkAround,2.13],[-2.17,2.37],(t-9.73)/.52,.52);
          else{
            samplePerson(guest,t,-2.17,0,2.37,1.41,0,0,{talk:.60,look:-.12+.10*Math.sin(t*2.5),mouth:mouthAt(person.id+"-hotel",t-10.19)});
            const gesture=smooth(t,10.26,10.93)*(1-smooth(t,11.64,12.83));
            look.set(.30+.17*gesture,1.07+.24*gesture,.25);
            guest.reachFor("L",guest.root.localToWorld(look));
          }
        }
        if(person && t>=10.25){
          guest.speak(person.id+"-hotel",t-10.19,.58);
          driver.bones.Bip01REye.getWorldPosition(look);guest.attend(look,.72);
          guest.bones.Bip01LEye.getWorldPosition(look);driver.attend(look,.58);
        }
        if(won)ending.highFive(t,walk);
        if(t<3.05){cameraAt(-3.78+t*.26,.87,6.35-t*.23,x+.24,.76,partyCarZ,43);}
        else if(t<6.58){const u=(t-3.05)/3.53;cameraAt(-2.42+u*.5,1.12+u*.22,4.9-.39*u,-.16,1.04,1.93,47);}
        else if(t<8.64){
          const u=smooth(t,6.58,8.64);
          cameraAt(-2.26+.83*u,1.31+.18*u,6.35-.42*u,-1.39,1.36+.12*Math.sin(u*Math.PI),3.16,42);
        }
        else if(t<10.26){const u=(t-8.94)/1.32;cameraAt(-1.81+u*.22,1.64,3.49-u*.16,-2.82,1.24,-.78,51);}
        else{const u=(t-10.26)/2.74;cameraAt(-.56-.22*u,1.65,4.72-.39*u,person?-2.17:-1.03,1.44,person?2.37:2.55,37);}
      }else{
        if(person)ending.linkedWalk(Math.min(t,21.2));
        else{
          const distance=(Math.min(t,21.2)-13)*1.30;
          samplePerson(driver,t,.22,0,.38-distance,Math.PI,distance,1.30);
        }
        if(t<15.40 && person){
          guest.bones.Bip01LEye.getWorldPosition(look);driver.attend(look,.55);
          driver.bones.Bip01REye.getWorldPosition(look);guest.attend(look,.52);
          driver.speak("hotel-driver",t-13.31,.53);guest.speak(null,0,.58);
        }
        entrance?.update(driver,person?guest:null);
        const p=driver.root.position,midX=person?(p.x+guest.root.position.x)*.5:p.x;
        if(t<15.55){
          const f=smooth(t,13,15.55);
          cameraAt(midX-2.6+.48*f,1.40+.15*f,p.z-2.43,midX,1.30,p.z-.05,42);
        }else if(t<18.90){
          const f=smooth(t,15.55,18.90);
          cameraAt(midX+1.50-.63*f,1.53,p.z+2.54,midX,1.31,p.z-1.03,46);
        }else{
          const f=smooth(t,18.90,21.2);
          cameraAt(-2.42+.46*f,1.46,p.z-3.39-.35*f,midX,1.27,p.z-.22,44);
        }
        desk(t,driver,person?guest:null,cameraAt,camera.aspect<1);
      }
      if(!finish && camera.aspect<1){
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
        }else if(t<sequence.grid){
          cameraAt(-2.78,1.47,4.69,.38,1.02,1.58,54);
        }else if(t<sequence.grid+1.25){
          cameraAt(-1.48,1.52,3.13,-3.57,1.41,2.44,46);
        }else{
          cameraAt(-8.42,1.52,3.56,-1.83,1.22,2.29,60);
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
        const w=walking;
        samplePerson(driver,w.age,w.x,0,w.z,w.yaw,w.distance,w.pace,{hurry:w.pace>2?1:0});
        routeCard.visible=false;
        const facing=Math.atan2(w.x-coDriverMark.x,w.z-coDriverMark.z);
        samplePerson(guest,w.age,coDriverMark.x,0,coDriverMark.z,facing,0,0,{look:.05*Math.sin(w.age*.8)});
        const travel=reduced?0:Math.sin(w.distance*6.7)*Math.min(.021,w.pace*.009);
        driver.bones.Bip01LEye.getWorldPosition(look);guest.attend(look,.47);
        cameraAt(w.eyeX+.30,1.70+travel,w.eyeZ+2.59,w.x+.10+w.vx*.12,1.21,w.z-1.06+w.vz*.11,camera.aspect<1?60:49);
      }
      for(const [i,actor] of actors.entries()){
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
      if(!inHotel)water.draw(t,{opening:!finish,launch:finish?0:Math.max(0,t-sequence.drop),arrival:finish?t:0,
        mirrorVisible:finish?t<1.91 || t>3.05 && t<10.26:t<1.14 || t>=2.02 && t<7.35 || t>sequence.grid+1.25,
        reduced,height:renderer.domElement.height});
      if(lens){
        const fStop=walking?3.4:inHotel?8:finish?7:t<3.92?8:t>=sequence.depart?5:11.0;
        lens.render(scene,camera,focusDistance,fStop);
      }else renderer.render(scene,camera);
    }
    function resize(w,h){
      // Preserve the horizontal composition on wide displays. Portrait cameras follow the active pair.
      if(w>h){w=Math.min(w,h*16/9);h=w*9/16;}
      else h=Math.min(h,w*1.90);
      const scale=Math.min(1,(compact?840:1440)/w,Math.sqrt((compact?330000:960000)/(w*h)));
      renderer.setSize(Math.max(1,Math.round(w*scale)),Math.max(1,Math.round(h*scale)),false);
      camera.aspect=w/h;camera.updateProjectionMatrix();
    }
    return {draw,resize,approach,dispose,get walkPace(){return walking?.pace??0;}};
  }catch(error){dispose();throw error;}
}
