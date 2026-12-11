import * as THREE from "three";
import {districtTexture} from "./district-images.js";

const officeURL = new URL("./architecture/office.webp", import.meta.url).href;
const hotelURL = new URL("./architecture/hotel.webp", import.meta.url).href;
const shopURL = new URL("./architecture/shops.webp", import.meta.url).href;

function surfaceTexture(url) {
  const texture = districtTexture(url, "#37363b");
  texture.colorSpace = THREE.SRGBColorSpace;
  texture.wrapS = texture.wrapT = THREE.RepeatWrapping;
  texture.anisotropy = 2;
  return texture;
}

// Set window spacing in metres. A wide hotel or a short podium gets more or
// fewer bays without stretching all of its windows to the building's shape.
// Each wall and its lit rooms share one texture lookup and one draw surface.
export function facadeMaterials(world) {
  const office = surfaceTexture(officeURL);
  const hotel = surfaceTexture(hotelURL);
  const shop = surfaceTexture(shopURL);
  const party = surfaceTexture(new URL("./architecture/party-wall.webp",import.meta.url).href);

  function facade(texture, width, height, tint, light, shopfront = false, metric = false, distant = false) {
    const windowDepth=texture===office && !world.lowPower && !distant;
    const surface = world.material({ map: texture, color: tint, roughness: .67, metalness: .12 });
    surface.onBeforeCompile = shader => {
      const sightline=windowDepth ? "varying vec3 facadeSight;\n" : "";
      shader.uniforms.facadePeriod = { value: new THREE.Vector2(width, height) };
      shader.uniforms.facadeInterior = { value: light };
      shader.uniforms.facadeShop = { value: shopfront ? 1 : 0 };
      shader.uniforms.facadeMetric = { value: Number(metric) };
      shader.vertexShader = sightline + "uniform vec2 facadePeriod; uniform float facadeShop, facadeMetric; varying float facadeWall;\n" +
        shader.vertexShader.replace("#include <uv_vertex>", `#include <uv_vertex>
          mat4 facadeModel = modelMatrix;
          #ifdef USE_INSTANCING
            facadeModel *= instanceMatrix;
          #endif
          vec3 span = vec3(length(facadeModel[0].xyz), length(facadeModel[1].xyz), length(facadeModel[2].xyz));
          float breadth = mix(span.x, span.z, abs(normal.x));
          float seed = fract(dot(floor(facadeModel[3].xz), vec2(.137, .319)));
          facadeWall = 1.0 - smoothstep(.55, .90, abs(normal.y));
          vMapUv.x = uv.x * max(.17, breadth / facadePeriod.x) + floor(seed * 8.0) / 8.0;
          vMapUv.y = mix((facadeModel[3].y + position.y * span.y) / facadePeriod.y, uv.y, facadeShop);
          if(facadeMetric>.5) vMapUv=uv+vec2(floor(seed*8.)/8.,0.);
          ${windowDepth ? `vec3 worldNormal=normalize(mat3(facadeModel)*normal);
            vec3 tangent=cross(vec3(0.,1.,0.),worldNormal);
            tangent*=inversesqrt(max(.0001,dot(tangent,tangent)));
            vec3 sight=cameraPosition-(facadeModel*vec4(position,1.)).xyz;
            facadeSight=vec3(dot(sight,tangent),sight.y,dot(sight,worldNormal));` : ""}

        `);
      shader.fragmentShader = sightline + "uniform float facadeInterior; varying float facadeWall;\n" +
        shader.fragmentShader.replace("#include <map_fragment>", `
          vec2 facadeUV=vMapUv;
          ${windowDepth ? `// Keep the structural mullions in place while the room behind
            // each of the eight-by-six panes shifts against the viewing angle.
            vec2 cell=fract(facadeUV*vec2(8.,6.));
            vec2 edge=min(cell,1.-cell);
            float distanceFade=1.-smoothstep(36.,93.,length(facadeSight));
            float pane=smoothstep(.045,.16,edge.x)*smoothstep(.095,.20,edge.y)*facadeWall*distanceFade;
            vec2 travel=clamp(facadeSight.xy/max(2.,abs(facadeSight.z)),vec2(-1.5),vec2(1.5));
            facadeUV-=travel*vec2(.010,.008)*pane;` : ""}
          vec3 cladding = texture2D(map, facadeUV).rgb;
          diffuseColor.rgb *= mix(vec3(.12, .145, .155), cladding, facadeWall);
        `).replace("#include <emissivemap_fragment>", `#include <emissivemap_fragment>
          float lightLevel = dot(cladding, vec3(.299, .587, .114));
          totalEmissiveRadiance += cladding * smoothstep(.026, .36, lightLevel) * facadeInterior * facadeWall;
        `);
      if(windowDepth)shader.fragmentShader=shader.fragmentShader.replace("#include <roughnessmap_fragment>",
        "#include <roughnessmap_fragment>\nroughnessFactor=mix(roughnessFactor,.245,pane);");
    };
    surface.customProgramCacheKey = () => windowDepth?"meridian-recessed-glass-v1":"meridian-photo-facade-v1";
    return surface;
  }
  const curtain = facade(office, 21.6, 20.1, 0xc8d4da, 1.0);
  const masonry = facade(hotel, 23.2, 19.2, 0xdad4c8, .83);
  return {
    curtain, masonry,
    party:facade(party,13.8,12.5,0xbbada0,0),
    rooms:world.material({map:hotel,emissiveMap:hotel,emissive:0xf8d6a7,emissiveIntensity:.80,roughness:.32,metalness:.19}),
    towerGlass:facade(office,21.6,20.1,0xaebfc9,.97,false,true),
    towerStone:facade(hotel,23.2,19.2,0xc8baa5,.80,false,true),
    bronze: facade(hotel, 23.2, 20.4, 0xc3b2a3, .80),
    blue: facade(office, 23.2, 21.0, 0xaabecb, .84),
    shops: facade(shop, 18.4, 4.0, 0xd9d5c6, .95, true),
    horizon: facade(office, 22.4, 21.6, 0x798995, .48,false,false,true),
  };
}
