import * as THREE from "three";

export const skies = {
  neon: new URL("./horizons/neon.webp",import.meta.url).href,
  coast: new URL("./horizons/coast.webp",import.meta.url).href,
  dock: new URL("./horizons/dock.webp",import.meta.url).href,
  mesa: new URL("./horizons/mesa.webp",import.meta.url).href,
};
export const surfaces = {
  neon: new URL("./architecture/pavers.webp",import.meta.url).href,
  asphalt: new URL("./architecture/asphalt.webp",import.meta.url).href,
  coast: new URL("./landscape/coast-ground.webp",import.meta.url).href,
  dock: new URL("./landscape/dock-ground.webp",import.meta.url).href,
  mesa: new URL("./landscape/mesa-ground.webp",import.meta.url).href,
  freight: new URL("./architecture/freight-skin.webp",import.meta.url).href,
  sand: new URL("./landscape/beach-sand.webp",import.meta.url).href,
  wetSand: new URL("./landscape/tidal-sand.webp",import.meta.url).href,
  gravel: new URL("./landscape/rally-gravel.webp",import.meta.url).href,
};
export const foliage = new URL("./landscape/plant-atlas.webp",import.meta.url).href;
const decoded = new Map();

function imageFor(url) {
  let entry = decoded.get(url);
  if (entry) return entry;
  const image = new Image();
  image.decoding = "async";
  image.src = url;
  entry = {image, ready:false};
  entry.promise = image.decode().then(() => {
    entry.ready = true;
    return image;
  }).catch(() => {
    if (decoded.get(url) === entry) decoded.delete(url);
    return null;
  });
  decoded.set(url,entry);
  return entry;
}

// The garage gives the chosen district time to decode the large images.
// Retain only this district and the shared atlas when the driver changes maps.
export function warmDistrict(id) {
  if (!skies[id]) return;
  const wanted = new Set([skies[id],surfaces[id],foliage]);
  wanted.add(surfaces.asphalt);
  if(id==="coast")for(const surface of [surfaces.neon,surfaces.sand,surfaces.wetSand])wanted.add(surface);
  if(id==="dock")wanted.add(surfaces.freight);
  if (id === "mesa") wanted.add(surfaces.gravel);
  for (const url of decoded.keys()) if (!wanted.has(url)) decoded.delete(url);
  for (const url of wanted) imageFor(url);
}

export function districtTexture(url, fallbackColor, onReady) {
  const entry = imageFor(url);
  const texture = new THREE.Texture();
  if (entry.ready) {
    texture.image = entry.image;
    if (onReady) queueMicrotask(()=>onReady(texture));
  } else {
    const swatch=document.createElement("canvas");
    swatch.width=swatch.height=2;
    if (fallbackColor) {
      const ctx=swatch.getContext("2d");
      ctx.fillStyle=fallbackColor;
      ctx.fillRect(0,0,2,2);
    }
    texture.image=swatch;
    entry.promise.then(image=>{
      if (!image) return;
      // WebGL 2 allocates immutable storage at the swatch dimensions on its
      // first draw. Release those two pixels before uploading the full photo.
      texture.dispose();
      texture.image=image;
      texture.needsUpdate=true;
      onReady?.(texture);
    });
  }
  texture.needsUpdate=true;
  return texture;
}
