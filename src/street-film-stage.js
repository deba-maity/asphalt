import * as THREE from "three";
import {RGBELoader} from "three/addons/loaders/RGBELoader.js";
import {getawayPerformer,mouthAt} from "./getaway-cast.js";
import {createVehicle,loadVehicleDetail,alignVehicleToSurface,disposeVehicle,seatBikePassenger} from "./vehicle.js";
import {rigBoardingDoors} from "./boarding-doors.js";
import {vehicles} from "./data.js";

export const partyPlate=new URL("./cinematic/mercer-party.webp",import.meta.url).href;
export const hotelPlate=new URL("./cinematic/marlow-hotel.webp",import.meta.url).href;
const lobbyPlate=new URL("./cinematic/marlow-lobby.webp",import.meta.url).href;
const curbPlate=new URL("./cinematic/mercer-curb.webp",import.meta.url).href;
const sidePlate=new URL("./cinematic/yard-front.webp",import.meta.url).href;
const streetLight=new URL("./horizons/meridian-light.hdr",import.meta.url).href;
const skyPlate=new URL("./horizons/neon.webp",import.meta.url).href;
const asphalt=new URL("./architecture/asphalt.webp",import.meta.url).href;
export const filmLength={party:13.4,finish:21.2};
const {lerp,smoothstep:smooth}=THREE.MathUtils;
const v=(x=0,y=0,z=0)=>new THREE.Vector3(x,y,z);

