import * as THREE from "three";
import {sceneSidearm} from "./scene-sidearm.js";
import {warmDraws,waitForPicture} from "./course-warmup.js";
import {filmPhotoTexture} from "./film-photo.js";
import {filmLight} from "./film-light.js";
import {createCinematicLens} from "./cinematic-lens.js";
import {consolidateVehicle} from "./rendering.js";
import {counterSnatch} from "./bank-counter.js";
import {mouthAt} from "./getaway-cast.js";
import {createVehicle,disposeVehicle,alignVehicleToSurface} from "./vehicle.js";
import {patrolVehicle,vehicles} from "./data.js";

const hallUrl=new URL("./cinematic/meridian-hall.webp",import.meta.url).href;
const streetUrl=new URL("./cinematic/bank-garage.webp",import.meta.url).href;
let warm;
export function warmBank(){
  if(!warm){
    // The counter's marble swatches use the upright pixels of the hall.
    const hall=new THREE.TextureLoader().loadAsync(hallUrl);
    warm=Promise.all([hall,filmPhotoTexture(streetUrl),filmLight("bank")]).catch(error=>{warm=null;throw error;});
  }
  return warm;
}
const {smoothstep:smooth,lerp}=THREE.MathUtils;
const vector=()=>new THREE.Vector3();

