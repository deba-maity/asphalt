// Course distance is measured from the first centreline sample. The same
// intervals control the surface material, lane paint and tyre model.
export const mesaGravel = [[.20,.57],[.64,.95]];
export const gravelAt = fraction => mesaGravel.some(([start,end])=>fraction >= start && fraction < end);

export function eventLaps(mode, requested) {
  if (mode !== "race") return 1;
  return Number.isInteger(requested) && requested >= 1 && requested <= 5 ? requested : 3;
}

const tyres = {
  dirt: [.92,.99,1], rally: [.86,.93,.97], monster: [.89,.92,.90],
  cruiser: [.66,.74,.79], naked: [.62,.70,.80], interceptor: [.62,.67,.77],
  hyper: [.39,.47,.67], super: [.44,.51,.69], sport: [.49,.57,.76],
};
const touringTyres = [.56,.65,.78];
export function gravelTyres(spec) { return tyres[spec.profile] ?? touringTyres; }

// Graded service lanes have a firm base under the dust. Open desert still
// uses the full loose-surface model and rewards an enduro or rally chassis.
const graded = new Map([...Object.values(tyres), touringTyres].map(tyre => [
  tyre, [.92 + .08 * tyre[0], .88 + .12 * tyre[1], .78 + .22 * tyre[2]],
]));
export function looseSurfaceTyres(spec, serviceLane) {
  const tyre = gravelTyres(spec);
  return serviceLane ? graded.get(tyre) : tyre;
}

export const serviceSeconds = 5;
export function tankRange(spec, passengerId) {
  const range = ["super","hyper","sport"].includes(spec.profile) ? 1 :
    ["muscle","coupe","naked","interceptor","monster"].includes(spec.profile) ? 2 : 5;
  return range + (passengerId === "vega" ? 1 : 0);
}
export function needsService(spec, passengerId, completed, goal) {
  return completed > 0 && completed < goal && completed % tankRange(spec, passengerId) === 0;
}
