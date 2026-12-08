export const bankFilmSeconds=10.5;
export const releaseSeconds=2.9;
export const gridSeconds=3.2;
export const openingCountdown=bankFilmSeconds+releaseSeconds+gridSeconds;
export const dismountSeconds=2.9;
export const rescueFilmSeconds=9;
export const pickupDuration=dismountSeconds+rescueFilmSeconds;

export function getawayBeat(game) {
  if(game.phase==="arrest" || game.phase==="downed")return game.phase;
  if(game.phase==="countdown" && game.countdown>gridSeconds)
    return game.countdown>gridSeconds+releaseSeconds ? "bank" : "departure";
  if(game.phase!=="extraction")return "";
  const t=game.getaway.pickupTime;
  return t<dismountSeconds?"landing":t<dismountSeconds+5.65?"boarding":"away";
}
