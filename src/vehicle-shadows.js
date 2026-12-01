import * as THREE from "three";
import atlas from "./models/shadow-sheets/layout.json";

const sheets = new Map();
const stationary = new Map();

function textureSheet(name) {
  if (!sheets.has(name)) {
    const url = new URL(`./models/shadow-sheets/${name}.webp`, import.meta.url).href;
    let texture;
    const ready = new Promise(resolve => {
      texture = new THREE.TextureLoader().load(url, resolve, undefined, () => resolve(null));
    });
    texture.anisotropy = 2;
    sheets.set(name, {texture,ready});
  }
  return sheets.get(name);
}

// One road-aligned quad per vehicle. The masks include tyre contact,
// chassis clearance and the softer silhouette of the upper body.
export function fittedShadow(data, detailed, police) {
  const {spec} = data;
  let key = spec.id;
  if (spec.commuter) key = "street-" + spec.commuter;
  else if (police && spec.asset === "police-car") key = "patrol";
  const profile = (spec.commuter || detailed) && atlas.frames[key];
  if (!profile) return;
  const {texture,ready} = textureSheet(profile.sheet);
  data.shadowReady = ready;
  const moving = profile.slots.length > 1;
  if (!moving && stationary.has(key)) return stationary.get(key);

  const [cols,rows] = atlas.sheets[profile.sheet];
  const offsets = profile.slots.map(slot => new THREE.Vector2(
    slot % cols / cols, 1 - (Math.floor(slot / cols) + 1) / rows
  ));
  const origin = offsets[0];
  const uniforms = {
    shadowAtlas: {value: texture},
    tileSize: {value: new THREE.Vector2(1 / cols, 1 / rows)},
    tileOrigin: {value: new THREE.Vector4(origin.x, origin.y, origin.x, origin.y)},
    weight: {value: 0},
  };
  const material = new THREE.ShaderMaterial({
    uniforms,
    transparent: true,
    depthWrite: false,
    vertexShader: `varying vec2 shadowUV;
      void main() {
        shadowUV = uv;
        gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.);
      }`,
    fragmentShader: `uniform sampler2D shadowAtlas;
      uniform vec2 tileSize;
      uniform vec4 tileOrigin;
      uniform float weight;
      varying vec2 shadowUV;
      void main() {
        vec2 local = shadowUV * tileSize;
        float shade = texture2D(shadowAtlas, tileOrigin.xy + local).r;
        if (weight > .001) shade = mix(shade, texture2D(shadowAtlas, tileOrigin.zw + local).r, weight);
        gl_FragColor = vec4(0., 0., 0., .84 * shade);
        #include <colorspace_fragment>
      }`,
  });
  const [x, z, width, depth] = profile.box;
  const setup = {material, position: [x, .018, z], scale: [width, depth, 1]};
  if (moving) {
    material.userData.disposeWithActor = true;
    data.castPose = {offsets, uniforms};
  } else {
    material.userData.sharedVehicle = true;
    stationary.set(key, setup);
  }
  return setup;
}

export function bankShadow(data, bank, footDown) {
  const cast = data.castPose;
  if (!cast) return;
  const resting = footDown > .006;
  const from = cast.offsets[resting ? 0 : 1];
  const turnPose = bank >= 0 ? 2 : 3;
  const to = cast.offsets[resting ? 1 : turnPose];
  cast.uniforms.tileOrigin.value.set(from.x, from.y, to.x, to.y);
  cast.uniforms.weight.value = resting ? 1 - footDown : Math.min(1, Math.abs(bank) / .49);
}
