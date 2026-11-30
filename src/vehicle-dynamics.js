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
  const faces=[];let meanRadius=0,axles=0;
  for(const wheel of data.wheels) {
    if(wheel.lod)continue;
    const sides=data.spec.kind==="bike"?[-1,1]:[Math.sign(wheel.pivot.position.x)];
    for(const side of sides) {
      const [row,radius,depth]=profiles[(wheel.front?0:2)+(side>0?1:0)];
      const face=new THREE.Mesh(exposureDisc(row),finish);
      face.position.x=depth;face.rotation.y=side*Math.PI/2;face.scale.setScalar(radius);
      face.visible=false;face.userData.vehiclePart=true;wheel.pivot.add(face);faces.push(face);
    }
    meanRadius+=wheel.radius;axles++;
  }
  data.wheelExposure={finish,faces,radius:meanRadius/axles};
}

export function turnWheels(data,speed,steering,dt) {
  const span=data.axleSpan;
  if(!span)return;
  const desired=steering*(.48-Math.min(.24,Math.abs(speed)*.004));
  data.rackAngle=THREE.MathUtils.damp(data.rackAngle || 0,desired,13.39,dt);
  const tangent=Math.tan(data.rackAngle),curvature=tangent/span.wheelbase;
  const yawRate=data.yawRate ?? speed*curvature;
  for(const wheel of data.wheels){
    const x=wheel.pivot.position.x;
    // Ackermann linkage gives the inside wheel the tighter steering angle.
    // The outside tyre also travels farther around the same corner.
    if(wheel.front)wheel.pivot.rotation.y=Math.atan(tangent/(1+x*curvature));
    const forward=speed+x*yawRate;
    const travel=wheel.front && forward!==0
      ? Math.sign(forward)*Math.hypot(forward,yawRate*span.wheelbase) : forward;
    wheel.spin.rotation.x=(wheel.spin.rotation.x-travel*dt/(wheel.radius || .47))%(Math.PI*2);
  }
  exposeWheel(data,speed);
}

function exposeWheel(data,speed) {
  const exposure=data.wheelExposure;
  if(!exposure)return;
  const angle=Math.abs(speed)/(exposure.radius*(data.presentationFPS || 60)*1.8);
  exposure.finish.opacity=.81*THREE.MathUtils.smoothstep(angle,.18,.93);
  const visible=exposure.finish.opacity>.015;
  for(const face of exposure.faces)face.visible=visible;
}
