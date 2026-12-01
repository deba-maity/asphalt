import * as THREE from "three";
import {districtTexture,surfaces} from "./district-images.js";

// The road skirts two bays. Keeping the coast in world coordinates gives the
// hotels, sand and foam the same shoreline at every draw distance.
export function coastBank(x, side) {
  const reach = Math.abs(x);
  if (side < 0) {
    // The tidal inlet passes under the causeway between its two cable pylons.
    const inlet = 91 * Math.exp(-(((x - 100) / 185) ** 4));
    return -288 + inlet + 108 * THREE.MathUtils.smoothstep(reach, 680, 1200) + 6 * Math.sin(x * .012);
  }
  const headland = 190 * Math.exp(-(((x - 75) / 390) ** 2));
  return 340 + headland - 90 * THREE.MathUtils.smoothstep(reach, 900, 1250) + 9 * Math.sin(x * .011);
}

export function isOpenWater(x, z) {
  return z < coastBank(x, -1) || z > coastBank(x, 1);
}

// The stepped northern quay follows the two crane berths. Its nearest
// point still leaves the entire Ironpoint circuit and shortcuts on land.
export function quayEdge(x) {
  const t = THREE.MathUtils.smoothstep(x, -215, -75);
  return -279 - 33 * t;
}

function shoreGeometry(harbor) {
  const positions = [],
    uvs = [],
    indices = [];
  for (const side of harbor ? [-1] : [-1, 1]) {
    const start = positions.length / 3;
    for (let i = 0; i <= 160; i++) {
      const x = (i - 80) * 18;
      const bank = harbor ? quayEdge(x) : coastBank(x, side);
      for (const offset of [0, 690]) {
        positions.push(x, -.245, bank + side * offset);
        uvs.push(x, offset);
      }
      if (i < 160) {
        const n = start + i * 2;
        if (side > 0) indices.push(n, n + 1, n + 2, n + 2, n + 1, n + 3);
        else indices.push(n, n + 2, n + 1, n + 2, n + 3, n + 1);
      }
    }
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute(
    "position",
    new THREE.Float32BufferAttribute(positions, 3),
  );
  geometry.setAttribute("uv", new THREE.Float32BufferAttribute(uvs, 2));
  geometry.setIndex(indices);
  geometry.computeVertexNormals();
  return geometry;
}

// A raised belt of dry dune sand tapers into a darker wet strand. Keep the
// crest low where the bank reaches a route or where the causeway meets land.
function addBeach(world) {
  const dry=districtTexture(surfaces.sand,"#baa98e");
  const wet=districtTexture(surfaces.wetSand,"#968574");
  for(const texture of [dry,wet]){
    texture.colorSpace=THREE.SRGBColorSpace;
    texture.wrapS=texture.wrapT=THREE.MirroredRepeatWrapping;
    texture.anisotropy=world.lowPower?2:4;
  }
  world.textures.push(wet);
  const material=world.material({map:dry,roughness:.94});
  material.onBeforeCompile=shader=>{
    shader.uniforms.wetSand={value:wet};
    shader.fragmentShader="uniform sampler2D wetSand;\n"+shader.fragmentShader;
    shader.fragmentShader=shader.fragmentShader.replace("#include <map_fragment>",`
      vec2 uvSand = vMapUv;
      vec3 sand = texture2D(map,uvSand).rgb;
      vec3 damp = texture2D(wetSand,uvSand*.78).rgb;
      float tideLine = smoothstep(-3.9,-.6,uvSand.y*3.4 + .55*sin(uvSand.x*.52));
      diffuseColor.rgb *= mix(sand,damp*.86,tideLine);
    `);
  };
  const positions=[],uvs=[],indices=[];
  const bands=[[-26,-.344,0],[-19,-.20,.54],[-14,-.11,1],[-9,-.12,.43],[-5,-.15,.09],[-1,-.216,0],[2,-.32,0]];
  for(const side of [-1,1]){
    const begin=positions.length/3;
    for(let i=0;i<=160;i++){
      const x=(i-80)*18,bank=coastBank(x,side),middle={x,z:bank-side*14};
      const crest=world.clearForRoadside(middle,30)&&!world.nearCrossStreet(middle,27)
        ? .72+.62*Math.sin(x*.023+side)+.24*Math.cos(x*.057) : 0;
      for(let j=0;j<bands.length;j++){
        const [offset,floor,lift]=bands[j],z=bank+side*offset;
        positions.push(x,floor+Math.max(0,crest)*lift,z);uvs.push(x/3.4,offset/3.4);
        if(i===160 || j===bands.length-1)continue;
        const a=begin+i*bands.length+j,b=a+bands.length;
        if(side>0)indices.push(a,a+1,b,b,a+1,b+1);else indices.push(a,b,a+1,b,b+1,a+1);
      }
    }
  }
  const geometry=world.trackGeometry(new THREE.BufferGeometry());
  geometry.setAttribute("position",new THREE.Float32BufferAttribute(positions,3));
  geometry.setAttribute("uv",new THREE.Float32BufferAttribute(uvs,2));
  geometry.setIndex(indices);geometry.computeVertexNormals();
  const mesh=new THREE.Mesh(geometry,material);mesh.name="Azure Run beaches";world.group.add(mesh);
}

export function addCoastWater(world) {
  const harbor=world.map.id==="dock";
  if(!harbor)addBeach(world);
  const uniforms = THREE.UniformsUtils.merge([
    THREE.UniformsLib.fog,
    {
      tide: { value: 0 },
      deep: { value: new THREE.Color(harbor ? "#374d58" : "#397a8a") },
      shore: { value: new THREE.Color(harbor ? "#66757a" : "#69aaab") },
      breaker: { value: harbor ? 0.07 : 1 },
      foam: { value: new THREE.Color("#cfdbcc") },
    },
  ]);
  // Share the same panoramic photograph that illuminates the district.
  // Keeping the texture object preserves the cold-load swatch-to-photo swap.
  uniforms.horizon={value:world.skyPlate};
  const material = new THREE.ShaderMaterial({
    uniforms,
    fog: true,
    vertexShader: `
      #include <fog_pars_vertex>
      varying vec2 coast;
      varying vec3 waterPosition;
      void main() {
        coast = uv;
        waterPosition=(modelMatrix*vec4(position,1.0)).xyz;
        vec4 mvPosition = modelViewMatrix * vec4(position, 1.0);
        gl_Position = projectionMatrix * mvPosition;
        #include <fog_vertex>
      }`,
    fragmentShader: `
      #include <fog_pars_fragment>
      varying vec2 coast;
      varying vec3 waterPosition;
      uniform sampler2D horizon;
      uniform vec3 deep, shore, foam;
      uniform float tide, breaker;
      void main() {
        float chop = sin(coast.x * .115 + coast.y * .39 - tide * .8);
        float crest = sin(coast.x * .28 - coast.y * .64 - tide * .97 + chop);
        float edge = 4.2 + 1.4 * sin(coast.x * .06 + tide * .44) + .63 * chop;
        float wash = 1.0 - smoothstep(.4, 1.4, abs(coast.y - edge));
        vec3 water = mix(shore, deep, smoothstep(1.0, 40.0, coast.y));
        float nearDetail = 1.0 - smoothstep(.35, 1.3, fwidth(coast.y));
        water += vec3(.022, .026, .025) * (chop * .42 + pow(max(crest, 0.0), 7.0)) * nearDetail;
        vec3 view=normalize(cameraPosition-waterPosition);
        float swell=sin(coast.x*.047+coast.y*.075+tide*.72);
        float ripples=cos(coast.x*.36-coast.y*.29+tide*1.17);
        vec3 n=normalize(vec3((swell*.048+chop*.024*ripples)*nearDetail,1.0,(chop*.05+crest*.026)*nearDetail));
        vec3 ray=reflect(-view,n);
        vec2 skyUV=vec2(atan(ray.z,ray.x)*.15915494+.5,asin(clamp(ray.y,0.0,1.0))*.31830989+.5);
        vec3 reflected=texture2D(horizon,skyUV).rgb;
        float fresnel=.12+.42*pow(1.0-max(dot(n,view),0.0),3.5);
        water=mix(water,reflected,fresnel);
        water = mix(water, foam, wash * (.55 + .27 * crest) * breaker);
        gl_FragColor = vec4(water, 1.0);
        #include <tonemapping_fragment>
        #include <colorspace_fragment>
        #include <fog_fragment>
      }`,
  });
  world.materials.push(material);
  const ocean = new THREE.Mesh(
    world.trackGeometry(shoreGeometry(harbor)),
    material,
  );
  ocean.name = harbor ? "Ironpoint harbor" : "Azure Run tidal water";
  world.group.add(ocean);
  return uniforms.tide;
}