// Metres, seconds and a common ground plane keep the close-ups continuous with the wide shots.
export async function createStreetFilm(canvas,{spec,color,person,compact=false,capture=false}){
  const roles=["driver",person?.id||"mira","vega","partner","driver","hana","sable","noor","jules","partner"];
  const crowdRoles=[...roles.slice(0,compact?8:roles.length),"jules"];
  const extras=vehicles.find(item=>item.id==="street-sedan");
  const loader=new THREE.TextureLoader(),textures=[],actors=[],cars=[],geometries=[],materials=[];
  const renderer=new THREE.WebGLRenderer({canvas,antialias:true,alpha:false,preserveDrawingBuffer:capture,powerPreference:"high-performance"});
  renderer.outputColorSpace=THREE.SRGBColorSpace;
  renderer.toneMapping=THREE.ACESFilmicToneMapping;renderer.toneMappingExposure=1.02;
  const scene=new THREE.Scene(),camera=new THREE.PerspectiveCamera(42,1,.06,110);
  let env;
  scene.environmentIntensity=.96;
  scene.background=new THREE.Color(0x222730);
  const ownMaterial=m=>(materials.push(m),m);
  const std=(color,props={})=>ownMaterial(new THREE.MeshStandardMaterial({color,roughness:.69,...props}));
  const basic=(color,props={})=>ownMaterial(new THREE.MeshBasicMaterial({color,...props}));
  const mesh=(group,g,m,x=0,y=0,z=0)=>{
    geometries.push(g);const item=new THREE.Mesh(g,m);item.position.set(x,y,z);group.add(item);return item;
  };
  let doors,dead=false;
  function dispose(){
    if(dead)return;dead=true;doors?.dispose();
    for(const actor of actors)actor.dispose();
    for(const car of cars)disposeVehicle(car);
    for(const item of new Set([...geometries,...materials,...textures]))item.dispose();
    env?.dispose();renderer.dispose();renderer.forceContextLoss();
  }
  try{
    const assets=await Promise.allSettled([...crowdRoles.map(role=>getawayPerformer(role)),...([partyPlate,hotelPlate,asphalt,curbPlate,sidePlate,skyPlate,lobbyPlate].map(url=>loader.loadAsync(url))),
      loadVehicleDetail(spec,true),loadVehicleDetail(extras),new RGBELoader().loadAsync(streetLight)]);
    for(const [i,result] of assets.entries()){
      if(result.status!=="fulfilled")continue;
      if(i<crowdRoles.length)actors.push(result.value);
      else if(i<crowdRoles.length+7)textures.push(result.value);
    }
    const failed=assets.find(a=>a.status==="rejected");if(failed)throw failed.reason;
    const hdr=assets.at(-1).value;
    const pmrem=new THREE.PMREMGenerator(renderer);
    env=pmrem.fromEquirectangular(hdr);scene.environment=env.texture;hdr.dispose();pmrem.dispose();
    const [partyMap,hotelMap,roadMap,curbMap,sideMap,skyMap,lobbyMap]=textures;
    scene.add(...actors.map(a=>a.root));
    scene.background=skyMap;skyMap.mapping=THREE.EquirectangularReflectionMapping;
    for(const map of textures)map.colorSpace=THREE.SRGBColorSpace;
    const party=new THREE.Group(),hotel=new THREE.Group(),lobby=new THREE.Group();scene.add(party,hotel,lobby);
    scene.add(new THREE.HemisphereLight(0xffe5d2,0x4b3f48,1.02));
    for(const [c,k,x,y,z] of [[0xffcc98,1.76,-5,7,4],[0x92bcff,1.35,5,5,-5],[0xf3a36d,.75,-7,3,-7]]){
      const light=new THREE.DirectionalLight(c,k);light.position.set(x,y,z);scene.add(light);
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
    setWall(party,partyMap,31,.635,21);setWall(hotel,hotelMap,16.5,.725,15);setWall(lobby,lobbyMap,10.8,.713,13);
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
    const led=basic(0xe2a68a,{toneMapped:false});
    for(let k=0;k<5;k++)mesh(party,new THREE.BoxGeometry(.022,.016,.08),led,boothX-.078+k*.04,1.14,boothZ+.08);
    const headphones=new THREE.Group();scene.add(headphones);
    const band=mesh(headphones,new THREE.TorusGeometry(.103,.016,6,18,Math.PI),cone);band.scale.y=1.17;
    for(const direction of [-1,1])mesh(headphones,new THREE.SphereGeometry(.045,10,8),steel,direction*.098,-.023,0).scale.set(.49,1,.84);
    const phone=new THREE.Group();scene.add(phone);
    mesh(phone,new THREE.BoxGeometry(.075,.15,.014),steel);
    mesh(phone,new THREE.PlaneGeometry(.065,.135),basic(0x889caf),0,0,.008);
    // Two lit brass posts frame the hotel's open entrance, on the same plane as the actors' feet.
    for(const x of [-1.37,1.37]){mesh(hotel,new THREE.CylinderGeometry(.055,.068,.79,12),gold,x,.395,-7.85);mesh(hotel,new THREE.SphereGeometry(.084,12,10),gold,x,.81,-7.85);}
    const car=createVehicle(spec,color),parked=createVehicle(extras,"#713c52");
    cars.push(car,parked);scene.add(car);party.add(parked);
    car.rotation.y=Math.PI/2;parked.rotation.y=.73;parked.position.set(-5.4,0,-4.2);
    alignVehicleToSurface(car);alignVehicleToSurface(parked);
    const carRest=car.position.y;doors=spec.kind==="bike"?null:rigBoardingDoors(car);
    const biker=car.userData.rider?.lod,pillion=biker && person?seatBikePassenger(car,person):null;
    const carShadow=shadow(3.65,6.1);carShadow.rotation.z=car.rotation.y;
    const extraShadow=shadow(3.4,5.5);extraShadow.position.set(-5.4,.006,-4.2);extraShadow.rotation.z=parked.rotation.y;
    const places=[[-4.25,-1.55,.90,"dance"],[-2.87,-1.42,-.98,"dance"],[3.7,-1.84,-.92,"drink"],[4.65,-2.35,-.65,"dance"],
      [-.81,-4.55,.48,"dance"],[.45,-4.08,-.96,"drink"],[2.06,-3.30,-.52,"dance"],[-5.08,-2.78,.93,"drink"]];
    const feet=actors.map(()=>shadow(1.14,.76));
    const cupMaterial=std(0xbd6946,{metalness:.30,roughness:.31}),rim=std(0xe1d9bd,{metalness:.56}),drink=std(0x71482d);
    function makeCup(){
      const cup=new THREE.Group();scene.add(cup);
      mesh(cup,new THREE.CylinderGeometry(.040,.029,.107,14),cupMaterial,0,.012,0);
      mesh(cup,new THREE.TorusGeometry(.039,.003,6,14),rim,0,.066,0).rotation.x=Math.PI/2;
      mesh(cup,new THREE.CircleGeometry(.037,14),drink,0,.064,0).rotation.x=-Math.PI/2;
      return cup;
    }
    const cups=places.map(loc=>loc[3]==="drink"?makeCup():null);
    const local=v(),look=v(),joined=v(),driver=actors[0],guest=actors[1];
    const partyCarZ=.94,front=spec.kind==="bike"?.57:doors.halfWidth+.43;
    const nose=Math.min(...car.userData.footprint.points.map(p=>p.z));
    const walkAround=Math.min(-2.75,.15+nose-.49),doorX=doors?.doorZ??0;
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
    function crowd(t,finish){
      const dj=actors.at(-1),bpm=t*Math.PI*116/60;
      samplePerson(dj,t,boothX+.056*Math.sin(bpm),0,boothZ-.40,.04,0,0,{dance:.40,beat:bpm,look:.24*Math.sin(t*1.87)});
      look.set(boothX-.41+.06*Math.sin(bpm),1.17,boothZ-.08);dj.reachFor("R",look);
      look.set(boothX+.09,1.17+.02*Math.cos(bpm),boothZ-.09);dj.reachFor("L",look);
      dj.bones.Bip01Head.getWorldPosition(headphones.position);headphones.position.y+=.085;headphones.rotation.y=dj.root.rotation.y;
      discs.forEach(d=>d.rotation.y=t*2.83);
      for(let i=2;i<actors.length-1;i++){
        const [x,z,facing,action]=places[i-2],actor=actors[i],phase=t+(i*1.831);
        const beat=t*(116/60)*Math.PI+(i%3)*.32;
        const excitement=finish?smooth(t,3+i*.15,5+i*.15)*(1-smooth(t,8.55+i*.15,10.0+i*.12)):0;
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
          actor.bones.Bip01RHand.getWorldPosition(cup.position);
          cup.position.y+=.026;cup.rotation.z=-.07-sipping*.46;
        }
      }
    }
    function atCar(t,which,out,open){
      const actor=which?guest:driver,side=which?1:-1;
      const seat=doors?doors.halfWidth*.32:0,doorZ=doors?.doorZ??(which?.50:-.05);
      local.set(side*lerp(seat,front,out),0,doorZ-.09*Math.sin(out*Math.PI));car.localToWorld(local);
      samplePerson(actor,t,local.x,-(doors?.63:.28)*(1-out),local.z,car.rotation.y+side*lerp(Math.PI,.5*Math.PI,out),0,0,
        {crouch:1-out,climb:doors?Math.sin(out*Math.PI)*.26:Math.sin(out*Math.PI)*.87,reach:Math.sin(out*Math.PI)*.68});
      if(out>.36 && out<.94 && doors){
        look.set(side*(doors.halfWidth+.48*open),.80,doors.doorZ+.25);car.localToWorld(look);actor.reachFor(which?"R":"L",look);
      }
      actor.root.visible=!!doors || out>.07;
    }
    function positionCar(x,z,heading=Math.PI/2){
      car.position.set(x,carRest,z);car.rotation.y=heading;car.updateWorldMatrix(true,false);
      carShadow.position.set(x,.009,z);carShadow.rotation.z=heading;
    }
    function cameraAt(x,y,z,tx,ty,tz,fov){
      camera.position.set(x,y,z);camera.lookAt(tx,ty,tz);camera.fov=fov;camera.updateProjectionMatrix();
    }
    function draw(kind,t){
      const finish=kind==="finish",inHotel=finish && t>=13.0;
      const inside=inHotel && t>=18.90;
      party.visible=!inHotel;hotel.visible=inHotel && !inside;lobby.visible=inside;extraShadow.visible=!inHotel;
      car.visible=!inHotel;for(const c of cups)if(c)c.visible=!inHotel;
      phone.visible=false;headphones.visible=!inHotel;
      if(!inHotel)crowd(t,finish);
      for(let i=2;i<actors.length;i++)actors[i].root.visible=!inHotel;
      guest.root.visible=!!person;driver.root.visible=true;
      if(!finish){
        positionCar(1.05,partyCarZ);
        const boarding=smooth(t,10.2,12.65),open=smooth(t,9.5,10.45)*(1-smooth(t,12.4,13.3));
        doors?.open(open,open);
        walk(driver,t,[-2.26,.08],[1.02,partyCarZ+front],(t-6.65)/3.75,3.75);
        if(person)walk(guest,t,[-1.65,-1.86],[1.02,partyCarZ-front],(t-6.85)/3.55,3.55);
        if(t<6.65){
          samplePerson(driver,t,-2.26,0,.08,-2.68+.22*Math.sin(t*.7),0,0,{dance:.42,beat:t*6.07,look:.20*Math.sin(t*1.7),talk:.23});
          if(person)samplePerson(guest,t,-1.65,0,-1.86,-1.10,0,0,{dance:.65,beat:t*6.07,look:-.26});
        }
        if(t>10.3){atCar(t,0,1-boarding,open);if(person)atCar(t,1,1-boarding,open);}
        if(biker)biker.visible=boarding>.87;if(pillion)pillion.visible=boarding>.87;
        if(t<3.85){const u=t/3.85;cameraAt(-5.7+u*2.6,1.52+u*.08,7.7-u*.75,-.9,1.07,-2.2,48);}
        else if(t<5.56){const u=(t-3.85)/1.71;cameraAt(-.84+u*.31,1.48,.91-u*.37,-3.51,1.21,-1.57,44);}
        else if(t<7.02){const u=(t-5.56)/1.46;cameraAt(2.10+.28*u,1.44,.53-.2*u,3.83,1.31,-1.87,37);}
        else if(t<9.75){const u=(t-6.85)/2.9;cameraAt(4.38-u*.8,1.18,4.8-u*.47,.01+u*.48,1.07,1.30,42);}
        else{const u=(t-9.75)/3.65;cameraAt(4.4-u*.48,1.38,4.1-u*.44,1.02,.99,1.32,38);}
      }else if(!inHotel){
        const arrive=smooth(t,0,3.05),x=lerp(5.8,.15,arrive);
        positionCar(x,partyCarZ);
        for(const w of car.userData.wheels??[])if(w.spin)w.spin.rotation.x=-arrive*17;
        const left=smooth(t,2.85,3.72)*(1-smooth(t,5.41,6.64));
        const right=smooth(t,3.18,4.09)*(1-smooth(t,5.89,7.22));
        doors?.open(left,right);
        const d=smooth(t,3.28,5.42),g=smooth(t,3.70,5.94);
        atCar(t,0,d,left);if(person)atCar(t,1,g,right);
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
        if(t<3.05){cameraAt(-3.78+t*.26,.87,6.35-t*.23,x+.24,.76,partyCarZ,43);}
        else if(t<7.12){const u=(t-3.05)/4.07;cameraAt(-2.42+u*.5,1.12+u*.22,4.9-.39*u,-.16,1.04,1.93,47);}
        else if(t<8.94){const u=(t-7.12)/1.82;cameraAt(-3.9+u*.55,1.55,.28-u*.18,-.77,1.28,2.29,42);}
        else if(t<10.26){const u=(t-8.94)/1.32;cameraAt(-1.81+u*.22,1.64,3.49-u*.16,-2.82,1.24,-.78,51);}
        else{const u=(t-10.26)/2.74;cameraAt(-.56-.22*u,1.65,4.72-.39*u,person?-2.17:-1.03,1.44,person?2.37:2.55,37);}
      }else{
        const u=(t-13)/5.92;
        walk(driver,t,[.50,.38],[.20,-8.74],u,5.92,{look:person?-.17:0,mouth:mouthAt("hotel-driver",t-13.31)});
        if(person)walk(guest,t,[-.36,.21],[-.36,-8.76],u+.009,5.92,{look:.20});
        if(inside){
          const step=(t-18.90)/3.7;
          walk(driver,t,[.58,-1.65],[.15,-7.12],step+.10,3.7,{look:person?-.14:0});
          if(person)walk(guest,t,[-.33,-1.72],[-.54,-7.22],step+.12,3.7,{look:.16});
        }
        if(person && t>=14.10 && !inside){
          const join=smooth(t,14.10,15.25)*(1-smooth(t,18.85,19.7));
          driver.bones.Bip01LHand.getWorldPosition(local);guest.bones.Bip01RHand.getWorldPosition(look);
          // The neighbours' inside hands meet as they walk through the doorway.
          const mid=joined.addVectors(local,look).multiplyScalar(.5);mid.y=.87;
          driver.reachFor("L",local.lerp(mid,join));guest.reachFor("R",look.lerp(mid,join));
        }
        if(inside){const f=(t-18.9)/2.3;cameraAt(.8-.38*f,1.57,1.42-.65*f,-.12,1.28,-6.22,53);}
        else if(t<16.15){const f=(t-13)/3.15;cameraAt(-1.85+.50*f,1.69,4.52-.67*f,.01,1.46,-5.5,46);}
        else{const f=(t-16.15)/5.05;cameraAt(.33-.23*f,1.55,3.14-3.45*f,0,1.57,-8.15,44);}
      }
      for(const [i,actor] of actors.entries()){
        const foot=feet[i];foot.visible=actor.root.visible;foot.position.set(actor.root.position.x,.012,actor.root.position.z);
      }
      renderer.render(scene,camera);
    }
    function resize(w,h){
      w=Math.min(w,h*16/9);h=w*9/16;
      const scale=Math.min(1,(compact?840:1440)/w,Math.sqrt((compact?330000:960000)/(w*h)));
      renderer.setSize(Math.max(1,Math.round(w*scale)),Math.max(1,Math.round(h*scale)),false);
      camera.aspect=w/h;camera.updateProjectionMatrix();
    }
    return {draw,resize,dispose};
  }catch(error){dispose();throw error;}
}
