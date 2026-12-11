export function automaticProfile({cores, memory, coarse, saveData}) {
  if (saveData || (cores > 0 && cores <= 4) || (memory > 0 && memory <= 3)) return "battery";
  if (coarse) return cores >= 6 && (!memory || memory >= 4) ? "balanced" : "battery";
  return cores >= 10 && memory >= 8 ? "quality" : "balanced";
}

export function measuredAdapterProfile(renderer,profile) {
  if(profile==="battery")return profile;
  const gl=renderer.getContext(),info=gl.getExtension("WEBGL_debug_renderer_info");
  if(!info)return "balanced";
  const name=String(gl.getParameter(info.UNMASKED_RENDERER_WEBGL));
  if(/SwiftShader|llvmpipe|Microsoft Basic Render/i.test(name))return "battery";
  return /UHD|Intel.*HD Graphics|Iris|Vega|Radeon(?:\(TM\))? Graphics/i.test(name)?"balanced":profile;
}

export function deviceProfile() {
  return automaticProfile({
    cores: navigator.hardwareConcurrency,
    memory: navigator.deviceMemory,
    coarse: matchMedia("(pointer: coarse)").matches,
    saveData: navigator.connection?.saveData,
  });
}
