import * as THREE from "three";
import { districtSize } from "./data.js";
const full=new URL("./architecture/avenue.webp",import.meta.url).href;
const compact=new URL("./architecture/avenue-compact.webp",import.meta.url).href;

// A single projected light field for the street, sidewalks and building feet.
// The wet glints use the granular road albedo. No reflection camera or extra
// real-time light is created on a player's device.
export function installStreetLighting(world) {
  const field=new THREE.TextureLoader().load(world.lowPower?compact:full);
  field.colorSpace=THREE.NoColorSpace;
  world.textures.push(field);
  world.streetLighting.irradiance=field;
  function apply(material,gain,road=false) {
    if(!material) return;
    const previous=material.onBeforeCompile, previousKey=material.customProgramCacheKey();
    material.onBeforeCompile=function(shader,renderer){
      previous.call(this,shader,renderer);
      shader.uniforms.avenueLight={value:field};
      shader.uniforms.avenueGain={value:gain};
      shader.vertexShader="varying vec3 pavementWorld;\n"+shader.vertexShader.replace("#include <project_vertex>",`
        #include <project_vertex>
        vec4 lampPoint=vec4(transformed,1.);
        #ifdef USE_INSTANCING
          lampPoint=instanceMatrix*lampPoint;
        #endif
        pavementWorld=(modelMatrix*lampPoint).xyz;
      `);
      shader.fragmentShader="uniform sampler2D avenueLight; uniform float avenueGain; varying vec3 pavementWorld;\n"+
        shader.fragmentShader.replace("#include <lights_fragment_end>",`#include <lights_fragment_end>
          vec2 lightUV=vec2(.5+pavementWorld.x/${districtSize}.,.5-pavementWorld.z/${districtSize}.);
          vec3 streetLight=texture2D(avenueLight,lightUV).rgb;
          float streetReach=1.-smoothstep(2.2,9.5,pavementWorld.y);
          reflectedLight.indirectDiffuse+=streetLight*(diffuseColor.rgb*4.8+vec3(.018))*avenueGain*streetReach;
          ${road ? `float grazing=pow(1.-clamp(dot(normal,normalize(vViewPosition)),0.,1.),2.);
            float aggregate=dot(diffuseColor.rgb,vec3(.3,.58,.12));
            reflectedLight.indirectSpecular+=streetLight*(.013+.17*grazing)*smoothstep(.009,.073,aggregate)*streetReach;` : ""}
        `);
    };
    material.customProgramCacheKey=()=>previousKey+"/avenue/"+(road?"gloss":"diffuse");
    material.needsUpdate=true;
  }
  apply(world.roadMat,1.06,true);
  apply(world.sidewalkMat,.88);
  apply(world.roadEdgeMat,.85);
  apply(world.groundMat,.73);
  for(const surface of new Set([...world.cityMats.facade,world.cityMats.storefront,world.cityMats.towerGlass,world.cityMats.towerStone])) apply(surface,.71);
}
