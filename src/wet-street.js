import * as THREE from "three";
import {Reflector} from "three/addons/objects/Reflector.js";

const {smoothstep:smooth,clamp}=THREE.MathUtils;

function puddles(){
  const shader=Reflector.ReflectorShader;
  const uniforms={...shader.uniforms,clock:{value:0},tracks:{value:new THREE.Vector2()}};
  const geometry=new THREE.PlaneGeometry(27,19);
  const mirror=new Reflector(geometry,{textureWidth:384,textureHeight:216,multisample:0,clipBias:.004,
    shader:{uniforms,vertexShader:shader.vertexShader.replace("void main()", "varying vec2 street; void main()")
      .replace("vUv = textureMatrix","street=(modelMatrix*vec4(position,1.)).xz; vUv = textureMatrix"),
    fragmentShader:`
      uniform sampler2D tDiffuse;
      uniform float clock;
      uniform vec2 tracks;
      varying vec4 vUv;
      varying vec2 street;
      float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
      float noise(vec2 p){
        vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
        return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
      }
      void main(){
        vec2 p=street;float edge=noise(p*vec2(.58,1.15))+.26*noise(p*vec2(2.,4.9));
        float mask=smoothstep(.48,.73,edge);
        float margin=1.-smoothstep(.75,1.,max(abs(p.x)/13.,abs(p.y)/9.));
        if(mask*margin<.025)discard;
        vec2 cell=p*vec2(.52,.97);vec2 id=floor(cell);
        vec2 offset=fract(cell)-vec2(.24+.51*hash(id),.24+.51*hash(id+4.));
        float age=fract(clock*.62+hash(id+9.));
        float d=length(offset),ring=sin((d-age*.49)*66.)*exp(-abs(d-age*.49)*23.)*(1.-age);
        float wheelDist=length((p-tracks)*vec2(.65,1.6));
        float wake=sin(16.*wheelDist-10.*clock)*exp(-2.1*wheelDist);
        vec2 uv=vUv.xy/vUv.w;
        uv+=vec2((noise(p*5.2)-.5)*.0035,(ring+wake)*.003+(noise(p*vec2(9.,22.))-.5)*.006);
        vec3 reflected=texture2D(tDiffuse,uv).rgb*.62+texture2D(tDiffuse,uv+vec2(.0018,.006)).rgb*.38;
        gl_FragColor=vec4(reflected,mask*margin*(.27+.17*edge));
        #include <tonemapping_fragment>
        #include <colorspace_fragment>
      }`},
  });
  mirror.rotation.x=-Math.PI/2;mirror.position.y=.001;
  mirror.material.transparent=true;mirror.material.depthWrite=false;mirror.renderOrder=.5;
  return mirror;
}

// Emit from the ground contact patches. Every droplet is a function of shot
// time, so seeking, replay and a slow frame produce the same fan of water.
export function wetStreet(group,car,rival,withMirror){
  const mirror=withMirror?puddles():null;
  if(mirror)group.add(mirror);
  const jets=[];
  const point=new THREE.Vector3();
  for(const [lane,vehicle] of [car,rival].entries()){
    if(!vehicle)continue;
    vehicle.updateWorldMatrix(true,true);
    const wheels=(vehicle.userData.wheels??[]).filter(w=>!w.lod);
    for(const wheel of wheels){
      wheel.pivot.getWorldPosition(point);vehicle.worldToLocal(point);
      jets.push({lane,x:point.x,z:point.z});
    }
  }
  const perWheel=23,count=jets.length*perWheel;
  const geometry=new THREE.BufferGeometry(),coords=new Float32Array(count*3),sizes=new Float32Array(count),alphas=new Float32Array(count);
  geometry.setAttribute("position",new THREE.BufferAttribute(coords,3).setUsage(THREE.DynamicDrawUsage));
  geometry.setAttribute("radius",new THREE.BufferAttribute(sizes,1));
  geometry.setAttribute("opacity",new THREE.BufferAttribute(alphas,1).setUsage(THREE.DynamicDrawUsage));
  const water=new THREE.ShaderMaterial({transparent:true,depthWrite:false,uniforms:{screen:{value:600}},
    vertexShader:`attribute float radius,opacity;uniform float screen;varying float strength;
      void main(){vec4 eye=modelViewMatrix*vec4(position,1.);gl_Position=projectionMatrix*eye;
      gl_PointSize=clamp(radius*screen/max(.4,-eye.z),1.1,22.);strength=opacity;}`,
    fragmentShader:`varying float strength;void main(){float d=length(gl_PointCoord-.5)*2.;
      float a=(1.-smoothstep(.12,1.,d))*strength;
      if(a<.004)discard;gl_FragColor=vec4(.64,.73,.78,a);
      #include <tonemapping_fragment>
      #include <colorspace_fragment>
      }`});
  const spray=new THREE.Points(geometry,water);spray.renderOrder=3;spray.frustumCulled=false;group.add(spray);
  const seed=i=>{const a=Math.sin(i*127.1+13.93)*43758.545;return a-Math.floor(a);};
  const drops=Array.from({length:count},(_,i)=>{
    const flight=.18+.29*seed(i+74);
    sizes[i]=.011+.061*seed(i+57)**2;
    return {lag:seed(i+22),flight,vx:.31+2.62*seed(i+45),vz:.21+1.48*seed(i+97),vy:1.4+2.12*seed(i+18)};
  });
  return {
    draw(t,{opening,launch,arrival,mirrorVisible,reduced,height}){
      if(mirror){
        mirror.visible=mirrorVisible;mirror.material.uniforms.clock.value=reduced?0:t;
        mirror.material.uniforms.tracks.value.set(car.position.x+.72,car.position.z+.66);
      }
      spray.visible=opening?launch>.08:arrival>.12 && arrival<2.05;
      if(!spray.visible)return;
      water.uniforms.screen.value=height;
      jets.forEach((jet,j)=>{
        const lane=jet.lane,clock=opening?Math.max(0,launch-lane*.07):arrival;
        for(let n=0;n<perWheel;n++){
          const i=j*perWheel+n,d=drops[i],age=((clock/d.flight+d.lag)%1)*d.flight,born=clock-age;
          const ingress=clamp(born/3.05,0,1),travel=opening?(lane?4.1:4.55)*Math.max(0,born)**2:5.65*smooth(ingress,0,1);
          const origin=(opening?(lane?1.55:1.05):5.8)-travel;
          const speed=opening?Math.min(1,born*1.47):Math.min(1,ingress*5)*(1-smooth(ingress,.38,.8));
          coords[i*3]=origin+jet.z+age*d.vx*speed;
          coords[i*3+1]=.035+Math.max(0,age*(d.vy*speed-4.905*age));
          coords[i*3+2]=(lane?4.05:car.position.z)-jet.x-Math.sign(jet.x)*age*d.vz*speed;
          alphas[i]=born<0?0:.60*Math.max(0,speed)*(1-age/d.flight)**.72;
        }
      });
      geometry.attributes.position.needsUpdate=true;geometry.attributes.opacity.needsUpdate=true;
    },
    dispose(){geometry.dispose();water.dispose();mirror?.geometry.dispose();mirror?.dispose();}
  };
}
