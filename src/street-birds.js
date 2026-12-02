import * as THREE from "three";
import {advanceRoute,routeStateAt} from "./route-motion.js";
import {lotPoint} from "./street-life-layout.js";
import {nearestPointOnPath} from "./road-projection.js";

const tau=Math.PI*2,clamp=THREE.MathUtils.clamp;
const plumage={
  neon:{back:0x718095,belly:0xa4a5ac,wing:0x687583,tip:0x484e58,neck:0x627f82,beak:0x6e6664,size:.55},
  coast:{back:0xb3bbc5,belly:0xf9f5e8,wing:0xbac4ce,tip:0x414852,neck:0xf1f0e6,beak:0xdeab58,size:1.04},
  dock:{back:0x969fa7,belly:0xe9e5d8,wing:0xa4aab2,tip:0x434853,neck:0xe7e8dc,beak:0xc3995e,size:.96},
  mesa:{back:0x715340,belly:0xc4ad8a,wing:0x886a52,tip:0x423c39,neck:0x806248,beak:0x6b5746,size:1.13},
};

// Each instance can glide, pull its wrists in on the upstroke, spread its
// primaries on the downstroke, or fold both wings beside its body on landing.
function birdModel(id) {
  const p=plumage[id],pos=[],colors=[],indices=[],wing=[],tint=new THREE.Color();
  function vertex(x,y,z,color,side=0){
    const i=pos.length/3;pos.push(x,y,z);tint.set(color);colors.push(tint.r,tint.g,tint.b);wing.push(side);return i;
  }
  function ellipsoid(x,y,z,rx,ry,rz,top,bottom){
    const start=pos.length/3,n=10,m=6;
    for(let j=0;j<=m;j++)for(let i=0;i<=n;i++){
      const pitch=j*Math.PI/m,angle=i*tau/n,c=Math.cos(pitch);
      vertex(x+Math.sin(pitch)*Math.sin(angle)*rx,y+c*ry,z+Math.sin(pitch)*Math.cos(angle)*rz,c>-.05?top:bottom);
    }
    for(let j=0;j<m;j++)for(let i=0;i<n;i++){
      const a=start+j*(n+1)+i,b=a+n+1;indices.push(a,b,b+1,a,b+1,a+1);
    }
  }
  ellipsoid(0,.036,-.018,.069,.073,.197,p.back,p.belly);
  ellipsoid(0,.092,.136,.056,.061,.070,p.neck,p.belly);
  for(const side of [-1,1])ellipsoid(side*.049,.106,.158,.010,.010,.011,0x27282b,0x27282b);
  const beak=[vertex(-.020,.087,.185,p.beak),vertex(.020,.087,.185,p.beak),vertex(0,.103,.186,p.beak),vertex(0,.083,.251,p.beak)];
  indices.push(beak[0],beak[2],beak[3],beak[2],beak[1],beak[3],beak[1],beak[0],beak[3]);
  const tail=[[-.037,.031,-.13],[.037,.031,-.13],[.074,.027,-.31],[.018,.031,-.331],[-.072,.027,-.31]].map(v=>vertex(...v,p.tip));
  indices.push(tail[0],tail[1],tail[2],tail[0],tail[2],tail[3],tail[0],tail[3],tail[4]);
  for(const side of [-1,1]){
    let previous;
    const row=(x,y,lead,trail,color)=>{
      const v=[vertex(side*x,y,lead,color,side),vertex(side*x,y+.019,(lead+trail)*.53,color,side),vertex(side*x,y-.008,trail,color,side)];
      if(previous)for(let i=0;i<2;i++) {
        const a=previous[i],b=previous[i+1],c=v[i],d=v[i+1];indices.push(a,c,b,b,c,d);
      }
      previous=v;
    };
    row(.036,.06,.074,-.116,p.back);row(.17,.093,.108,-.125,p.wing);
    row(.35,.087,.071,-.144,p.wing);row(.47,.076,.021,-.161,p.wing);
    for(let f=0;f<6;f++){
      const baseZ=.020-f*.031,tipX=.736-f*.032,tipZ=-.084-f*.031;
      const ids=[vertex(side*.435,.076,baseZ+.015,p.wing,side),vertex(side*(tipX-.042),.064,tipZ+.019,p.tip,side),
        vertex(side*tipX,.056,tipZ,p.tip,side),vertex(side*(tipX-.050),.055,tipZ-.020,p.tip,side),vertex(side*.433,.070,baseZ-.027,p.wing,side)];
      indices.push(ids[0],ids[1],ids[4],ids[1],ids[3],ids[4],ids[1],ids[2],ids[3]);
    }
  }
  const geometry=new THREE.BufferGeometry().setAttribute("position",new THREE.Float32BufferAttribute(pos,3))
    .setAttribute("color",new THREE.Float32BufferAttribute(colors,3)).setIndex(indices);
  geometry.computeVertexNormals();
  function pose(shoulder,wrist,fold){
    const result=Float32Array.from(pos);
    for(let i=0;i<wing.length;i++)if(wing[i]){
      const side=wing[i],k=i*3,x=Math.abs(pos[k]),span=Math.max(0,x-.036),w=Math.max(0,x-.30);
      const inner=span-w,outer=w, y=pos[k+1],z=pos[k+2];
      result[k]=side*(.036+inner*Math.cos(shoulder)+outer*Math.cos(shoulder+wrist))*(1-fold*.64);
      result[k+1]=y+inner*Math.sin(shoulder)+outer*Math.sin(shoulder+wrist)-fold*span*.13;
      result[k+2]=z-fold*span*.51;
    }
    return new THREE.BufferAttribute(result,3);
  }
  geometry.morphAttributes.position=[pose(.85,-.51,.12),pose(-.67,-.15,0),pose(.24,-.64,1)];
  geometry.computeBoundingSphere();
  return geometry;
}

