import * as THREE from "three";
import {crowdSheet,outfits} from "./crowd-sheets.js";

const vertex=`attribute vec3 crowdState;
varying vec2 frameUv;varying float viewRow;varying float phase;varying vec3 shade;
void main(){
 vec3 center=(modelMatrix*instanceMatrix*vec4(0.,0.,0.,1.)).xyz;
 vec3 eye=normalize(vec3(cameraPosition.x-center.x,0.,cameraPosition.z-center.z));
 vec3 right=vec3(eye.z,0.,-eye.x);
 vec3 forward=normalize(mat3(modelMatrix)*vec3(sin(crowdState.x),0.,cos(crowdState.x)));
 vec3 across=vec3(forward.z,0.,-forward.x);
 float angle=atan(dot(eye,across),dot(eye,forward))*.159154943;
 viewRow=mod(floor(angle*8.+.5)+8.,8.);phase=crowdState.y;shade=instanceColor;
 vec3 p=center+right*(position.x*1.54*crowdState.z)+vec3(0.,(position.y*2.44+1.08)*crowdState.z,0.);
 frameUv=uv;gl_Position=projectionMatrix*viewMatrix*vec4(p,1.);
 if(distance(cameraPosition,center+vec3(0.,1.40,0.))<1.38)gl_Position=vec4(2.,2.,2.,1.);
}`;
const fragment=`uniform sampler2D sheet;uniform float clock,cheer;varying vec2 frameUv;varying float viewRow,phase;varying vec3 shade;
void main(){
 float response=smoothstep(phase*.36,phase*.36+.20,cheer);
 float age=clock*(.71+phase*.26)+phase;
 float f=floor(fract(age)*16.);
 vec2 inset=mix(vec2(.007,.004),vec2(.993,.996),frameUv);
 vec2 base=vec2((f+inset.x)/16.,(15.-viewRow+inset.y)/16.);
 vec4 c;
 if(response<=0.)c=texture2D(sheet,base);
 else if(response>=1.)c=texture2D(sheet,base-vec2(0.,.5));
 else c=mix(texture2D(sheet,base),texture2D(sheet,base-vec2(0.,.5)),response);
 if(c.a<.37)discard;gl_FragColor=vec4(c.rgb*shade,1.);
 #include <colorspace_fragment>
}`;

// Each strip is a sixteen-frame rig performance photographed from eight bearings.
// All spectators sharing a wardrobe render in one draw, even on the lowest setting.
function contactShadows(positions){
  const geometry=new THREE.PlaneGeometry(1,1);geometry.rotateX(-Math.PI/2);
  const shadow=new THREE.ShaderMaterial({
    transparent:true,depthWrite:false,
    vertexShader:`varying vec2 sole;void main(){sole=uv-.5;gl_Position=projectionMatrix*modelViewMatrix*instanceMatrix*vec4(position,1.);}`,
    fragmentShader:`varying vec2 sole;void main(){
      float left=length((sole-vec2(-.15,.02))*vec2(3.2,2.4)),right=length((sole-vec2(.15,-.02))*vec2(3.2,2.4));
      float contact=.29*(1.-smoothstep(.04,.92,min(left,right)))+.14*(1.-smoothstep(.12,.51,length(sole)));
      gl_FragColor=vec4(.036,.032,.043,contact);
      #include <colorspace_fragment>
    }`,
  });
  const mesh=new THREE.InstancedMesh(geometry,shadow,positions.length),mark=new THREE.Object3D();
  for(const [i,p] of positions.entries()){
    mark.position.set(p.x,(p.y??0)+.015,p.z);
    mark.rotation.y=p.yaw;mark.scale.set(.82,1,.59);mark.updateMatrix();mesh.setMatrixAt(i,mark.matrix);
  }
  mesh.name="Spectator foot shadows";mesh.computeBoundingSphere();return mesh;
}

