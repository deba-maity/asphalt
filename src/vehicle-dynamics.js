import * as THREE from "three";
import dynamics from "./models/vehicle-dynamics.json";

const discs=new Map();
let exposureMap;

export function restContact(spec,police) {
  const key=police && spec.asset==="police-car"?"patrol":spec.id;
  const hull=dynamics.hulls[key];
  if(!hull || hull.asset!==spec.asset || hull.profile!==spec.profile)return;
  const points=hull.points.map(([x,z])=>({x,z}));
  return {points,bottom:hull.bottom,top:hull.top,radius:Math.max(...points.map(p=>Math.hypot(p.x,p.z)))};
}

function exposureDisc(row) {
  if(discs.has(row))return discs.get(row);
  const geo=new THREE.CircleGeometry(1,36),uv=geo.getAttribute("uv");
  const line=1-(row+.5)/dynamics.rows;
  // Interpolate radially across a single photographed exposure strip.
  for(let i=0;i<uv.count;i++)uv.setXY(i,i===0?.5/72:71.5/72,line);
  discs.set(row,geo);return geo;
}

export function prepareWheelMotion(data,detailed) {
  const front=data.wheels.find(w=>w.front),rear=data.wheels.find(w=>!w.front);
  if(!front || !rear)return;
  const frontZ=front.pivot.position.z,rearZ=rear.pivot.position.z;
  data.axleSpan={frontZ,rearZ,wheelbase:Math.max(.3,Math.abs(rearZ-frontZ))};
  if(detailed)fitWheelExposure(data);
}

function fitWheelExposure(data) {
  const profiles=dynamics.axles[data.spec.asset];
  if(!profiles)return;
  if(!exposureMap){
    exposureMap=new THREE.TextureLoader().load(new URL("./models/wheel-exposure.png",import.meta.url).href);
    exposureMap.colorSpace=THREE.SRGBColorSpace;
    exposureMap.generateMipmaps=false;exposureMap.minFilter=THREE.LinearFilter;
  }
  const finish=new THREE.MeshStandardMaterial({map:exposureMap,metalness:.50,roughness:.39,
    transparent:true,depthWrite:false,opacity:0,envMapIntensity:.92});
  finish.userData.disposeWithActor=true;
  const rearFinish=finish.clone();rearFinish.userData.disposeWithActor=true;
  const faces=[];let frontRadius,rearRadius;
  for(const wheel of data.wheels) {
    if(wheel.lod)continue;
    const sides=data.spec.kind==="bike"?[-1,1]:[Math.sign(wheel.pivot.position.x)];
    for(const side of sides) {
      const [row,radius,depth]=profiles[(wheel.front?0:2)+(side>0?1:0)];
      const face=new THREE.Mesh(exposureDisc(row),wheel.front?finish:rearFinish);
      face.position.x=depth;face.rotation.y=side*Math.PI/2;face.scale.setScalar(radius);
      face.visible=false;face.userData.vehiclePart=true;wheel.pivot.add(face);faces.push(face);
    }
    if(wheel.front)frontRadius=wheel.radius;else rearRadius=wheel.radius;
  }
  data.wheelExposure={finish,rearFinish,faces,frontRadius,rearRadius};
}

export function turnWheels(data,speed,steering,dt,drifting=false,boosting=false) {
  const span=data.axleSpan;
  if(!span)return;
  const desired=steering*(.48-Math.min(.24,Math.abs(speed)*.004));
  data.rackAngle=THREE.MathUtils.damp(data.rackAngle || 0,desired,13.39,dt);
  const tangent=Math.tan(data.rackAngle),curvature=tangent/span.wheelbase;
  const yawRate=data.yawRate ?? speed*curvature;
  const dragging=data.handbrake || (drifting && !boosting);
  const driveSlip=data.onGravel?THREE.MathUtils.smoothstep(data.acceleration || 0,1,8)*.27:boosting?.045:0;
  const rolling=dragging && Math.abs(speed)>2?(data.spec?.kind==="bike"?.32:.14):1+driveSlip;
  data.rearWheelRate=THREE.MathUtils.damp(data.rearWheelRate??1,rolling,dragging?13:8,dt);
  for(const wheel of data.wheels){
    const x=wheel.pivot.position.x;
    // Ackermann linkage gives the inside wheel the tighter steering angle.
    // The outside tyre also travels farther around the same corner.
    if(wheel.front)wheel.pivot.rotation.y=Math.atan(tangent/(1+x*curvature));
    const forward=speed+x*yawRate;
    const travel=wheel.front && forward!==0
      ? Math.sign(forward)*Math.hypot(forward,yawRate*span.wheelbase) : forward;
    const rollingTravel=wheel.front?travel:travel*data.rearWheelRate;
    wheel.spin.rotation.x=(wheel.spin.rotation.x-rollingTravel*dt/((wheel.radius || .47)*(data.roadRig?.scale.x??1)))%(Math.PI*2);
  }
  exposeWheel(data,speed/(data.roadRig?.scale.x??1));
}

function exposeWheel(data,speed) {
  const exposure=data.wheelExposure;
  if(!exposure)return;
  const shutter=(data.presentationFPS || 60)*1.8;
  const opacity=(velocity,radius)=>.81*THREE.MathUtils.smoothstep(Math.abs(velocity)/(radius*shutter),.18,.93);
  exposure.finish.opacity=opacity(speed,exposure.frontRadius);
  exposure.rearFinish.opacity=opacity(speed*data.rearWheelRate,exposure.rearRadius);
  for(const face of exposure.faces)face.visible=face.material.opacity>.015;
}
