import * as THREE from "three";

export function makeSignalFlag() {
  const group = new THREE.Group();
  const pole = new THREE.Mesh(new THREE.CylinderGeometry(.014,.014,1.28,8),new THREE.MeshStandardMaterial({color:0xc5c9cc,metalness:.57,roughness:.4}));
  pole.position.y=.42;
  group.add(pole);
  const clock = {value:0}, checkers = {value:1};
  const cloth = new THREE.MeshBasicMaterial({color:0xfff9ed,side:THREE.DoubleSide,toneMapped:false});
  cloth.onBeforeCompile = shader => {
    shader.uniforms.flagClock = clock;
    shader.uniforms.flagCheckers = checkers;
    shader.vertexShader = "uniform float flagClock; varying vec2 flagUV;\n"+shader.vertexShader.replace(
      "#include <begin_vertex>",`#include <begin_vertex>
      flagUV = uv;
      float reach = 1.0-uv.x;
      float phase=flagClock*7.0-reach*8.0+uv.y*.85;
      transformed.z += reach*(.15*sin(phase)+.045*sin(phase*1.65));
      transformed.y -= reach*(.10+.055*cos(phase));`);
    shader.fragmentShader = "uniform float flagCheckers; varying vec2 flagUV;\n"+shader.fragmentShader.replace(
      "#include <color_fragment>",`#include <color_fragment>
      float tile = mod(floor(flagUV.x*8.0)+floor(flagUV.y*5.0),2.0);
      diffuseColor.rgb *= 1.0-.978*tile*flagCheckers;
      diffuseColor.rgb *= .85+.15*cos((1.-flagUV.x)*6.+flagUV.y*3.5);`);
  };
  const fabric = new THREE.Mesh(new THREE.PlaneGeometry(1.08,.63,20,9),cloth);
  fabric.name="Signal flag";
  fabric.position.set(-.54,.72,0);
  group.add(fabric);
  return {group,fabric,clock,checkers,set(signal,time){
    clock.value=time;
    checkers.value=Number(signal==="checkered");
    cloth.color.setHex(signal==="green"?0x67e997:0xfff9ed);
    fabric.visible=signal!=="furled";
  },dispose(){
    for(const mesh of [pole,fabric]){mesh.geometry.dispose();mesh.material.dispose();}
  }};
}