export function raceSideline(parent,positions,renderer){
  const group=new THREE.Group();parent.add(group);
  const clock={value:0},cheer={value:0},meshes=[],textures=[];
  const contact=contactShadows(positions);group.add(contact);
  const dummy=new THREE.Object3D(),pending=[],ready=[];let closed=false;
  for(const [outfit,wardrobe] of outfits.entries()){
    const people=positions.filter((_,i)=>i%outfits.length===outfit);if(!people.length)continue;
    const geometry=new THREE.PlaneGeometry(1,1);
    const state=new Float32Array(people.length*3);geometry.setAttribute("crowdState",new THREE.InstancedBufferAttribute(state,3));
    const material=new THREE.ShaderMaterial({uniforms:{clock,cheer,sheet:{value:null}},vertexShader:vertex,fragmentShader:fragment});
    const mesh=new THREE.InstancedMesh(geometry,material,people.length);
    for(const [i,p] of people.entries()){
      const variation=Math.abs(Math.sin(i*31.71+outfit*17.3)),height=.90+variation*.17;
      dummy.position.set(p.x,p.y||0,p.z);dummy.updateMatrix();mesh.setMatrixAt(i,dummy.matrix);
      mesh.setColorAt(i,new THREE.Color(.86+variation*.14,.85+Math.abs(Math.cos(i+outfit))*.14,.86+.14*(1-variation)));
      state.set([p.yaw,variation,height],i*3);
    }
    mesh.computeBoundingSphere();mesh.boundingSphere.radius+=2.4;
    mesh.visible=false;group.add(mesh);meshes.push(mesh);
    pending.push(crowdSheet(wardrobe,renderer).then(lease=>{
      if(closed){lease.release();return;}
      textures.push(lease);material.uniforms.sheet.value=lease.texture;ready.push(mesh);
    }));
  }
  return {group,ready:Promise.allSettled(pending),reveal(){for(const mesh of ready)mesh.visible=true;ready.length=0;},update(time,energy){
      clock.value=time;cheer.value=energy;
      if(ready.length)ready.shift().visible=true;
    },
    dispose(){closed=true;ready.length=0;group.removeFromParent();contact.dispose();contact.geometry.dispose();contact.material.dispose();for(const m of meshes){m.dispose();m.geometry.dispose();m.material.dispose();}for(const lease of textures)lease.release();}};
}

export function roadSpectators(){
  const places=[];
  for(let i=0;i<38;i++){
    const side=i%2?1:-1,z=-19+Math.floor(i/2)*1.51+.38*Math.cos(i*3.8);
    const yaw=-side*Math.PI/2+.38*Math.sin(i*5.2);
    places.push({x:side*(10.45+.58*Math.sin(i*1.91)),z,yaw});
    if(i%5!==0)places.push({x:side*(11.57+.50*Math.cos(i*1.64)),z:z+.61,yaw:yaw+.31*Math.sin(i*1.84)});
  }
  return places;
}

// The opposite sidewalk is a clean location plate. Put the people in
// front of its windows so they move against the building as the camera travels.
export function curbSpectators(){
  const people=[];
  for(const [x,z,count] of [[-11.9,11.94,4],[-7.1,11.42,5],[-2.46,12.23,3],[2.47,11.62,5],[7.42,12.06,4],[11.32,11.49,3]]){
    for(let i=0;i<count;i++){
      const angle=i*2.36+x*.31;
      people.push({x:x+Math.sin(angle)*1.07,z:z+.54*Math.cos(angle),yaw:Math.PI+.72*Math.sin(angle)});
    }
  }
  return people;
}

export function pubSpectators(){
  const places=[];
  for(const [x,z,yaw] of [[6.35,-7.14,-.23],[1.04,-5.34,1.18],[6.65,-4.71,-.73],[7.1,-3.85,-1.22],[-1.81,-5.04,.72]])places.push({x,z,yaw});
  for(let i=0;i<24;i++){
    const near=i%2===0,x=-4.8-Math.floor(i/2)*.82+.23*Math.cos(i*3.6);
    places.push({x,z:(near?-.92:5.95)+.43*Math.sin(i*4.1),yaw:(near?0:Math.PI)+.34*Math.sin(i*2.82)});
  }
  return places;
}
