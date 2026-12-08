import {EquirectangularReflectionMapping} from "three";
import {RGBELoader} from "three/addons/loaders/RGBELoader.js";

const urls={
  meet:new URL("./cinematic/meet-light.hdr",import.meta.url).href,
  curb:new URL("./cinematic/curb-light.hdr",import.meta.url).href,
};
const probes=new Map();

// Keep one source texture per location. Three caches its filtered lighting
// separately for each renderer, including after a graphics-context restore.
export function filmLight(location){
  if(!probes.has(location))probes.set(location,new RGBELoader().loadAsync(urls[location]).then(texture=>{
    texture.mapping=EquirectangularReflectionMapping;
    return texture;
  }).catch(()=>{probes.delete(location);return null;}));
  return probes.get(location);
}
