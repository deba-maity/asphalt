import {holdDrink} from "./drink-performance.js";
import {shoeSounds} from "./footsteps.js";
import * as THREE from "three";
import { createVehicle, disposeVehicle, alignVehicleToSurface, loadVehicleDetail } from "./vehicle.js";
import { vehicles } from "./data.js";
import {loadStreetPerformances} from "./dance-duet.js";
import {conversationPerformance} from "./street-performances.js";
import { getawayPerformer,mouthAt } from "./getaway-cast.js";
import {printRouteNotes} from "./route-notes.js";
import { pixelRatioFor } from "./timing.js";
import {sceneBuildTurns,warmDraws} from "./course-warmup.js";
import {stagedPhoto} from "./film-photo.js";
import {consolidateRigidPieces} from "./rendering.js";

export const stops = [
  {id:"mira", x:-3.8, z:1.48, facing:-2.83},
  {id:"vega", x:-8.3, z:-3.7, facing:-1.5},
  {id:"hana", x:.6, z:-4.6, facing:3.0},
  {id:"sable", x:5.3, z:2.3, facing:1.2},
  {id:"jules", x:8.55, z:-4.36, facing:-2.92},
  {id:"noor", x:-8.3, z:5.6, facing:-1.0},
];
const V = (x=0,y=0,z=0) => new THREE.Vector3(x,y,z);
const front = new URL("./cinematic/yard-front.webp", import.meta.url).href;
const road = new URL("./architecture/asphalt.webp", import.meta.url).href;
const brick = new URL("./architecture/party-wall.webp", import.meta.url).href;
const smooth = THREE.MathUtils.smoothstep;


