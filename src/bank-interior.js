import * as THREE from "three";
import {sceneSidearm} from "./scene-sidearm.js";
import {bankShotAt} from "./getaway-timeline.js";
import {warmDraws,waitForPicture} from "./course-warmup.js";
import {filmPhotoTexture} from "./film-photo.js";
import {filmLight} from "./film-light.js";
import {panorama} from "./panorama.js";
import {createCinematicLens} from "./cinematic-lens.js";
import {consolidateVehicle,consolidateRigidPieces} from "./rendering.js";
import {bankNotes} from "./bank-notes.js";
import {counterSnatch} from "./bank-counter.js";
import {mouthAt} from "./getaway-cast.js";
import {createVehicle,disposeVehicle,alignVehicleToSurface} from "./vehicle.js";
import {patrolVehicle,vehicles} from "./data.js";

const hallUrl=new URL("./cinematic/meridian-hall.webp",import.meta.url).href;
const streetUrl=new URL("./cinematic/bank-garage.webp",import.meta.url).href;
let warm;
export function warmBank(){
  if(!warm){
    // Upright hall pixels also supply the stone on the pilasters.
    const hall=new THREE.TextureLoader().loadAsync(hallUrl);
    warm=Promise.all([hall,filmPhotoTexture(streetUrl),filmLight("bank"),filmPhotoTexture(new URL("./cinematic/counter-marble.webp",import.meta.url).href),
      filmPhotoTexture(new URL("./cinematic/meridian-front.webp",import.meta.url).href),
      filmPhotoTexture(new URL("./cinematic/meridian-floor.webp",import.meta.url).href)]).catch(error=>{warm=null;throw error;});
  }
  return warm;
}
const {smoothstep:smooth,lerp}=THREE.MathUtils;
const vector=()=>new THREE.Vector3();

