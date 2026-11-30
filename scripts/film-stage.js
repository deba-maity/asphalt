import * as THREE from "three";
import { Reflector } from "three/addons/objects/Reflector.js";

// This photography set belongs only to the offline film. The game plays an
// ordinary MP4 and never creates the shadow map, PMREM or planar reflection.
export async function filmStage(renderer,scene) {
  const loader=new THREE.TextureLoader();
  const [crowd,asphalt]=await Promise.all([
    loader.loadAsync(new URL("./art/grid-crowd.webp",import.meta.url).href),
    loader.loadAsync(new URL("../src/architecture/asphalt.webp",import.meta.url).href),
  ]);
  crowd.colorSpace=asphalt.colorSpace=THREE.SRGBColorSpace;
  crowd.wrapS=THREE.RepeatWrapping;crowd.repeat.x=4;
  asphalt.wrapS=asphalt.wrapT=THREE.RepeatWrapping;asphalt.repeat.set(22,22);asphalt.anisotropy=4;
  scene.background=new THREE.Color(0x151c26);
  const set=new THREE.Group();scene.add(set);
  const matte=new THREE.MeshBasicMaterial({map:crowd,side:THREE.BackSide,toneMapped:false});
  matte.onBeforeCompile=shader=>{
    shader.vertexShader="varying float stageHeight;\n"+shader.vertexShader.replace("#include <uv_vertex>",
      "#include <uv_vertex>\nstageHeight=position.y+6.;vMapUv.y=clamp((stageHeight+2.085)/7.05,0.001,.999);");
    shader.fragmentShader="varying float stageHeight;\n"+shader.fragmentShader.replace("#include <map_fragment>",
      "#include <map_fragment>\ndiffuseColor.rgb=mix(diffuseColor.rgb,vec3(.007,.010,.017),smoothstep(4.1,7.6,stageHeight));");
  };
  const surround=new THREE.Mesh(new THREE.CylinderGeometry(11.2,11.2,20,96,1,true),matte);
  surround.position.y=6.;surround.rotation.y=.36;set.add(surround);
  const probe=new THREE.Scene();
  probe.background=new THREE.Color(0x222936);
  probe.add(surround.clone());
  function panel(color,p,width,height,brightness){
    const material=new THREE.MeshBasicMaterial({color,side:THREE.DoubleSide});material.color.multiplyScalar(brightness);
    const mesh=new THREE.Mesh(new THREE.PlaneGeometry(width,height),material);
    mesh.position.set(...p);mesh.lookAt(0,.7,0);probe.add(mesh);
  }
  panel(0xffc796,[-4,4.3,2.4],5,.50,5.2);panel(0x9fc6e1,[4,4,-5],5,.72,4.0);
  panel(0xff8778,[-1.7,2.4,-6],3,.30,2.6);
  const generator=new THREE.PMREMGenerator(renderer);
  const environment=generator.fromScene(probe,.015,.1,60);
  scene.environment=environment.texture;scene.environmentIntensity=.78;
  generator.dispose();
  const floor=new THREE.Mesh(new THREE.PlaneGeometry(80,80),new THREE.MeshStandardMaterial({
    map:asphalt,color:0xcad1d7,roughness:.48,metalness:.12,envMapIntensity:.45,
    bumpMap:asphalt,bumpScale:.019,
  }));
  floor.rotation.x=-Math.PI/2;floor.receiveShadow=true;set.add(floor);
  const reflector=new Reflector(new THREE.PlaneGeometry(40,40),{textureWidth:480,textureHeight:270,color:0xa1a9af,clipBias:.003});
  reflector.rotation.x=-Math.PI/2;reflector.position.y=.001;reflector.renderOrder=1;
  const wet=reflector.material;wet.transparent=true;wet.depthWrite=false;
  wet.uniforms.roadGrain={value:asphalt};
  wet.vertexShader=wet.vertexShader.replace("void main() {","varying vec2 roadUV;\nvoid main() {\nroadUV=uv*11.;");
  wet.fragmentShader="varying vec2 roadUV;\nuniform sampler2D roadGrain;\n"+wet.fragmentShader.replace(
    "vec4 base = texture2DProj( tDiffuse, vUv );",`float grain=texture2D(roadGrain,roadUV).g;
     vec4 proj=vUv;proj.xy+=vec2(dFdx(grain),dFdy(grain))*.04*proj.w;
     vec4 base=texture2DProj(tDiffuse,proj);`)
    .replace("#include <tonemapping_fragment>","gl_FragColor.a=clamp(.112+(.05-grain)*.71,.05,.14);\n#include <tonemapping_fragment>");
  set.add(reflector);
  renderer.shadowMap.enabled=true;renderer.shadowMap.type=THREE.PCFSoftShadowMap;
  scene.add(new THREE.HemisphereLight(0xcbcfda,0x56473d,.85));
  function lamp(color,intensity,p,shadow){
    const light=new THREE.DirectionalLight(color,intensity);light.position.set(...p);light.target.position.set(0,1,-2);
    set.add(light,light.target);
    if(shadow) {
      light.castShadow=true;light.shadow.mapSize.set(1024,1024);
      Object.assign(light.shadow.camera,{left:-8,right:8,top:7,bottom:-7,near:.25,far:22});
      light.shadow.bias=-.00035;light.shadow.normalBias=.013;
    }
  }
  lamp(0xffdbb3,2.05,[-4.4,5.8,3.6],true);lamp(0xb0d7ed,1.35,[4.7,3.8,-5],false);
  return set;
}