export function createYard(game, host, map) {
  const shoes=shoeSounds();
  game.prepareRenderer();
  const renderer=game.renderer, canvas=renderer.domElement;
  const exposure=renderer.toneMappingExposure, shadows=renderer.shadowMap.enabled;
  canvas.className="yard-canvas"; host.append(canvas);
  renderer.toneMappingExposure=1.14; renderer.shadowMap.enabled=false;
  const scene=new THREE.Scene(), camera=new THREE.PerspectiveCamera(46,1,.07,100);
  scene.background=new THREE.Color(0x68768a);scene.fog=new THREE.FogExp2(0x526278,.014);
  scene.environment=game.environment;scene.environmentIntensity=.95;
  let closed=false,warm;
  const buildTurn=sceneBuildTurns(()=>closed);
  const pending=[game.studioLighting().then(env=>{if(!closed && env)scene.environment=env;})];
  scene.add(new THREE.HemisphereLight(0xd9e8ff,0x625642,1.2));
  for(const [color,intensity,x,y,z] of [[0xffc995,2.2,-8,9,-5],[0xa1c6ee,1.15,7,8,9]]){
    const light=new THREE.DirectionalLight(color,intensity);light.position.set(x,y,z);scene.add(light);
  }
  const geometries=new Set(), materials=new Set(), textures=new Set(), actors=new Map(), cars=[];
  const obstacles=[],tyrePiles=[];
  function mesh(geom,mat,x,y,z,sharedGeometry=false){
    if(!sharedGeometry)geometries.add(geom);
    materials.add(mat);
    const obj=new THREE.Mesh(geom,mat);obj.position.set(x,y,z);scene.add(obj);return obj;
  }
  function load(url){
    const tex=stagedPhoto(url,pending);textures.add(tex);return tex;
  }
  const standard=(color,extra={})=>new THREE.MeshStandardMaterial({color,roughness:.72,...extra});
  const groundMap=load(road);groundMap.wrapS=groundMap.wrapT=THREE.RepeatWrapping;groundMap.repeat.set(18,15);
  mesh(new THREE.PlaneGeometry(86,76),standard(0x777a80,{map:groundMap,roughness:.63}),0,-.015,0).rotation.x=-Math.PI/2;
  const facade=load(front);facade.repeat.y=.72;facade.offset.y=.28;
  mesh(new THREE.PlaneGeometry(39,9.35),new THREE.MeshBasicMaterial({map:facade,toneMapped:false}),0,4.66,-8.3);
  const sideMap=load(brick);sideMap.wrapS=sideMap.wrapT=THREE.RepeatWrapping;sideMap.repeat.set(4,1);
  const wall=standard(0xb3a79c,{map:sideMap});
  for(const x of [-17.8,17.8]) mesh(new THREE.BoxGeometry(1,5.2,35),wall,x,2.58,4);
  mesh(new THREE.BoxGeometry(38,4.0,1),wall,0,1.98,18.2);
  const rubber=standard(0x232527), enamel=standard(0x39504e), steel=standard(0x8c9290,{metalness:.5});
  const timber=standard(0x78553a), cream=standard(0xc1af87), white=standard(0xe5dbc7);
  const cube=new THREE.BoxGeometry(1,1,1);
  function box(x,y,z,w,h,d,m){const item=mesh(cube,m,x,y,z);item.scale.set(w,h,d);return item;}
  function block(x,z,w,d,yaw=0){
    const box={x,z,w:w/2+.30,d:d/2+.30,c:Math.cos(yaw),s:Math.sin(yaw)};
    obstacles.push(box);return box;
  }
  function fitParkedVehicle(box,car){
    const points=car.userData.footprint.points,x=points.map(p=>p.x),z=points.map(p=>p.z);
    const left=Math.min(...x),right=Math.max(...x),front=Math.min(...z),tail=Math.max(...z);
    const u=(right+left)*.5,v=(front+tail)*.5;
    box.x=car.position.x+u*box.c+v*box.s;box.z=car.position.z-u*box.s+v*box.c;
    box.w=(right-left)*.5+.30;box.d=(tail-front)*.5+.30;
  }
  function table(x,z,w,d){
    box(x,.94,z,w,.09,d,timber);
    for(const sx of [-1,1])for(const sz of [-1,1])box(x+sx*(w*.5-.08),.45,z+sz*(d*.5-.07),.06,.91,.06,steel);
    block(x,z,w,d);
  }
  const {texture:notesMap}=printRouteNotes(map);textures.add(notesMap);
  const notes=new THREE.MeshStandardMaterial({map:notesMap,roughness:.95,side:THREE.DoubleSide});
  table(-4.1,.65,1.6,.73);mesh(new THREE.PlaneGeometry(.82,.61),notes,-4.07,.99,.67).rotation.x=-Math.PI/2;
  table(.5,-5.5,2.1,.62);mesh(new THREE.PlaneGeometry(1.74,1.16),notes,.5,1.47,-5.62).rotation.x=-.13;
  table(8.3,-5.25,2.8,.7);
  const paper=standard(0xbd946b,{roughness:.94}),lid=standard(0x343832,{roughness:.50});
  const cupWall=new THREE.CylinderGeometry(.045,.034,.112,28);
  const band=new THREE.CylinderGeometry(.043,.038,.055,28);
  const cap=new THREE.CylinderGeometry(.047,.049,.010,28),bead=new THREE.TorusGeometry(.044,.003,6,28);
  function paperCup(x,y,z){
    const cup=new THREE.Group();cup.name="Coffee cup";scene.add(cup);cup.position.set(x,y,z);
    cup.add(mesh(cupWall,white,0,0,0),mesh(band,paper,0,-.002,0),mesh(cap,lid,0,.061,0));
    const rim=mesh(bead,lid,0,.068,0);rim.rotation.x=Math.PI/2;cup.add(rim);
    return cup;
  }
  for(let i=0;i<5;i++)paperCup(7.53+i*.21,.985+.056,-5.23+.037*Math.sin(i*1.9));
  box(-7.48,.49,-5.0,.88,.94,.51,enamel);block(-7.48,-5,.9,.55);
  for(let i=0;i<4;i++)box(-7.48,.32+i*.16,-4.735,.68,.025,.025,steel);
  const tyre=new THREE.TorusGeometry(.28,.105,10,26);
  for(const [x,z] of [[4.5,.2],[-12.3,-3.2]]){
    for(let i=0;i<3;i++)mesh(tyre,rubber,x,.10+i*.19,z).rotation.x=Math.PI/2;
    tyrePiles.push({x,z,radius:.28+.105+.28});
  }
  // Small, movable objects give the cast something physical to do at rest.
  const coffee=paperCup(0,0,0);coffee.name="Jules's coffee";
  const stopwatch=new THREE.Group(),wrench=new THREE.Group();scene.add(stopwatch,wrench);
  const dial=mesh(new THREE.CylinderGeometry(.044,.044,.021,24),enamel,0,0,0);
  dial.rotation.x=Math.PI/2;stopwatch.add(dial,box(0,.049,0,.018,.016,.012,steel));
  const face=mesh(new THREE.CircleGeometry(.035,24),cream,0,0,.011);
  const needle=box(.005,.012,.012,.003,.022,.002,rubber);needle.rotation.z=-.43;
  stopwatch.add(face,needle);
  const jaw=mesh(new THREE.TorusGeometry(.030,.009,8,18,Math.PI*1.52),steel,0,.090,0);
  jaw.rotation.z=Math.PI*.73;wrench.add(jaw,box(0,0,0,.018,.15,.011,steel));
  wrench.add(mesh(new THREE.TorusGeometry(.018,.006,7,14),steel,0,-.086,0));
  for(const item of [stopwatch,coffee,wrench])item.visible=false;
  const ochre=standard(0xc09a52),blue=standard(0x31546a);
  for(const [x,z] of [[-7.52,-4.98],[-7.31,-5.04]]){
    mesh(new THREE.CylinderGeometry(.074,.074,.18,12),blue,x,1.05,z);
    box(x,1.15,z,.06,.035,.06,steel);
  }
  const pencil=box(-4.13,1.009,.78,.014,.014,.22,ochre);pencil.rotation.y=-.33;
  const bench=box(-10.7,.47,6.45,.74,.08,.42,timber);
  for(const offset of [-.29,.29])box(bench.position.x+offset,.22,6.45,.075,.44,.34,steel);
  block(-10.7,6.45,.74,.42);
  const shadow=document.createElement("canvas");shadow.width=shadow.height=64;
  const c=shadow.getContext("2d"),g=c.createRadialGradient(32,32,2,32,32,32);g.addColorStop(0,"#fffffff0");g.addColorStop(.55,"#ffffff80");g.addColorStop(1,"#fff0");c.fillStyle=g;c.fillRect(0,0,64,64);
  const sm=new THREE.CanvasTexture(shadow);textures.add(sm);
  const shade=new THREE.MeshBasicMaterial({map:sm,color:0x170e0e,transparent:true,depthWrite:false});
  function shadowAt(x,z,w,d){const item=mesh(new THREE.PlaneGeometry(w,d),shade,x,.006,z);item.rotation.x=-Math.PI/2;return item;}
  for(const [id,color,x,z,yaw] of [["street-sedan","#874d51",-6.1,.9,.08],["city-hatch","#52766c",-10.2,-3.2,-.22],["car2","#ada697",7.4,2.2,.18],["city-hatch","#48607c",12.5,6.6,-.1]]){
    const spec=vehicles.find(v=>v.id===id),space=block(x,z,2.2,4.7,yaw);
    pending.push(loadVehicleDetail(spec)?.then(async()=>{
      if(!await buildTurn())return;
      const car=createVehicle(spec,color);
      car.position.set(x,0,z);car.rotation.y=yaw;alignVehicleToSurface(car);fitParkedVehicle(space,car);cars.push(car);scene.add(car);
    }));
    shadowAt(x,z,3.5,5.8);
    for(const side of [-1,1])box(x+1.65*side,.003,z,.056,.007,5.55,cream);
  }
  const bike=vehicles.find(v=>v.id==="bike1"),bikeSpace=block(-10.1,5.65,1.05,2,.58);
  pending.push(loadVehicleDetail(bike)?.then(async()=>{
    if(!await buildTurn())return;
    const b=createVehicle(bike,"#556272");if(b.userData.rider)b.userData.rider.lod.visible=false;
    b.position.set(-10.1,0,5.65);b.rotation.y=.58;alignVehicleToSurface(b);fitParkedVehicle(bikeSpace,b);cars.push(b);scene.add(b);
  }));
  // Wall lamps and faint reflected pools set each work area apart.
  const bulb=new THREE.MeshBasicMaterial({color:0xffdaa3});
  const glow=new THREE.MeshBasicMaterial({map:sm,color:0xc99660,transparent:true,opacity:.20,depthWrite:false,blending:THREE.AdditiveBlending});
  for(const x of [-11,-3,.9,8.6]){
    box(x,3.21,-7.9,.65,.13,.22,steel);box(x,3.13,-7.85,.50,.035,.13,bulb);
    mesh(new THREE.PlaneGeometry(6.2,8),glow,x,.003,-5.8).rotation.x=-Math.PI/2;
  }
  const fixtures=new THREE.Group();
  for(const object of [...scene.children]){
    if((object.isMesh || object.isGroup) && object!==coffee && object!==wrench && object!==stopwatch)fixtures.add(object);
  }
  consolidateRigidPieces(fixtures);
  fixtures.traverse(object=>{
    object.updateMatrix();object.matrixAutoUpdate=false;
    if(object.geometry?.userData.disposeWithActor)geometries.add(object.geometry);
  });
  scene.add(fixtures);
  const player=V(0,0,6.3), eye=V(), focus=V(), temp=V(), aim=V();
  let heading=Math.PI,yaw=0,travel=0,driver=null,clock=0;
  const footShadow=shadowAt(player.x,player.z,.9,.57);
  let converse;
  pending.push(loadStreetPerformances(true).then(({talk})=>{if(!closed)converse=conversationPerformance(talk);}));
  function performer(id,x,z,angle) {
    const promise=getawayPerformer(id,false,buildTurn).then(actor=>{
      if(!actor)return;
      if(closed){actor.dispose();return;}
      actor.root.position.set(x,0,z);actor.root.rotation.y=angle;scene.add(actor.root);
      if(id==="driver")driver=actor;else actors.set(id,actor);
    }).catch(()=>{});
    pending.push(promise);
  }
  performer("driver",player.x,player.z,heading);
  for(const p of stops){performer(p.id,p.x,p.z,p.facing);shadowAt(p.x,p.z,.85,.56);}
  const inside=(x,z)=>x>=-13.4 && x<=13.6 && z>=-6.8 && z<=10.2 &&
    !obstacles.some(o=>Math.abs((x-o.x)*o.c-(z-o.z)*o.s)<o.w && Math.abs((x-o.x)*o.s+(z-o.z)*o.c)<o.d) &&
    !tyrePiles.some(p=>(x-p.x)**2+(z-p.z)**2<p.radius*p.radius) &&
    !stops.some(p=>(p.x-x)**2+(p.z-z)**2 < .19);
  function move(dx,dz,followMovement=true){
    const x=player.x,z=player.z;
    if(inside(x+dx,z))player.x+=dx;
    if(inside(player.x,z+dz))player.z+=dz;
    const distance=Math.hypot(player.x-x,player.z-z);
    if(distance>.0001){if(followMovement)heading=Math.atan2(player.x-x,player.z-z);travel+=distance;}
    return distance;
  }
  function clear(a,b){
    const dx=b[0]-a[0],dz=b[1]-a[1],length2=dx*dx+dz*dz;
    if(length2<1e-12)return inside(...b);
    const midX=(a[0]+b[0])*.5,midZ=(a[1]+b[1])*.5;
    // Test the segment in each parked vehicle or table's own axes. Sampling
    // every few centimetres missed corners of the tables beside the crew.
    for(const o of obstacles){
      const x=(midX-o.x)*o.c-(midZ-o.z)*o.s,z=(midX-o.x)*o.s+(midZ-o.z)*o.c;
      const vx=(dx*o.c-dz*o.s)*.5,vz=(dx*o.s+dz*o.c)*.5;
      if(Math.abs(x)>=o.w+Math.abs(vx) || Math.abs(z)>=o.d+Math.abs(vz))continue;
      if(Math.abs(x*vz-z*vx)<o.w*Math.abs(vz)+o.d*Math.abs(vx))return false;
    }
    function hitsDisc(p,radius2){
      const t=THREE.MathUtils.clamp(((p.x-a[0])*dx+(p.z-a[1])*dz)/length2,0,1);
      return (a[0]+t*dx-p.x)**2+(a[1]+t*dz-p.z)**2<radius2;
    }
    return !tyrePiles.some(p=>hitsDisc(p,p.radius*p.radius)) && !stops.some(p=>hitsDisc(p,.19));
  }
  function gridCell(point){
    const gx=Math.round(point[0]*2),gz=Math.round(point[1]*2);
    let candidate=null,distance=Infinity;
    for(const dx of [0,-1,1])for(const dz of [0,-1,1]){
      const cell=[(gx+dx)*.5,(gz+dz)*.5];
      const d=(cell[0]-point[0])**2+(cell[1]-point[1])**2;
      if(d<distance && inside(...cell) && clear(point,cell)){candidate=cell;distance=d;}
    }
    return candidate;
  }
  // A half-metre grid routes point-and-click walks around parked cars and work tables.
  function pathTo(x,z){
    if(!inside(x,z))return [];
    const from=[player.x,player.z],to=[x,z];
    if(clear(from,to))return [to];
    const first=gridCell(from),last=gridCell(to);
    if(!first || !last)return [];
    const key=p=>p[0]*2+","+p[1]*2;
    const start=key(first),end=key(last),parents=new Map([[start,null]]),queue=[start];
    for(let i=0;i<queue.length && !parents.has(end);i++){
      const a=queue[i],[gx,gz]=a.split(",").map(Number);
      for(const [dx,dz] of [[0,-1],[1,0],[-1,0],[0,1]]){
        const nx=gx+dx,nz=gz+dz,k=nx+","+nz;
        if(!parents.has(k) && inside(nx/2,nz/2) && clear([gx/2,gz/2],[nx/2,nz/2])){parents.set(k,a);queue.push(k);}
      }
    }
    if(!parents.has(end))return [];
    const path=[to];
    for(let k=end;k!==null;k=parents.get(k))path.push(k.split(",").map(v=>Number(v)/2));
    const marks=[from,...path.reverse()],corners=[from];
    for(let i=0;i<marks.length-1;){
      let next=marks.length-1;while(next>i+1 && !clear(marks[i],marks[next]))next--;
      corners.push(marks[next]);i=next;
    }
    const curve=[],mix=(a,b,f)=>[a[0]+(b[0]-a[0])*f,a[1]+(b[1]-a[1])*f];
    for(let i=1;i<corners.length-1;i++){
      const a=corners[i-1],c=corners[i],b=corners[i+1];
      const before=Math.hypot(c[0]-a[0],c[1]-a[1]),after=Math.hypot(c[0]-b[0],c[1]-b[1]);
      const radius=Math.min(.52,before*.30,after*.30);
      if(radius<.03){curve.push(c);continue;}
      const start=mix(c,a,radius/before),end=mix(c,b,radius/after);
      const arc=[start];
      for(const u of [.25,.5,.75,1])arc.push(mix(mix(start,c,u),mix(c,end,u),u));
      if(arc.every((p,j)=>inside(...p) && (!j || clear(arc[j-1],p))))curve.push(...arc);
      else curve.push(c);
    }
    curve.push(corners.at(-1));return curve;
  }
  function pathToPerson(person){
    const offsets=[[0,1.4],[1,1],[-1,1],[1.4,0],[-1.4,0],[1,-1],[-1,-1],[0,-1.4]];
    let best=[],nearest=Infinity;
    for(const [dx,dz] of offsets){
      const x=Math.round((person.x+dx)*2)/2,z=Math.round((person.z+dz)*2)/2;
      const route=pathTo(x,z);
      let length=0,from=[player.x,player.z];
      for(const p of route){length+=Math.hypot(p[0]-from[0],p[1]-from[1]);from=p;}
      if(route.length && length<nearest){best=route;nearest=length;}
    }
    return best;
  }
  const ray=new THREE.Raycaster(), floor=new THREE.Plane(V(0,1,0),0);
  function hit(px,py){
    const bounds=canvas.getBoundingClientRect();
    ray.setFromCamera({x:2*(px-bounds.left)/bounds.width-1,y:1-2*(py-bounds.top)/bounds.height},camera);
    for(const p of stops){
      const dist=ray.ray.distanceToPoint(temp.set(p.x,1.02,p.z));
      if(dist<.78)return {person:p};
    }
    return ray.ray.intersectPlane(floor,temp) && inside(temp.x,temp.z)?{x:temp.x,z:temp.z}:null;
  }
  const handTarget=V(),knuckle=V(),turnRates=new WeakMap();
  function faceToward(actor,goal,dt,maxRate){
    const yaw=actor.root.rotation.y,offset=Math.atan2(Math.sin(goal-yaw),Math.cos(goal-yaw));
    const desired=THREE.MathUtils.clamp(offset*6,-maxRate,maxRate);
    const rate=THREE.MathUtils.damp(turnRates.get(actor)||0,desired,12,dt);
    const amount=rate*dt;
    const reached=offset*amount>=0 && Math.abs(amount)>=Math.abs(offset);
    actor.root.rotation.y+=reached?offset:amount;turnRates.set(actor,reached?0:rate);
    return reached?0:offset-amount;
  }
  function strideAlignment(dx,dz){
    if(!dx && !dz)return 1;
    heading=Math.atan2(dx,dz);
    if(!driver)return 1;
    return smooth(Math.cos(driver.root.rotation.y-heading),.38,.95);
  }
  function placeInHand(actor, item, lift=0) {
    actor.bones.Bip01RHand.getWorldPosition(item.position);
    actor.bones.Bip01RFinger21.getWorldPosition(knuckle);item.position.lerp(knuckle,.68);
    item.position.y+=lift;item.visible=true;item.rotation.y=actor.root.rotation.y;
  }
  function draw(dt,speed,opening,speech=null){
    clock+=dt;
    if(driver){
      driver.root.position.copy(player);
      const headLead=faceToward(driver,heading,dt,speed>1.85?4.95:3.95);
      const voice=speech?.person==="driver"?mouthAt(speech.id,speech.time):0;
      driver.pose(clock,travel,speed,{talk:voice*.57,mouth:voice,look:THREE.MathUtils.clamp(headLead*.30,-.48,.48)});shoes.sync(driver,game.audio.enabled,.18);
    }
    footShadow.position.set(player.x,.009,player.z);
    for(const [i,p] of stops.entries()){
      const actor=actors.get(p.id);if(!actor)continue;
      const distance=Math.hypot(player.x-p.x,player.z-p.z),talking=distance<2.10;
      const offset=Math.atan2(player.x-p.x,player.z-p.z)-p.facing;
      const facing=p.facing+Math.atan2(Math.sin(offset),Math.cos(offset))*(1-smooth(distance,1.48,3.02));
      const headLead=faceToward(actor,facing,dt,2.65);
      const activity=(1+Math.sin(clock*.75+i*1.4))*.5;
      const speaker=speech?.person===p.id,level=speaker?mouthAt(speech.id,speech.time):0;
      actor.pose(clock+i*.65,0,0,{talk:speaker?.12+.48*level:.09,look:THREE.MathUtils.clamp(headLead*.41,-.46,.46)+(talking?.06*Math.sin(clock*.9+i):.14*Math.sin(clock*.47+i)),mouth:level,
        reach:!talking && ["mira","hana","jules"].includes(p.id)?.35+.45*activity:0,crouch:!talking && p.id==="vega"?.22*activity:0});
      if(speech?.partner===p.id && driver){
        const line={id:speech.id,start:clock-speech.time,end:clock-speech.time+speech.duration};
        const speakerActor=speaker?actor:driver;
        converse?.(speakerActor,clock,line,speaker?1:0);
        driver.bones.Bip01LEye.getWorldPosition(handTarget);actor.attend(handTarget,.84);
        speakerActor.speak(speech.id,speech.time,speech.id.endsWith("-stakes")?.53:.23);
        actor.bones.Bip01REye.getWorldPosition(handTarget);driver.attend(handTarget,.75);
      }
      if(p.id==="mira" && !talking){
        handTarget.set(-3.99+.09*Math.sin(clock*1.3),1.02,.99);
        actor.reachFor("R",handTarget);
      }
      if(p.id==="jules"){
        const moment=(clock+i*.37)%10.8;
        const sip=smooth(moment,1.0,2.15)*(1-smooth(moment,2.96,4.17))*(1-smooth(1-distance/3,0,.54));
        handTarget.set(-.23,1.05+.024*Math.sin(clock*.75),.24);
        coffee.visible=true;holdDrink(actor,coffee,actor.root.localToWorld(handTarget),sip,.044,.067);
      }else if(p.id==="sable" || p.id==="vega"){
        handTarget.set(-.22,1.04+.032*Math.sin(clock*.82+i),.25);
        actor.reachFor("R",actor.root.localToWorld(handTarget));actor.grasp("R",.65);
        if(p.id==="vega"){placeInHand(actor,wrench,-.015);wrench.rotation.z=.5;}
        else {placeInHand(actor,stopwatch,.012);stopwatch.rotation.x=-.58;}
      }
      if(distance<4)shoes.sync(actor,game.audio.enabled,.10*(1-smooth(distance,1.2,4)));
    }
    const portrait=camera.aspect<.9,dist=portrait?4.5:3.5;
    focus.set(player.x+.23*Math.cos(yaw),1.24,player.z-.23*Math.sin(yaw));
    eye.set(player.x+Math.sin(yaw)*dist,portrait?2.14:1.93,player.z+Math.cos(yaw)*dist);
    if(opening<1){
      const t=smooth(opening,0,1);
      eye.lerpVectors(temp.set(-9+7*t,3.1,8.7),eye,t);
      focus.lerpVectors(aim.set(-4+3*t,1.22,-2.7),focus,t);
    }
    const partner=speech && stops.find(stop=>stop.id===(speech.partner??speech.person));
    if(partner){
      const facing=Math.atan2(player.x-partner.x,player.z-partner.z),dx=Math.sin(facing),dz=Math.cos(facing);
      const reverse=speech.person==="driver",mark=reverse?player:partner;
      const subject=reverse?driver:actors.get(partner.id);
      const distance=(portrait?1.78:1.53)*(reverse?-1:1);
      const eyeLevel=subject?.bones.Bip01LEye.getWorldPosition(handTarget).y??1.58;
      eye.set(mark.x+dx*distance+dz*.48,eyeLevel+.025,mark.z+dz*distance-dx*.48);
      focus.set(mark.x+dz*.07,eyeLevel-(portrait?.17:.20),mark.z-dx*.07);
    }
    camera.position.copy(eye);camera.lookAt(focus);camera.updateMatrixWorld();renderer.render(scene,camera);
  }
  function resize(){
    const w=host.clientWidth,h=host.clientHeight;if(!w||!h)return;
    camera.aspect=w/h;camera.updateProjectionMatrix();
    renderer.setPixelRatio(pixelRatioFor(w,h,devicePixelRatio,game.lowPower?1:1.5,game.lowPower?410000:920000,1550));
    renderer.setSize(w,h,false);
  }
  resize();
  const ready=Promise.allSettled(pending).then(()=>{
    if(!closed)warm=warmDraws(renderer,scene,camera,[scene]);
  });
  return {stops,player,move,strideAlignment,pathTo,pathToPerson,hit,draw,resize,ready,
    prime(){return warm?.()??false;},
    get facing(){return driver?.root.rotation.y??heading;},get yaw(){return yaw;},turn(angle){yaw+=angle;},quiet:shoes.pause,
    face(p){heading=Math.atan2(p.x-player.x,p.z-player.z);},
    project(p){return temp.set(p.x,2.12,p.z).project(camera);},
    close(){
      closed=true;shoes.pause();driver?.dispose();for(const actor of actors.values())actor.dispose();
      for(const car of cars){game.gpuResources.remember(car);disposeVehicle(car);}
      for(const g of geometries)g.dispose();for(const m of materials)m.dispose();
      for(const t of textures)t.dispose();
      renderer.renderLists.dispose();game.stage.append(canvas);canvas.className="game-canvas";
      renderer.toneMappingExposure=exposure;renderer.shadowMap.enabled=shadows;game.resize();
    }};
}
