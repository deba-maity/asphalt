import {lightProbe} from "./light-probe.js";

const urls={
  meet:new URL("./cinematic/meet-filtered.hdr",import.meta.url).href,
  curb:new URL("./cinematic/curb-filtered.hdr",import.meta.url).href,
  bank:new URL("./cinematic/bank-filtered.hdr",import.meta.url).href,
};
const probes=new Map();

// The roughness levels are baked from each location's HDR panorama. All film
// renderers can share the decoded texture, including after a context restore.
export function filmLight(location){
  if(!probes.has(location))probes.set(location,lightProbe(urls[location]).catch(()=>{probes.delete(location);return null;}));
  return probes.get(location);
}