export function districtBirds(world,root,sites){
  const id=world.map.id,compact=world.lowPower,capacity=compact?12:20;
  const geometry=world.trackGeometry(birdModel(id));
  const mat=world.material({vertexColors:true,roughness:.93,side:THREE.DoubleSide});
  const mesh=new THREE.InstancedMesh(geometry,mat,capacity),pose={morphTargetInfluences:[0,0,0]};
  mesh.name="District birds";mesh.frustumCulled=false;mesh.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
  mesh.setMorphAt(0,pose);mesh.count=0;mesh.visible=false;root.add(mesh);
  const areas=[],pivot=new THREE.Object3D(),point=new THREE.Vector3(),perch=new THREE.Vector3();
  for(const site of sites){
    if(site.index%2 || world.tunnelSpans.some(span=>{
      const gap=Math.abs(site.arc-span.center);return Math.min(gap,world.courseLength-gap)<span.half+68;
    }))continue;
    let altitude=id==="mesa"?18:id==="neon"?10.5:8.8;
    for(const crossing of world.flyovers){
      const gap=Math.abs(site.arc-world.sampleDistances[crossing.stationIndex]);
      if(Math.min(gap,world.courseLength-gap)<65)altitude=Math.max(altitude,15.2);
    }
    for(const road of world.shortcutRoads)if(road.elevated && nearestPointOnPath(site.focus,road.points,false).distance<62)
      altitude=Math.max(altitude,Math.max(...road.heightProfile)+6.6);
    areas.push({site,start:site.arc,altitude,phase:Math.abs(site.x*.018+site.z*.039),launched:-Infinity,
      floorBird:id!=="mesa" && site.index%4===0});
  }
  let n=0,slice=0,lastTime=-1,lastMoving=true;
  const lastFocus=new THREE.Vector3(Infinity,0,Infinity);
  function put(x,y,z,yaw,bank,size,flap,fold,pitch=0){
    if(n>=capacity)return;
    pivot.position.set(x,y,z);pivot.rotation.set(pitch,yaw,bank,"YXZ");pivot.scale.setScalar(size);pivot.updateMatrix();
    mesh.setMatrixAt(n,pivot.matrix);
    const weights=pose.morphTargetInfluences;
    weights[0]=Math.max(0,flap)*(1-fold);weights[1]=Math.max(0,-flap)*(1-fold);weights[2]=fold;
    mesh.setMorphAt(n++,pose);
  }
  function formation(area,t){
    const count=id==="mesa"?(area.site.index%4?2:1):id==="neon"?4:3+(area.site.index%3);
    const radius=id==="mesa"?38:29+area.site.index%11,width=id==="mesa"?9:7.1;
    const mean=(t+area.phase)*(.185+(area.site.index%3)*.011);
    for(let i=0;i<count;i++){
      const w=mean-i*.115,along=radius*Math.sin(w),lane=width*Math.cos(w)+(i%2?1:-1)*Math.ceil(i/2)*1.23;
      const flight=routeStateAt(world.sampleDistances,area.start+along,lane);advanceRoute(world.samples,flight,0);
      const h=flight.heading,ds=radius*Math.cos(w),dl=-width*Math.sin(w);
      const yaw=Math.atan2(-Math.sin(h)*ds+Math.cos(h)*dl,-Math.cos(h)*ds-Math.sin(h)*dl);
      const x=flight.x,z=flight.z,bank=.15+.23*Math.pow(Math.abs(Math.sin(w)),3);
      const alt=area.altitude+2.3*Math.sin(w+.7)+i*.48;
      const beating=id==="mesa"?.24:clamp(.42+.72*Math.sin(t*.72+i*1.8+area.phase),.06,1);
      put(x,alt,z,yaw,bank,plumage[id].size*(1-.045*(i%3)),beating*Math.sin(t*(id==="neon"?15.5:8.6)+i*1.7),0);
    }
  }
  function ground(area,t,focus,moving,driverSpeed){
    const site=area.site;
    lotPoint(site,site.city?3.62:Math.max(6.5,site.a[1]-1.2),site.city?2.75:1.55,perch);
    const distance=perch.distanceToSquared(focus);
    const approaching=distance<(area.lastRange??distance)+.03;
    const startle=clamp(9+Math.abs(driverSpeed)*.55,10,32);
    if(moving && Math.abs(driverSpeed)>1.3 && approaching && distance<startle*startle && area.launched===-Infinity)area.launched=t;
    area.lastRange=distance;
    if(distance>80*80 && t-area.launched>11)area.launched=-Infinity;
    const flight=t-area.launched,air=moving && Number.isFinite(flight);
    if(air && flight>5.8)return;
    for(let i=0;i<2;i++){
      const seconds=air?Math.max(0,flight-i*.12):0,run=THREE.MathUtils.smootherstep(seconds,0,.85);
      const direction=site.yaw-Math.PI/2+i*.25+(site.index%2?.12:-.14);
      const reach=seconds*(2.6+4.8*run),hop=Math.pow(Math.max(0,Math.sin(t*2.4+i*2.9)) ,13);
      const x=perch.x+i*.37*site.s+Math.sin(direction)*reach,z=perch.z+i*.37*site.c+Math.cos(direction)*reach;
      const size=plumage[id].size*.77,alt=perch.y+.10+hop*.038*(1-run)+seconds*(2.9+run*.65);
      put(x,alt,z,direction,-.09*run,size,Math.sin(t*17+i)*run,1-run,-run*.31);
    }
  }
  return {areas,mesh,update(dt,time,focus,moving,driverSpeed=0){
    slice-=dt;
    if(moving===lastMoving && time>=lastTime && slice>0 && lastFocus.distanceToSquared(focus)<36*36)return;
    slice=moving?(compact?1/24:1/36):.30;lastTime=time;lastMoving=moving;lastFocus.copy(focus);
    const t=moving?time:0;n=0;
    for(const area of areas){
      const d=point.set(area.site.focus.x,0,area.site.focus.z).distanceToSquared(focus);
      if(d>(compact?179:238)**2){if(time-area.launched>11)area.launched=-Infinity;continue;}
      if(area.floorBird)ground(area,t,focus,moving,driverSpeed);
      formation(area,t);if(n>=capacity)break;
    }
    mesh.count=n;mesh.visible=n>0;
    if(n){mesh.instanceMatrix.needsUpdate=true;mesh.morphTexture.needsUpdate=true;}
  }};
}
