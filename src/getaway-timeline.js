export const bankFilmSeconds=10.5;
export function bankShotAt(t){
  if(t<1.52)return "counter";
  if(t<3.12)return "hand";
  if(t<4.70)return "alarm";
  return t<7.55?"run":"exit";
}
export const releaseSeconds=2.9;
export const gridSeconds=3.2;
export const openingCountdown=bankFilmSeconds+releaseSeconds+gridSeconds;
export const dismountSeconds=2.9;
export const rescueFilmSeconds=9;
export const pickupDuration=dismountSeconds+rescueFilmSeconds;

export function departureSeconds(game){
  return game.player?.spec?.kind==="bike"?4.65:releaseSeconds;
}

export function openingDuration(game){
  return bankFilmSeconds+departureSeconds(game)+gridSeconds;
}

export function getawayBeat(game) {
  if(game.phase==="arrest" || game.phase==="downed")return game.phase;
  if(game.phase==="countdown" && game.countdown>gridSeconds)
    return game.countdown>gridSeconds+departureSeconds(game) ? "bank" : "departure";
  if(game.phase!=="extraction")return "";
  const t=game.getaway.pickupTime;
  return t<dismountSeconds?"landing":t<dismountSeconds+5.65?"boarding":"away";
}
