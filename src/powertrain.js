// Each entry matches the vehicle model to an exhaust recording, its pitch
// trim and its intake brightness. Repeated chassis share the source recording.
const voices = {
  apex: ["gt", .98, 1.10],
  touring: ["touring", 1.03, 1.0],
  "wedge-supercar": ["exotic", 1.09, 1.18],
  "classic-v8-fastback": ["eight", .93, .85],
  "electric-hypercar": ["electric", 1, 1],
  "rally-hatchback": ["boxer", 1.03, 1.06],
  "drag-coupe": ["eight", 1.06, 1.10],
  "gt-race-supercar": ["gt", 1.10, 1.23],
  "widebody-drift-coupe": ["touring", .92, 1.16],
  hypercar: ["exotic", .99, 1.12],
  superbike: ["superbike", 1.08, 1.10],
  naked: ["superbike", .87, .88],
  "cruiser-motorcycle": ["twin", .94, .86],
  "enduro-motorcycle": ["enduro", 1.10, 1.12],
  "sport-motorcycle": ["superbike", 1.01, 1.05],
  "cafe-racer": ["twin", 1.22, 1.12],
  chopper: ["twin", .84, 1.04],
  "adventure-motorcycle": ["enduro", .89, .90],
  "plated-sedan": ["eight", .91, .83],
  "armored-pickup": ["diesel", .98, .78],
  "caged-suv": ["diesel", 1.11, .82],
  "monster-pickup": ["diesel", .82, .87],
  "monster-muscle-car": ["eight", .79, .96],
  "monster-4x4": ["diesel", .88, 1.01],
};
const clamp = (n,low,high) => Math.max(low,Math.min(high,n));
// Firing events per crank revolution on the four-stroke engines. This
// sets the pitch of the resonant intake underneath the field recording.
const firingOrders = {gt:4, touring:3, exotic:5, eight:4, boxer:2, superbike:2, twin:1, enduro:.5, diesel:3};
export function powertrain(spec) {
  const [bank, pitch, brightness] = voices[spec?.asset] || voices.touring;
  return {bank,pitch,brightness,pulses:firingOrders[bank] ?? 1,electric:bank === "electric"};
}
// Equal-power crossfades keep a steady level as the engine moves from idle
// through its loaded midrange to the open exhaust at high rpm.
export function revMix(fraction, load, levels) {
  const blend = (value, low, high) => {
    const t = clamp((value-low)/(high-low),0,1);
    return t*t*(3-2*t);
  };
  const mid = blend(fraction,.15,.42);
  const top = blend(fraction,.44,.85) * (.75+.25*load);
  levels[0] = Math.sqrt(1-mid);
  levels[1] = Math.sqrt(mid*(1-top));
  levels[2] = Math.sqrt(mid*top);
}
