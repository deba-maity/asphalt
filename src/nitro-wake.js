import * as THREE from "three";

const samples=21, outlets=4, step=1/60;

function speedStreaks(scene){
  const geometry=new THREE.InstancedBufferGeometry().copy(new THREE.PlaneGeometry(1,1));
  const traits=[];
  for(let n=0;n<26;n++)traits.push((n%2?1:-1)*(.78+.18*Math.abs(Math.sin(n*31.3))),Math.sin(n*2.15)*.89,(n*.61803)%1);
  geometry.setAttribute("streak",new THREE.InstancedBufferAttribute(new Float32Array(traits),3));geometry.instanceCount=26;
  const uniforms={pressure:{value:0},clock:{value:0}};
  const material=new THREE.ShaderMaterial({transparent:true,depthTest:false,depthWrite:false,toneMapped:false,blending:THREE.AdditiveBlending,uniforms,
    vertexShader:`attribute vec3 streak;uniform float clock,pressure;varying vec2 v;varying float fade;
      void main(){float u=fract(streak.z+clock*(.65+.45*streak.z));vec2 axis=streak.xy;
      vec2 across=normalize(vec2(-axis.y,axis.x));float r=.70+.56*u;
      vec2 p=axis*(r+position.y*(.045+.14*pressure)*u)+across*position.x*(.001+.0013*u);
      gl_Position=vec4(p.x,p.y+.045,0.,1.);v=uv;fade=sin(u*3.14159);}`,
    fragmentShader:`varying vec2 v;varying float fade;uniform float pressure;void main(){
      float a=sin(3.14159*v.x)*sin(3.14159*v.y)*fade*pressure*.62;
      gl_FragColor=vec4(mix(vec3(.28,.53,.85),vec3(.87,.95,1.),v.y),a);}`});
  const mesh=new THREE.Mesh(geometry,material);mesh.visible=false;mesh.frustumCulled=false;mesh.renderOrder=50;scene.add(mesh);
  return {update(dt,charge,speed,reduced){uniforms.clock.value+=dt*(.65+.55*charge);
    uniforms.pressure.value=THREE.MathUtils.smoothstep(charge,.40,.98)*THREE.MathUtils.smoothstep(speed,9,28);
    mesh.visible=!reduced && uniforms.pressure.value>.005;},dispose(){mesh.removeFromParent();geometry.dispose();material.dispose();}};
}

// Keep a short history at each exhaust. Turning the car leaves a curved trail
// in the road's frame of reference, including for side-mounted bike exhausts.
export function nitroWake(scene){
  const streaks=speedStreaks(scene);
  const lanes=Array.from({length:outlets},()=>Array.from({length:samples},()=>new THREE.Vector3()));
  const count=outlets*samples*2,geometry=new THREE.BufferGeometry();
  const position=new THREE.Float32BufferAttribute(new Float32Array(count*3),3).setUsage(THREE.DynamicDrawUsage);
  const uv=new THREE.Float32BufferAttribute(new Float32Array(count*2),2),indices=[];
  for(let k=0;k<outlets;k++)for(let j=0;j<samples;j++){
    const i=2*(k*samples+j);uv.setXY(i,0,j/(samples-1));uv.setXY(i+1,1,j/(samples-1));
    if(j<samples-1)indices.push(i,i+1,i+2,i+1,i+3,i+2);
  }
  geometry.setAttribute("position",position);geometry.setAttribute("uv",uv);geometry.setIndex(indices);
  const material=new THREE.ShaderMaterial({transparent:true,depthWrite:false,side:THREE.DoubleSide,blending:THREE.AdditiveBlending,
    uniforms:{charge:{value:0}},
    vertexShader:"varying vec2 v;void main(){v=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}",
    fragmentShader:`varying vec2 v;uniform float charge;void main(){
      float core=1.-abs(v.x*2.-1.);float fade=1.-smoothstep(0.,.18+.82*charge,v.y);
      vec3 color=mix(vec3(.13,.79,1.),vec3(.54,.21,.96),smoothstep(.06,.92,v.y));
      color=mix(color,vec3(.53,.86,1.),.55*pow(core,5.)*(1.-v.y));
      gl_FragColor=vec4(color,charge*fade*smoothstep(0.,.78,core)*.68);
      #include <colorspace_fragment>
    }`});
  const mesh=new THREE.Mesh(geometry,material);mesh.visible=false;mesh.frustumCulled=false;scene.add(mesh);
  const at=new THREE.Vector3();let length=0,elapsed=0,head=0;
  return {
    sample(actor,dt,reduced){
      const charge=actor.nitroPressure||0,flames=actor.mesh.userData.flames||[];
      streaks.update(dt,charge,Math.abs(actor.speed),reduced);
      if(reduced || charge<.012 || !flames.length){mesh.visible=false;length=0;elapsed=0;return;}
      elapsed+=dt;
      if(length && elapsed+1e-7<step)return;
      elapsed%=step;head=(head+1)%samples;
      const used=Math.min(flames.length,outlets);let reset=!length;
      for(let k=0;k<used;k++){
        const f=flames[k],lane=lanes[k];at.set(f.position.x,f.position.y,f.userData.nozzleZ);f.parent.localToWorld(at);
        if(length && lane[(head+samples-1)%samples].distanceToSquared(at)>100)reset=true;
        if(reset)for(const sample of lane)sample.copy(at);
        lane[head].copy(at);
      }
      length=reset?1:Math.min(samples,length+1);const yaw=actor.mesh.rotation.y;
      const reach=2.1+4.3*charge;
      for(let k=0;k<used;k++)for(let j=0;j<samples;j++){
        const p=lanes[k][(head-Math.min(j,length-1)+samples)%samples],w=(.046+.065*charge)*(1-.69*j/(samples-1));
        const x=Math.cos(yaw)*w,z=-Math.sin(yaw)*w,i=2*(k*samples+j);
        const trail=Math.min(1,lanes[k][head].distanceTo(p)/reach);uv.setY(i,trail);uv.setY(i+1,trail);
        position.setXYZ(i,p.x-x,p.y+.025,p.z-z);position.setXYZ(i+1,p.x+x,p.y+.025,p.z+z);
      }
      position.needsUpdate=true;uv.needsUpdate=true;geometry.setDrawRange(0,used*(samples-1)*6);material.uniforms.charge.value=charge;
      mesh.visible=length>1;
    },
    dispose(){streaks.dispose();mesh.removeFromParent();geometry.dispose();material.dispose();}
  };
}