export function buildBank([hall,street,lighting,stone,facade,paving],teller=null){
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
  // The floor is laid in 86 cm limestone slabs. The brass fittings over the
  // aisle and the cool light from the exit tint the polished surface.
  const floorMap=paving.clone();floorMap.colorSpace=THREE.SRGBColorSpace;
  floorMap.wrapS=floorMap.wrapT=THREE.RepeatWrapping;floorMap.repeat.set(34/2.58,44/2.58);floorMap.anisotropy=4;
  const tiles=new THREE.PlaneGeometry(34,44,40,52),tilePosition=tiles.attributes.position,tileLight=[];
  for(let i=0;i<tilePosition.count;i++){
    const x=tilePosition.getX(i),z=-tilePosition.getY(i);
    const wall=Math.max(0,1-Math.abs(Math.abs(x)-5.7)/3.1);
    const sconce=wall*(.36+.64*Math.cos((z-3.2)*Math.PI/4.85)**6);
    const spill=.26*Math.exp(-.056*(x*x+(z-10)**2));
    tileLight.push(.58+.41*sconce+spill,.54+.29*sconce+spill*1.13,.48+.15*sconce+spill*1.48);
  }
  tiles.setAttribute("color",new THREE.Float32BufferAttribute(tileLight,3));
  const floor=new THREE.Mesh(tiles,matte(0xfff2dc,{map:floorMap,roughness:.43,metalness:.06,vertexColors:true,envMapIntensity:.52}));
  floor.rotation.x=-Math.PI/2;floor.receiveShadow=true;bank.add(floor);
  plate(bank,hall,0,2.8,-4.9,22.5,9.55);
  const pilasterMap=swatch(hall.image,.605,.168,.034,.490,1);
  const pilaster=matte(0xc2b49a,{map:pilasterMap,roughness:.65});
  for(const x of [-6.2,6.2]){
   const wall=plate(bank,hall,x,2.8,2.28,14.62,9.55);wall.rotation.y=x<0?Math.PI/2:-Math.PI/2;
   for(const z of [-3.6,.2,4.0,7.8]){
    box(architecture,pilaster,x*.95,3.3,z,.44,6.6,.50);
    box(architecture,pilaster,x*.95,.23,z,.54,.46,.60);
    box(architecture,bronze,x*.95,.47,z,.55,.04,.61);
    box(architecture,bronze,x*.95,5.65,z,.56,.14,.64);
   }
  }
  // The tracking camera can see above the cornice. Continue the wall's
  // stone and bronze into a coffered ceiling, with practicals over the aisle.
  const ceiling=matte(0x806c51,{map:pilasterMap,roughness:.82}),lampGlass=new THREE.MeshBasicMaterial({color:0xffdb9d});
  box(architecture,ceiling,0,6.49,2.37,12.32,.18,14.43);
  for(const x of [-4.92,-2.48,0,2.48,4.92])box(architecture,bronze,x,6.33,2.37,.085,.12,14.40);
  for(const z of [-3.73,-.92,1.89,4.70,7.51]){
    box(architecture,bronze,0,6.33,z,12.29,.13,.095);
    for(const x of [-2.45,2.45]){
      box(architecture,bronze,x,6.10,z,.47,.29,.47);
      box(architecture,lampGlass,x,5.96,z,.37,.13,.37);
    }
  }
  const verdigris=stone.clone();verdigris.colorSpace=THREE.SRGBColorSpace;
  verdigris.wrapS=verdigris.wrapT=THREE.MirroredRepeatWrapping;verdigris.repeat.set(2.15,1);
  const counterStone=matte(0xe0dfcf,{map:verdigris,roughness:.31,metalness:.13});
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
  const notes=bankNotes();
  function packet(group,x,y,z){
    const bundle=new THREE.Mesh(notes.geometry,notes.material);
    bundle.position.set(x,y+.009,z);bundle.receiveShadow=true;bundle.castShadow=true;group.add(bundle);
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
  const glass=matte(0xafcdda,{transparent:true,opacity:.105,depthWrite:false,metalness:.29,roughness:.20,side:THREE.DoubleSide});
  bank.add(panorama(street));
  const deckCeiling=matte(0x696b66,{roughness:.93});
  box(architecture,deckCeiling,0,3.74,15.0,18,.34,10.2);
  for(const x of [-5.3,4.85]){
    box(architecture,counterStone,x,1.83,13.55,.54,3.66,.58);
    box(architecture,bronze,x,.13,13.55,.64,.26,.69);
    box(architecture,bronze,x,3.38,13.55,.64,.09,.69);
  }
  const canopyLight=new THREE.MeshBasicMaterial({color:0xd5e7f4});
  for(const z of [12.2,16.4]){
    box(architecture,pilaster,0,3.46,z,17.6,.17,.26);
    box(architecture,bronze,1.15,3.35,z,2.46,.08,.24);
    box(architecture,canopyLight,1.15,3.303,z,2.34,.025,.15);
  }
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
  const sconceGlass=new THREE.MeshBasicMaterial({color:0xffe7b9});
  for(const x of [-4.8,4.8])for(const z of [-2,3.2,7.6]){
    box(architecture,bronze,x,2.61,z,.14,.6,.17);
    box(architecture,sconceGlass,x,2.68,z+.08,.105,.32,.08);
  }
  // Rectified exterior artwork is cut around the working glass doorway.
  // Continue the stone and pavement outside the frame of the location plate.
  facade.colorSpace=THREE.SRGBColorSpace;
  const frontWall=new THREE.MeshBasicMaterial({map:facade,color:0xe2e7ee,toneMapped:false});
  function frontPanel(x,y,z,w,h,u0,v0,u1,v1){
    const geometry=new THREE.PlaneGeometry(w,h),uv=geometry.attributes.uv;
    for(let i=0;i<uv.count;i++)uv.setXY(i,lerp(u0,u1,uv.getX(i)),lerp(v0,v1,uv.getY(i)));
    const panel=new THREE.Mesh(geometry,frontWall);panel.position.set(x,y,z);architecture.add(panel);return panel;
  }
  const sill=.141,lintel=.622,halfWidth=leafWidth+.075,facadeWidth=halfWidth*2/.202,facadeHeight=3.34/(lintel-sill);
  function wallBand(lo,hi,bottom,top){
    const w=(hi-lo)*facadeWidth,h=(top-bottom)*facadeHeight;
    frontPanel(((lo+hi)/2-.5)*facadeWidth,((top+bottom)/2-sill)*facadeHeight,exitZ+.34,w,h,lo,bottom,hi,top);
  }
  wallBand(0,.399,sill,1);wallBand(.601,1,sill,1);wallBand(.399,.601,lintel,1);
  for(const sign of [-1,1]){
    frontPanel(sign*facadeWidth*.70,(1-sill)*facadeHeight*.5,exitZ+.31,facadeWidth*.40,(1-sill)*facadeHeight,
      sign<0?.399:.999,sill,sign<0?.001:.601,1);
    box(architecture,bronze,sign*halfWidth,1.66,exitZ+.34,.040,3.34,.071);
  }
  box(architecture,bronze,0,3.34,exitZ+.33,halfWidth*2,.040,.074);
  for(let i=0;i<4;i++){
    const h=2.7;
    frontPanel(0,.003,exitZ+.33+h*(i+.5),facadeWidth*1.18,h,
      0,i%2===0?0:sill,1,i%2===0?sill:0).rotation.x=-Math.PI/2;
  }
  const sun=new THREE.DirectionalLight(0xffddba,2.0);sun.position.set(1.9,5.5,.8);sun.target.position.set(-1,0,.6);
  scene.add(sun,sun.target,new THREE.HemisphereLight(0xe5e9ea,0x72675c,1.13));
  const outsideLight=new THREE.DirectionalLight(0xa5c7f2,1.12);outsideLight.position.set(1,4,13);scene.add(outsideLight);
  const red=new THREE.PointLight(0xef5146,0,11,1.75),blue=new THREE.PointLight(0x6191ed,0,12,1.75);
  red.position.set(-2,1.68,exitZ+1);blue.position.set(1.9,2.1,exitZ+1.8);scene.add(red,blue);
  const patrol=createVehicle(patrolVehicle(vehicles[1]),"#283847",true);
  alignVehicleToSurface(patrol);scene.add(patrol);
  const carY=patrol.position.y;
  const patch=document.createElement("canvas");patch.width=patch.height=64;
  const pen=patch.getContext("2d"),gradient=pen.createRadialGradient(32,32,1,32,32,31);
  gradient.addColorStop(0,"#000b");gradient.addColorStop(.48,"#0005");gradient.addColorStop(1,"#0000");
  pen.fillStyle=gradient;pen.fillRect(0,0,64,64);
  const shade=new THREE.MeshBasicMaterial({map:new THREE.CanvasTexture(patch),transparent:true,depthWrite:false});
  const contactGeometry=new THREE.PlaneGeometry(1,1);contactGeometry.rotateX(-Math.PI/2);
  const contacts=new THREE.InstancedMesh(contactGeometry,shade,7),printMark=new THREE.Object3D(),toe=vector(),heel=vector();
  contacts.frustumCulled=false;contacts.renderOrder=1;contacts.instanceMatrix.setUsage(THREE.DynamicDrawUsage);bank.add(contacts);
  // Project the moving cast from the hall's overhead key. Both runners'
  // limbs share one soft-shadow draw on the stone, including on Battery.
  const limbs=[["Pelvis","Spine2",.27],["Spine2","Head",.17],["Neck","Head",.17]];
  for(const side of ["L","R"]){
    limbs.push([side+"Clavicle",side+"UpperArm",.11],[side+"UpperArm",side+"Forearm",.091],
      [side+"Forearm",side+"Hand",.076],[side+"Thigh",side+"Calf",.14],
      [side+"Calf",side+"Foot",.098],[side+"Foot",side+"Toe0",.092]);
  }
  const joints=new Map(limbs.flatMap(([a,b])=>[a,b]).map(name=>[name,vector()]));
  const softShade=shade.clone();softShade.opacity=.43;
  const castShade=new THREE.InstancedMesh(contactGeometry,softShade,limbs.length*2);
  castShade.frustumCulled=false;castShade.instanceMatrix.setUsage(THREE.DynamicDrawUsage);bank.add(castShade);
  const shaft=sun.target.position.clone().sub(sun.position);shaft.divideScalar(-shaft.y);
  function floorShadow(actor,index){
    for(const [name,p] of joints){
      actor.bones["Bip01"+name].getWorldPosition(p);
      const height=Math.max(0,p.y);p.x+=height*shaft.x;p.z+=height*shaft.z;
    }
    for(const [i,[from,to,radius]] of limbs.entries()){
      const a=joints.get(from),b=joints.get(to),dx=b.x-a.x,dz=b.z-a.z;
      const penumbra=.045*(a.y+b.y);
      printMark.position.set((a.x+b.x)/2,.008,(a.z+b.z)/2);
      printMark.rotation.y=Math.atan2(dx,dz);
      printMark.scale.set(2*radius+penumbra,1,Math.hypot(dx,dz)+radius*1.7+penumbra);
      printMark.updateMatrix();castShade.setMatrixAt(index*limbs.length+i,printMark.matrix);
    }
  }
  const freeHand=vector(),counterElbow=vector(),counterAcross=vector(),counterFingers=vector();
  const paperNormal=vector(),paperLong=vector(),paperAcross=vector(),paperBasis=new THREE.Matrix4(),paperTurn=new THREE.Quaternion();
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
  for(const door of doors)consolidateRigidPieces(door);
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
      const cancelled=()=>firstDraw!==request || crew.closed;
      (async()=>{
        // The cashier, the reverse angle and the exterior reveal a different
        // set of skinned objects. Bind them under the loading photograph.
        for(const t of [1.87,2.47,8.12,0]){
          if(cancelled())return;
          render(game,crew,t);
          await waitForPicture(game.renderer,cancelled);
        }
        if(!cancelled())firstPicture=true;
      })().catch(()=>{
        if(!cancelled())firstPicture=true;
      });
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
    const lift=smooth(t,1.42,2.32),drop=smooth(t,2.41,2.73);
    const yank=smooth(t,.79,1.17);
    const placeX=lerp(-1.04,-1.18,yank),placeZ=lerp(-.83,-.49,yank),bagX=-1.54,bagZ=-.53;
    bag.visible=true;bag.position.set(bagX,1.24,bagZ);bag.rotation.set(0,Math.PI/2,0);
    const zipper=smooth(t,2.75,3.43);
    crew.props.setOpen(1-zipper);
    const taut=smooth(t,3.17,3.57);
    crew.props.setTension(taut);
    cash.position.set(placeX,1.159-.031*yank,placeZ);cash.rotation.set(0,-.12,0);
    cash.visible=t<2.82;
    if(t>.45 && t<2.87){
      target.set(lerp(placeX,bagX+.047,lift),1.17+lift*.29+.047*Math.sin(lift*Math.PI)-drop*.027,lerp(placeZ,bagZ+.013,lift));
      const approach=smooth(t,.45,.82),grip=smooth(t,.69,.86)*(1-drop);
      courier.turnPalm("R",counterAcross.set(-.87,.16,-.28),counterFingers.set(.23,-.39,-.86),approach*.93);
      courier.grasp("R",.43*grip);courier.pinch("R",.013,.94*grip);
      courier.bones.Bip01RFinger21.getWorldPosition(palm).lerp(target,approach);
      courier.root.localToWorld(strap.set(-.44,1.14,.12));
      courier.holdHand("R",palm,strap,.26,true);

      // Keep one bundle with the pads of the thumb and index finger until the fingers release it over the opening.
      courier.bones.Bip01RFinger12.getWorldPosition(palm);
      const held=smooth(t,1.30,1.60);
      courier.bones.Bip01RFinger02.getWorldPosition(strap);
      paperNormal.subVectors(strap,palm).normalize();if(paperNormal.y<0)paperNormal.negate();
      // The packet stays flat in the pinch, tipping slightly into the open bag.
      paperNormal.y+=1.65-.58*lift;paperNormal.normalize();
      palm.lerp(strap,.5);
      // Pinch the corner. The face of the packet fits between the finger
      // pads and its long edge projects out of the hand toward the bag.
      courier.bones.Bip01RHand.getWorldPosition(strap);
      paperLong.subVectors(palm,strap);paperLong.addScaledVector(paperNormal,-paperLong.dot(paperNormal));
      if(paperLong.lengthSq()>.00001){
        paperLong.normalize();paperAcross.crossVectors(paperLong,paperNormal).normalize();
        paperTurn.setFromRotationMatrix(paperBasis.makeBasis(paperLong,paperNormal,paperAcross));
        cash.quaternion.slerp(paperTurn,held*(1-.60*drop));
      }
      strap.set(.056,-.009,0).applyQuaternion(cash.quaternion);
      cash.position.lerp(palm.add(strap),held);
      // Once the fingers part the packet drops into the actual lined opening.
      const fall=Math.max(0,t-2.50);
      cash.position.lerp(target.set(bagX,1.443,bagZ),smooth(t,2.42,2.53));
      cash.position.y-=Math.min(.198,4.905*fall*fall);
    }
    if(t>=2.82){
      const carry=smooth(t,3.24,4.43),swing=Math.sin(courierD*3.4-.31)*.070;
      courier.balanceLoad(carry);
      target.set(-.28,.81+swing,.13+swing);
      courier.root.localToWorld(target);
      target.lerp(palm.set(bagX,1.428+.062*taut,bagZ+.018*(1-taut)),1-carry);
      courier.reachFor("R",target);courier.grasp("R",.95);
      courier.bones.Bip01RFinger21.getWorldPosition(palm);
      bag.rotation.set(swing*carry,lerp(Math.PI/2,courier.root.rotation.y,carry),-swing*carry);
      const tension=smooth(t,3.46,3.94),stride=courierD*3.40;
      bag.rotation.z+=.13*tension*Math.sin(stride-.66);
      bag.rotation.x+=.12*tension*Math.cos(stride-.51);
      bag.rotation.x+=.078*Math.sin(Math.PI*smooth(t,3.53,4.30));
      strap.set(0,.191+.062*taut,0).applyQuaternion(bag.quaternion);
      bag.position.lerp(palm.sub(strap),tension);
    }
    // Brace the fabric as the packet lands, then follow the moving metal pull.
    // Both marks belong to the bag, including the first part of the lift.
    if(t>.41 && t<3.88){
      const touch=smooth(t,.41,.83)*(1-smooth(t,3.45,3.88));
      const catchTab=smooth(t,2.39,2.79);
      crew.props.lipMark(target).lerp(crew.props.tabMark(freeHand),catchTab);
      courier.turnPalm("L",counterAcross.set(-.93,.11,-.31),counterFingers.set(-.26,-.57,.71),touch*.82);
      courier.grasp("L",touch*(.35+.20*catchTab));
      courier.pinch("L",.015,touch*catchTab*.76);
      courier.bones.Bip01LFinger21.getWorldPosition(palm).lerp(target,touch);
      courier.root.localToWorld(counterElbow.set(.36,1.19,.17));
      courier.holdHand("L",palm,counterElbow,.31,true);
    }
    playCounter(t,courier,driver,reduced);
    if(teller && t<3.65){
      teller.bones.Bip01Spine2.getWorldPosition(target);
      sidearm.draw(driver,target,(.62+.38*smooth(t,0,.45))*(1-smooth(t,2.86,3.65)));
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
    blue.intensity=patrolArrival*(.82+8.1*flash);red.intensity=patrolArrival*(.72+6.0*(1-flash));
    for(const [i,a] of crew.actors.entries())if(a){
      floorShadow(a,i);
      printMark.position.set(a.root.position.x,.012,a.root.position.z);printMark.rotation.y=0;
      printMark.scale.set(.90,1,.65);printMark.updateMatrix();contacts.setMatrixAt(5+i,printMark.matrix);
      for(const [j,side] of ["L","R"].entries()){
        a.bones["Bip01"+side+"Foot"].getWorldPosition(heel);
        a.bones["Bip01"+side+"Toe0"].getWorldPosition(toe);
        const floor=1-smooth(Math.min(heel.y-.083,toe.y-.03),.005,.20);
        printMark.position.lerpVectors(heel,toe,.5);printMark.position.y=.017;
        printMark.rotation.y=Math.atan2(toe.x-heel.x,toe.z-heel.z);
        printMark.scale.set(.27*floor,1,.44*floor);
        printMark.updateMatrix();contacts.setMatrixAt(i*2+j,printMark.matrix);
      }
    }
    castShade.instanceMatrix.needsUpdate=true;
    const grounded=1-smooth(t,3.52,4.08);
    printMark.position.set(bag.position.x,1.125,bag.position.z);printMark.rotation.y=bag.rotation.y;
    printMark.scale.set(.44*grounded,1,.77*grounded);
    printMark.updateMatrix();contacts.setMatrixAt(4,printMark.matrix);contacts.instanceMatrix.needsUpdate=true;
    const running=smooth(u,.08,.75);
    crew.props.flutter(t,reduced?0:running,reduced?0:running*(1-hold));
    const hearsClerk=smooth(t,.79,1.06)*(1-smooth(t,1.49,1.93));
    const hearsSiren=smooth(t,4.74,5.08)*(1-smooth(t,5.63,6.05));
    courier.expression({brow:.46*hearsClerk-.40*reach+.63*hearsSiren,asymmetry:.28*hearsClerk,squint:.31*running,inhaling:.44*running});
    if(t<4.4 && teller){
      teller.bones.Bip01LEye.getWorldPosition(target);
      courier.attend(target,hearsClerk*.25,hearsClerk*.92);
    }
    if(hearsSiren>.002){target.set(1.9,1.36,exitZ+4.8);courier.attend(target,hearsSiren*.31,hearsSiren*.87);}
    courier.settleHair(t);driver.settleHair(t);
    const z=courier.root.position.z;
    const shot=bankShotAt(t);
    if(shot==="counter"){
      const f=smooth(t,0,1.52);
      const recognition=smooth(t,.25,.89);
      view.set(-1.65+.075*f,1.52+.035*recognition,-.11-.045*f);
      focus.set(-.88,1.32+.16*recognition,-1.34);camera.fov=38-3*recognition;
    }else if(shot==="hand"){
      if(t<2.30){
        view.set(-.97,1.58,-2.54);
        focus.set(-.19,1.38,.24);camera.fov=46;
      }else{
        const lean=smooth(t,2.30,3.12);
        view.set(-2.17+.07*lean,1.89+.035*lean,-1.44+.05*lean);
        focus.set(-1.48,1.37-.070*drop,-.49);camera.fov=35+2.0*lean;
      }
    }else if(shot==="alarm"){
      const turn=smooth(t,3.79,4.60);
      view.set(.33+.29*turn,1.42+.13*turn,-1.65+.19*turn);
      focus.set(-1.23+.70*turn,1.26+.12*turn,-.21+.51*turn);camera.fov=38+5*turn;
    }else if(shot==="run"){
      const rise=smooth(t,5.03,6.13),lead=smooth(t,6.27,7.55);
      const step=reduced?0:.029*Math.sin(courierD*3.6);
      view.set(-2.33-1.02*rise+.28*lead,.44+1.00*rise+step,z+.74+.82*rise);
      focus.set(-.48+.57*lead,.56+.75*rise,z+.36+.72*lead);camera.fov=47+3*rise;
    }else{
      // Cut across the glass to the pavement, keeping the actors on the same sides of frame.
      const cross=smooth(t,7.55,9.25);
      view.set(-1.73-.69*cross,1.41-.14*cross,Math.max(12.64,z+2.42));
      focus.set(.34-.58*cross,1.22,z+.57);camera.fov=43+3*cross;
    }
    if(reduced && shot==="counter"){view.set(-1.60,1.55,-.12);focus.set(-.87,1.45,-1.34);camera.fov=38;}
    camera.position.copy(view);camera.lookAt(focus);
    const renderer=game.renderer;renderer.getSize(size);renderer.getViewport(oldViewport);
    const exposure=renderer.toneMappingExposure,background=renderer.getClearColor(oldClearColor),alpha=renderer.getClearAlpha();
    const portrait=size.x<size.y;
    const height=Math.min(size.y,size.x*(portrait?1.84:9/16)),width=portrait?size.x:height*16/9,y=(size.y-height)/2;
    if(portrait){
      camera.fov+=shot==="hand"?8:15;
      if(shot==="counter"){
        focus.set(-.87,1.41,-1.36);
        camera.position.sub(focus).multiplyScalar(1.13).add(focus);
      }
      if(shot==="hand" && t<2.30){
        // The reverse is the cashier's eyeline. Both the driver's expression
        // and the held prop have room on a narrow canvas before the bag insert.
        camera.position.set(-.70,1.57,-1.11);focus.set(.49,1.36,.49);camera.fov=46;
      }
      if(shot==="run" || shot==="exit")focus.set(courier.root.position.x,1.12,z+.22);
      camera.lookAt(focus);
    }
    camera.aspect=width/height;camera.updateProjectionMatrix();
    const shadow=renderer.shadowMap.enabled;
    try{
      renderer.toneMappingExposure=1.08;renderer.setViewport(0,0,size.x,size.y);renderer.setClearColor(0x0a0d10,1);renderer.clear();
      renderer.setViewport((size.x-width)/2,y,width,height);
      if(lens)lens.render(scene,camera,camera.position.distanceTo(focus),shot==="counter"?9:shot==="hand"?7:shot==="alarm"?8:5,640000);
      else renderer.render(scene,camera);
    }finally{
      renderer.shadowMap.enabled=shadow;
      renderer.setViewport(oldViewport);renderer.toneMappingExposure=exposure;renderer.setClearColor(background,alpha);
    }
    return shot;
  }
  function dispose(){
    castShade.dispose();contacts.dispose();sidearm.dispose();lens?.dispose();release();roomProbe?.dispose();teller?.root.removeFromParent();patrol.removeFromParent();disposeVehicle(patrol);
    const resources=new Set();
    bank.traverse(n=>{
      if(n.geometry)resources.add(n.geometry);
      if(n.material)for(const m of [n.material].flat()){resources.add(m);if(m.map && m.map!==hall && m.map!==street && m.map!==facade)resources.add(m.map);}
    });
    for(const item of resources)item.dispose();
    scene.clear();
  }
  return {prepare,openingReady,render,release,dispose,get ready(){return firstPicture;}};
}
