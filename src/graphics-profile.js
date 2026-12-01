export function automaticProfile({cores, memory, coarse, saveData}) {
  if (saveData || (cores > 0 && cores <= 4) || (memory > 0 && memory <= 3)) return "battery";
  if (coarse) return cores >= 6 && (!memory || memory >= 4) ? "balanced" : "battery";
  return cores >= 10 && memory >= 8 ? "quality" : "balanced";
}

export function deviceProfile() {
  return automaticProfile({
    cores: navigator.hardwareConcurrency,
    memory: navigator.deviceMemory,
    coarse: matchMedia("(pointer: coarse)").matches,
    saveData: navigator.connection?.saveData,
  });
}