export function buildBank([hall,street,lighting],teller=null){
  const scene=new THREE.Scene(),camera=new THREE.PerspectiveCamera(43,16/9,.04,90);
  scene.background=new THREE.Color(0x191e24);
  hall.colorSpace=street.colorSpace=THREE.SRGBColorSpace;
  let roomProbe;
  if(!lighting){
    const colour=document.createElement("canvas");colour.width=256;colour.height=128;
    colour.getContext("2d").drawImage(hall.image,0,0,colour.width,colour.height);
    roomProbe=new THREE.CanvasTexture(colour);roomProbe.mapping=THREE.EquirectangularReflectionMapping;roomProbe.colorSpace=THREE.SRGBColorSpace;
  }
  scene.environment=lighting??roomProbe;scene.environmentIntensity=.76;
  const bank=new THREE.Group();scene.add(bank);
  const matte=(color,props={})=>new THREE.MeshStandardMaterial({color,roughness:.6,metalness:.12,...props});
  const architecture=new THREE.Group();bank.add(architecture);
  const bronze=matte(0xc09658,{metalness:.68}),dark=matte(0x262c2e);
  function box(parent,mat,x,y,z,w,h,d){
    const m=new THREE.Mesh(new THREE.BoxGeometry(w,h,d),mat);m.position.set(x,y,z);m.castShadow=true;m.receiveShadow=true;parent.add(m);return m;
  }
  function plate(parent,map,x,y,z,w,h){
    const p=new THREE.Mesh(new THREE.PlaneGeometry(w,h),new THREE.MeshBasicMaterial({map,toneMapped:false}));p.position.set(x,y,z);parent.add(p);return p;
  }
  function deck(parent,material,y=0){const p=new THREE.Mesh(new THREE.PlaneGeometry(34,44),material);p.rotation.x=-Math.PI/2;p.position.y=y;p.receiveShadow=true;parent.add(p);}
  function label(parent,words,x,y,z,w,h,fg,bg){
    const c=document.createElement("canvas");c.width=640;c.height=88;const g=c.getContext("2d");
    g.fillStyle=bg;g.fillRect(0,0,640,88);g.fillStyle=fg;g.textAlign="center";g.textBaseline="middle";g.font="500 47px Georgia";g.fillText(words,320,45);
    const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;return plate(parent,t,x,y,z,w,h);
  }
  function swatch(image,u,v,w,h,repeat){
   const c=document.createElement("canvas");c.width=512;c.height=256;
   c.getContext("2d").drawImage(image,u*image.width,v*image.height,w*image.width,h*image.height,0,0,c.width,c.height);
   const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;t.wrapS=t.wrapT=THREE.MirroredRepeatWrapping;t.repeat.set(repeat,repeat);return t;
  }
  const marble=swatch(hall.image,.18,.82,.33,.17,16);
  deck(bank,matte(0xa29380,{map:marble,roughness:.48,metalness:.22}));
  plate(bank,hall,0,2.8,-4.9,22.5,9.55);
  const pilasterMap=swatch(hall.image,.605,.168,.034,.490,1);
  const pilaster=matte(0xc2b49a,{map:pilasterMap,roughness:.65});
  for(const x of [-6.2,6.2]){
   const wall=plate(bank,hall,x,2.8,3,21,9.55);wall.rotation.y=x<0?Math.PI/2:-Math.PI/2;
   for(const z of [-3.6,.2,4.0,7.8]){
    box(architecture,pilaster,x*.95,3.3,z,.44,6.6,.50);
    box(architecture,pilaster,x*.95,.23,z,.54,.46,.60);
    box(architecture,bronze,x*.95,.47,z,.55,.04,.61);
    box(architecture,bronze,x*.95,5.65,z,.56,.14,.64);
   }
  }
  for(const z of [-3,-1,1,3,5,7])box(architecture,bronze,0,.008,z,19,.01,.024);
  for(const x of [-6,-3,0,3,6])box(architecture,bronze,x,.01,0,.022,.012,20);
  const verdigris=swatch(hall.image,.122,.178,.181,.158,1.55);
  const counterStone=matte(0xb0b6a6,{map:verdigris,roughness:.34,metalness:.13});
  box(architecture,counterStone,-1.65,.55,-.76,3.45,1.10,.82);
  box(architecture,bronze,-1.65,1.081,-.76,3.52,.025,.89);
  box(architecture,counterStone,-1.65,1.11,-.76,3.51,.027,.88);
  for(const x of [-3.12,-2.97,-.33,-.18])box(architecture,bronze,x,.55,-.345,.018,1.08,.025);
  label(bank,"MERIDIAN RESERVE",-1.65,.70,-.339,2.4,.3,"#f6daa0","#323937");
  const cash=new THREE.Group();bank.add(cash);
  if(teller)scene.add(teller.root);
  const tray=new THREE.MeshStandardMaterial({color:0x373c33,metalness:.28,roughness:.58});
  box(architecture,tray,-1.02,1.131,-.84,.46,.034,.38);
  for(const x of [-1.25,-.79])box(architecture,bronze,x,1.151,-.85,.015,.062,.40);
  box(architecture,bronze,-1.02,1.17,-1.035,.47,.078,.013);
  const sidearm=sceneSidearm(bank);
  const playCounter=counterSnatch(bank,teller,box,bronze);
  const note=document.createElement("canvas");note.width=256;note.height=110;
  const ink=note.getContext("2d");ink.fillStyle="#acb69c";ink.fillRect(0,0,256,110);
  ink.strokeStyle="#555e50";ink.strokeRect(5,5,246,100);ink.strokeRect(10,10,236,90);
  ink.fillStyle="#505d53";ink.font="bold 37px Georgia";ink.fillText("20",17,62);ink.fillText("20",186,77);
  ink.font="13px Georgia";ink.textAlign="center";ink.fillText("MERIDIAN CREDIT",128,30);
  ink.strokeStyle="#63766b";ink.lineWidth=.7;
  for(let ring=0;ring<7;ring++){
    ink.beginPath();ink.ellipse(128,61,18+ring*1.7,11+ring,0,0,Math.PI*2);ink.stroke();
  }
  ink.beginPath();ink.moveTo(115,66);ink.lineTo(127,53);ink.lineTo(141,66);ink.closePath();ink.stroke();
  ink.font="9px Georgia";ink.fillText("RESERVE SERIES",128,93);
  const edges=document.createElement("canvas");edges.width=64;edges.height=128;
  const edge=edges.getContext("2d");edge.fillStyle="#c4c6b0";edge.fillRect(0,0,64,128);
  for(let y=0;y<128;y+=2){edge.fillStyle=y%6===0?"#838d78":"#9da18b";edge.fillRect(0,y,64,1);}
  const edgeTex=new THREE.CanvasTexture(edges);edgeTex.colorSpace=THREE.SRGBColorSpace;
  const noteMap=new THREE.CanvasTexture(note);noteMap.colorSpace=THREE.SRGBColorSpace;
  const paper=matte(0xc9cab9,{map:edgeTex,roughness:.93}),band=matte(0xceac83,{roughness:.88});
  function packet(group,x,y,z){
    box(group,paper,x,y+.014,z,.151,.028,.072);
    const bill=plate(group,noteMap,x,y+.0286,z,.151,.072);
    bill.rotation.x=-Math.PI/2;
    box(group,band,x-.020,y+.014,z,.021,.029,.073);
  }
  packet(cash,0,0,0);
  for(const [x,z,angle] of [[-1.03,-.76,.17],[-.94,-.59,-.24]]){
    const stack=new THREE.Group();bank.add(stack);stack.position.set(x,1.125,z);stack.rotation.y=angle;packet(stack,0,0,0);
  }
  const slips=[];
  const docket=document.createElement("canvas");docket.width=128;docket.height=92;
  const print=docket.getContext("2d");print.fillStyle="#d5c7a9";print.fillRect(0,0,128,92);
  print.fillStyle="#60584b";print.fillRect(9,11,53,3);print.fillRect(84,11,30,2);
  for(let row=0;row<6;row++)print.fillRect(8,28+row*8,108,1);
  const docketMap=new THREE.CanvasTexture(docket);docketMap.colorSpace=THREE.SRGBColorSpace;
  const slipMat=matte(0xffffff,{map:docketMap,roughness:.93,side:THREE.DoubleSide});
  for(let i=0;i<2;i++){
    const sheet=new THREE.Mesh(new THREE.PlaneGeometry(.19,.135,4,2),slipMat);
    bank.add(sheet);slips.push(sheet);
  }
  const exitZ=9.65,leafWidth=1.59,doors=[];
  const glass=matte(0xafcdda,{transparent:true,opacity:.15,depthWrite:false,metalness:.36,roughness:.18,side:THREE.DoubleSide});
  const outside=plate(bank,street,.1,2.40,20,32,11.0);outside.rotation.y=Math.PI;
  // Look through the doors into the same concrete parking deck as the boarding shot.
  const bayMap=street.clone();bayMap.repeat.set(.43,.54);bayMap.offset.set(.26,.28);bayMap.needsUpdate=true;
  outside.material.map=bayMap;
  const deckCeiling=matte(0x696b66,{roughness:.93});
  box(architecture,deckCeiling,0,3.74,15.0,18,.34,10.2);
  for(const x of [-5.3,4.85]){
    box(architecture,deckCeiling,x,1.83,13.55,.54,3.66,.58);
    box(architecture,bronze,x,.54,13.55,.58,.12,.61);
  }
  for(const z of [12.2,16.4])box(architecture,new THREE.MeshBasicMaterial({color:0xd5e7f4}),1.15,3.53,z,2.35,.036,.15);
  const oak=matte(0xada89e,{map:pilasterMap,roughness:.54});
  for(const sign of [-1,1]){
    box(architecture,oak,sign*4.15,2.1,exitZ,4.9,4.2,.30);
    for(let j=0;j<4;j++){
      const x=sign*(2.04+j*.87);
      box(architecture,bronze,x,1.59,exitZ+.16,.035,2.90,.04);
      box(architecture,dark,x+sign*.32,.68,exitZ+.165,.55,.83,.026);
    }
    box(architecture,bronze,sign*1.64,1.70,exitZ,.14,3.40,.22);
    const hinge=new THREE.Group();bank.add(hinge);hinge.position.set(sign*leafWidth,0,exitZ);doors.push(hinge);
    box(hinge,glass,-sign*leafWidth*.5,1.62,0,leafWidth-.11,3.14,.04);
    for(const x of [-sign*.05,-sign*(leafWidth-.04)])box(hinge,bronze,x,1.63,0,.08,3.25,.11);
    for(const y of [.10,1.02,3.20])box(hinge,bronze,-sign*leafWidth*.5,y,0,leafWidth,.09,.12);
    box(hinge,dark,-sign*leafWidth*.53,1.05,-.10,leafWidth*.84,.053,.070);
  }
  box(architecture,bronze,0,3.34,exitZ,3.45,.16,.24);
  const exitSign=label(bank,"EXIT",0,3.53,exitZ-.135,.67,.23,"#efffe8","#21543f");exitSign.rotation.y=Math.PI;
  for(const x of [-4.8,4.8])for(const z of [-2,3.2,7.6]){
    box(architecture,bronze,x,2.61,z,.14,.6,.17);
    box(architecture,new THREE.MeshBasicMaterial({color:0xffe7b9}),x,2.68,z+.08,.105,.32,.08);
  }
  const sun=new THREE.DirectionalLight(0xffddad,2.2);sun.position.set(1.9,5.5,.8);sun.target.position.set(-1,0,.6);
  scene.add(sun,sun.target,new THREE.HemisphereLight(0xf3ebd9,0x837668,1.5));
  const outsideLight=new THREE.DirectionalLight(0x91b7ef,1.3);outsideLight.position.set(1,4,13);scene.add(outsideLight);
  const red=new THREE.PointLight(0xf33338,0,13,1.2),blue=new THREE.PointLight(0x468dff,0,16,1.2);
  red.position.set(-2,1.68,exitZ+1);blue.position.set(1.9,2.1,exitZ+1.8);scene.add(red,blue);
  const patrol=createVehicle(patrolVehicle(vehicles[1]),"#283847",true);
  alignVehicleToSurface(patrol);scene.add(patrol);
  const carY=patrol.position.y;
  const blobs=[];
  const patch=document.createElement("canvas");patch.width=patch.height=64;
  const pen=patch.getContext("2d"),gradient=pen.createRadialGradient(32,32,1,32,32,31);
  gradient.addColorStop(0,"#000b");gradient.addColorStop(.48,"#0005");gradient.addColorStop(1,"#0000");
  pen.fillStyle=gradient;pen.fillRect(0,0,64,64);
  const shade=new THREE.MeshBasicMaterial({map:new THREE.CanvasTexture(patch),transparent:true,depthWrite:false});
  for(let i=0;i<2;i++){const plane=new THREE.Mesh(new THREE.PlaneGeometry(.90,.65),shade);plane.rotation.x=-Math.PI/2;bank.add(plane);blobs.push(plane);}
  const target=vector(),palm=vector(),view=vector(),focus=vector(),strap=vector(),size=new THREE.Vector2(),oldViewport=new THREE.Vector4();
  const oldClearColor=new THREE.Color();
  const pivotFeet=[["L",.13],["R",-.13]];
  function plantTurn(actor,progress){
    const influence=smooth(progress,0,.14)*(1-smooth(progress,.85,1));
    if(!influence)return;
    for(const [index,[side,offset]] of pivotFeet.entries()){
      const step=smooth(progress,index*.36,.52+index*.36);
      target.set(lerp(-1.30+.96*-offset,-.62+offset,step),
        .09+.135*Math.sin(step*Math.PI),lerp(-.20-.30*offset,.11+.14*offset,step));
      actor.stepFoot(side,target,.14*Math.sin(step*Math.PI),influence);
    }
  }
  consolidateVehicle(architecture);
  let cast=null,lens,primeFrame,preparedRenderer,warm,ready=false,compact=false;
  let firstDraw=null,firstPicture=false;
  function bind(crew){
    if(cast===crew)return;
    cast=crew;scene.add(crew.props.bag,...crew.actors.filter(Boolean).map(a=>a.root));
  }
  function release(){
    if(!cast)return;
    cancelAnimationFrame(primeFrame);warm=null;ready=false;firstDraw=null;firstPicture=false;
    cast.group.add(cast.props.bag,...cast.actors.filter(Boolean).map(a=>a.root));
    cast.props.bag.visible=false;cast.props.setOpen(0);cast=null;
  }
  function prime(game,crew){
    bind(crew);
    if(game.renderer!==preparedRenderer || compact!==game.lowPower){
      lens?.dispose();lens=null;warm=null;ready=false;firstDraw=null;firstPicture=false;
      preparedRenderer=game.renderer;compact=game.lowPower;
      if(!compact)lens=createCinematicLens(preparedRenderer);
    }
    if(!ready){
      warm??=warmDraws(preparedRenderer,scene,camera,[scene],lens?.compile);
      ready=warm();if(ready)warm=null;
    }
    return ready;
  }
  function openingReady(game,crew){
    if(!prime(game,crew))return false;
    if(!firstDraw){
      const request=firstDraw={};
      render(game,crew,0);
      waitForPicture(game.renderer,()=>firstDraw!==request || crew.closed)
        .catch(()=>{}).then(()=>{if(firstDraw===request)firstPicture=true;});
    }
    return firstPicture;
  }
  function prepare(game,crew){
    bind(crew);cancelAnimationFrame(primeFrame);
    function advance(){
      if(!cast || game.running || game.displayLost)return;
      if(!prime(game,crew))primeFrame=requestAnimationFrame(advance);
    }
    primeFrame=requestAnimationFrame(advance);
  }
  function render(game,crew,t){
    cancelAnimationFrame(primeFrame);
    bind(crew);
    const [courier,driver]=crew.actors,bag=crew.props.bag;
    if(!courier || !driver)return false;
    const reduced=game.reducedMotion;
    const pivot=smooth(t,3.40,4.65),u=Math.max(0,t-4.65);
    const run=(age,pace)=>pace*(Math.max(0,age)-.42*(1-Math.exp(-Math.max(0,age)/.42)));
    // Distance drives both the root and captured strides, including the first accelerating step.
    // The lookout takes the weight of the door for a beat and looks back.
    // Integrate that slowdown so the captured strides stay in step with the feet.
    function easedDistance(start,end){
      const v=THREE.MathUtils.clamp((t-start)/(end-start),0,1);
      return (end-start)*v**3*(1-v*.5)+Math.max(0,t-end);
    }
    const hold=.90*(smooth(t,7.45,7.85)-smooth(t,8.25,8.69));
    const delayed=u+.30-.90*(easedDistance(7.45,7.85)-easedDistance(8.25,8.69));
    const courierD=run(u,2.87),driverD=run(delayed,3.01);
    const through=smooth(t,6.17,8.02)*(1-smooth(t,9.20,10.5));
    const velocity=(age,pace)=>pace*(1-Math.exp(-Math.max(0,age)/.42));
    function stage(actor,x,z,yaw,meters,pace,gesture){
      actor.root.visible=true;actor.root.position.set(x,0,z);actor.root.rotation.set(0,yaw,0);
      actor.pose(t,meters,pace,gesture);
    }
    const reach=smooth(t,.68,1.54)*(1-smooth(t,2.86,3.52)),say=mouthAt("partner-bag",t-3.24);
    const lunge=smooth(t,.38,.79)*(1-smooth(t,.88,1.33));
    stage(courier,lerp(-1.30,-.62,pivot)+.10*lunge+.13*Math.sin(u)+1.08*through,-.17-.16*lunge+.31*pivot+courierD,Math.PI-.28-(Math.PI-.25)*pivot,courierD,velocity(u,2.87),
      {reach:reach*.62,crouch:reach*.19+.31*lunge+.34*Math.sin(pivot*Math.PI),look:.13-.34*pivot,nod:.19*reach-.13*Math.sin(pivot*Math.PI),talk:say*.53,mouth:say,hurry:smooth(u,.04,.67)});
    plantTurn(courier,pivot);
    stage(driver,.61+.19*Math.sin(u*1.15)+.53*through,.60+.28*pivot+driverD,lerp(-2.49,.03,smooth(t,2.86,4.54))-1.59*hold,driverD,velocity(delayed,3.01)*(1-hold)*smooth(t,4.08,4.65),
      {look:-.36*Math.sin(t*1.4)*(1-pivot)-.42*smooth(u,.5,1.04)*(1-smooth(u,1.38,2.1)),talk:.04+.38*mouthAt("lookout-exit",t-8.06),mouth:mouthAt("lookout-exit",t-8.06),hurry:smooth(u,.01,.68)*(1-hold)});
    const signal=smooth(t,2.55,3.28)*(1-smooth(t,4.10,4.58));
    if(signal){
      const sweep=smooth(t,3.13,3.89);
      driver.root.localToWorld(target.set(.22+.065*sweep,1.14+.17*sweep,.29-.11*sweep));
      driver.bones.Bip01LHand.getWorldPosition(palm).lerp(target,signal);
      driver.reachFor("L",palm);
    }
    const lift=smooth(t,1.51,2.39),drop=smooth(t,2.40,2.84);
    const yank=smooth(t,.79,1.17);
    const placeX=lerp(-1.04,-1.18,yank),placeZ=lerp(-.83,-.49,yank),bagX=-1.54,bagZ=-.53;
    bag.visible=true;bag.position.set(bagX,1.24,bagZ);bag.rotation.set(0,Math.PI/2,0);
    const zipper=smooth(t,2.75,3.43);
    crew.props.setOpen(1-zipper);
    cash.position.set(placeX,1.159-.031*yank,placeZ);cash.rotation.set(0,-.12,0);
    cash.visible=t<2.82;
    if(t>.45 && t<2.87){
      target.set(lerp(placeX,bagX,lift),1.17+lift*.30+.065*Math.sin(lift*Math.PI)-drop*.095,lerp(placeZ,bagZ,lift));
      courier.reachFor("R",target);
      courier.grasp("R",.87*smooth(t,.62,.80)*(1-drop));
      courier.reachFor("L",palm.set(bagX-.11,1.38,bagZ+.055));
      // Keep one bundle with the pads of the thumb and index finger until the fingers release it over the opening.
      courier.bones.Bip01RFinger12.getWorldPosition(palm);
      const held=smooth(t,1.30,1.60);
      cash.position.lerp(palm,held);cash.position.x-=.045*held;cash.position.y-=held*.019;
      cash.position.lerp(target.set(bagX,1.305,bagZ),drop);
      cash.rotation.z=-.16*lift+.22*drop;
    }
    if(t>=2.82){
      const carry=smooth(t,3.14,4.28),swing=Math.sin(courierD*3.4)*.085;
      courier.balanceLoad(carry);
      target.set(-.28,.81+swing,.13+swing);
      courier.root.localToWorld(target);
      target.lerp(palm.set(bagX,1.49,bagZ),1-carry);
      courier.reachFor("R",target);courier.grasp("R",.95);
      courier.bones.Bip01RFinger21.getWorldPosition(palm);
      bag.rotation.set(swing*carry,lerp(Math.PI/2,courier.root.rotation.y,carry),-swing*carry);
      const tension=smooth(t,3.18,3.78),stride=courierD*3.40;
      bag.rotation.z+=.13*tension*Math.sin(stride-.66);
      bag.rotation.x+=.12*tension*Math.cos(stride-.51);
      strap.set(0,.253,0).applyQuaternion(bag.quaternion);
      bag.position.lerp(palm.sub(strap),tension);
      if(t<3.55){
        const weight=1-smooth(t,3.36,3.55);
        target.set(lerp(bagX-.21,bagX+.22,zipper),1.40,bagZ-.035);
        courier.bones.Bip01LHand.getWorldPosition(palm).lerp(target,weight);
        courier.reachFor("L",palm);courier.grasp("L",weight*.64);
      }
    }
    playCounter(t,courier,driver,reduced);
    if(teller && t<3.65){
      teller.bones.Bip01Spine2.getWorldPosition(target);
      sidearm.draw(driver,target,(.62+.38*smooth(t,0,.45))*(1-smooth(t,2.86,3.65)));
      const recoil=smooth(t,.12,.69)*(1-smooth(t,2.28,3.50));
      for(const side of ["L","R"]){
        teller.root.localToWorld(target.set(side==="L"?.32:-.32,1.51,.25));
        teller.bones["Bip01"+side+"Hand"].getWorldPosition(palm).lerp(target,recoil);
        teller.reachFor(side,palm);
      }
    }else sidearm.hide();
    // The bag catches two loose counter slips as its bottom leaves the marble.
    // The sheets bow, turn over, and settle at different times behind the runner.
    for(const [i,sheet] of slips.entries()){
      const f=smooth(t,3.37+i*.18,4.73+i*.36),air=Math.sin(f*Math.PI);
      sheet.position.set(-1.56+.10*i+.38*f+.11*air*Math.sin(f*8+i),
        1.127+.002*i-1.11*f*f+.12*air,-.43+.04*i+.67*f);
      sheet.rotation.set(-Math.PI/2+air*(.47+i*.30),air*.42, .23*i+f*(1.56+i*.72));
      const verts=sheet.geometry.attributes.position;
      for(let j=0;j<verts.count;j++)verts.setZ(j,.018*air*Math.sin(verts.getX(j)*27+f*8+i));
      verts.needsUpdate=true;
    }
    const push=smooth(driver.root.position.z,exitZ-1.32,exitZ-.33);
    doors[0].rotation.y=0;
    const doorAge=Math.max(0,t-8.02);
    doors[1].rotation.y=1.44*push-.12*Math.sin(doorAge*7.2)*Math.exp(-doorAge*1.7)*push;
    doors[1].rotation.y*=1-.45*smooth(t,9.08,10.50);
    const dz=driver.root.position.z-exitZ;
    const press=smooth(dz,-1.24,-.57)*(1-smooth(dz,.43,1.36));
    if(press){
      doors[1].localToWorld(target.set(-.86,1.075,-.105));
      driver.bones.Bip01RHand.getWorldPosition(palm).lerp(target,press);
      driver.reachFor("R",palm);
    }
    if(t<4.4){
      target.set(lerp(placeX,bagX,lift),1.18+.19*lift,lerp(placeZ,bagZ,lift));
      if(t>1.55 && t<2.15 && teller){teller.bones.Bip01LEye.getWorldPosition(palm);target.lerp(palm,.55*Math.sin((t-1.55)/.60*Math.PI));}
      courier.attend(target,(1-pivot)*.84);
      target.set(-1.37+.58*pivot,1.50,lerp(-.11,exitZ,signal));
      driver.attend(target,.79);
    }else if(t<8.85){
      courier.bones.Bip01LEye.getWorldPosition(target);
      driver.attend(target,Math.max(hold,.80*smooth(u,.42,.86)*(1-smooth(u,1.22,1.78))));
    }
    if(t>=3.24 && t<5.62)courier.speak("partner-bag",t-3.24);
    if(t>=8.06)driver.speak("lookout-exit",t-8.06);
    patrol.visible=t>=4.63;
    const patrolArrival=smooth(t,4.9,8.9);
    patrol.position.set(-11.5+13.4*patrolArrival,carY,16.4-.86*patrolArrival);patrol.rotation.set(0,-1.49+.12*patrolArrival,0);
    for(const wheel of patrol.userData.wheels??[])if(wheel.spin)wheel.spin.rotation.x=-patrolArrival*13.4/.34;
    patrol.rotateX(.015*Math.sin(Math.PI*smooth(t,8.22,9.13)));
    const flash=reduced?.40:Math.max(0,Math.sin(t*10.7));
    blue.intensity=patrolArrival*(4+13*flash);red.intensity=patrolArrival*(3+10*(1-flash));
    for(const [i,a] of crew.actors.entries())if(a)blobs[i].position.set(a.root.position.x,.014,a.root.position.z);
    const z=courier.root.position.z;
    let shot;
    if(t<1.52){
      shot="counter";const f=smooth(t,0,1.52);
      view.set(-3.39+.15*f,1.70+.04*f,.72+.09*f);focus.set(-.42,1.31,-.38);camera.fov=45;
    }else if(t<3.12){
      shot="hand";view.set(-.69-.08*lift,1.83+.055*lift,-1.04);focus.set(-1.36,1.29,-.47);camera.fov=39;
    }else if(t<4.70){
      shot="alarm";const whip=smooth(t,3.19,3.65);
      view.set(-2.36+.43*pivot,1.52-.08*pivot,2.18-.34*pivot);focus.set(-.97+1.49*whip,1.44,.17+.36*whip);camera.fov=39;
    }else if(t<7.55){
      shot="run";const rise=smooth(t,5.03,6.13),lead=smooth(t,6.27,7.55);
      const step=reduced?0:.029*Math.sin(courierD*3.6);
      view.set(-2.33-1.02*rise+.28*lead,.44+1.00*rise+step,z+.74+.82*rise);
      focus.set(-.48+.57*lead,.56+.75*rise,z+.36+.72*lead);camera.fov=47+3*rise;
    }else{
      // Cut across the glass to the pavement, keeping the actors on the same sides of frame.
      shot="exit";const cross=smooth(t,7.55,9.25);
      view.set(-1.73-.69*cross,1.41-.14*cross,Math.max(12.64,z+2.42));
      focus.set(.34-.58*cross,1.22,z+.57);camera.fov=43+3*cross;
    }
    if(reduced && shot==="counter")view.set(-3.39,1.70,.72);
    camera.position.copy(view);camera.lookAt(focus);
    const renderer=game.renderer;renderer.getSize(size);renderer.getViewport(oldViewport);
    const exposure=renderer.toneMappingExposure,background=renderer.getClearColor(oldClearColor),alpha=renderer.getClearAlpha();
    const portrait=size.x<size.y;
    const height=Math.min(size.y,size.x*(portrait?1.84:9/16)),width=portrait?size.x:height*16/9,y=(size.y-height)/2;
    if(portrait){
      camera.fov+=shot==="hand"?8:15;
      if(shot==="counter"){
        focus.set(-.33,1.25,-.31);
        camera.position.sub(focus).multiplyScalar(1.40).add(focus);
      }
      if(shot==="run" || shot==="exit")focus.set(courier.root.position.x,1.12,z+.22);
      camera.lookAt(focus);
    }
    camera.aspect=width/height;camera.updateProjectionMatrix();
    const shadow=renderer.shadowMap.enabled;
    try{
      renderer.toneMappingExposure=1.08;renderer.setViewport(0,0,size.x,size.y);renderer.setClearColor(0x0a0d10,1);renderer.clear();
      renderer.setViewport((size.x-width)/2,y,width,height);
      if(lens)lens.render(scene,camera,view.distanceTo(focus),shot==="hand"?10:shot==="alarm"?11:5,640000);
      else renderer.render(scene,camera);
    }finally{
      renderer.shadowMap.enabled=shadow;
      renderer.setViewport(oldViewport);renderer.toneMappingExposure=exposure;renderer.setClearColor(background,alpha);
    }
    return shot;
  }
  function dispose(){
    sidearm.dispose();lens?.dispose();release();roomProbe?.dispose();teller?.root.removeFromParent();patrol.removeFromParent();disposeVehicle(patrol);
    const resources=new Set();
    bank.traverse(n=>{
      if(n.geometry)resources.add(n.geometry);
      if(n.material)for(const m of [n.material].flat()){resources.add(m);if(m.map && m.map!==hall && m.map!==street)resources.add(m.map);}
    });
    for(const item of resources)item.dispose();
    scene.clear();
  }
  return {prepare,openingReady,render,release,dispose,get ready(){return firstPicture;}};
}
