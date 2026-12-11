import dialogue from "./cinematic/yard-dialogue.json" with {type:"json"};
export const passengers = Object.entries(dialogue).map(([id, person]) => ({
  ...person, id, portrait: new URL(`./cinematic/yard-${id}.webp`, import.meta.url).href,
}));
export const rivalDrivers = ["Knox","Switch","Reyes","Jett","Nine"];
export const gridPhoto = new URL("./cinematic/starting-grid.webp", import.meta.url).href;
export const passengerById = id => passengers.find(person => person.id === id);
export const hasStreetMeet = mode => mode === "sprint" || mode === "race";

// The other five seats each have a distinct co-driver, including on rematches
// with someone recruited from the opposing grid.
export function rivalPassenger(index, playerId) {
  if (!passengerById(playerId)) return null;
  return passengers.filter(person => person.id !== playerId)[index]?.id ?? null;
}

export function rematchOffer(standings, passengerId) {
  if (!passengerId || !standings?.[0]?.me || standings.length < 2) return null;
  const driver = standings.at(-1);
  const person = passengerById(driver.passengerId);
  return person && person.id !== passengerId ? {driver,person} : null;
}

export function playCrewVoice(person, cue, enabled, previous) {
  return playVoice(person ? person.id+"-"+(Object.hasOwn(person,cue) ? "yard-" : "")+cue : null, enabled, previous);
}

const upcoming = new Map();
const voiceClip = stem => new Audio(new URL(`./cinematic/voices/${stem}.mp3`, import.meta.url).href);

export function warmVoice(stem) {
  if (!stem || upcoming.has(stem) || navigator.connection?.saveData) return;
  if (upcoming.size >= 4) {
    const oldest = upcoming.keys().next().value;
    const unused = upcoming.get(oldest);
    upcoming.delete(oldest);
    unused.removeAttribute("src");
    unused.load();
  }
  const clip = voiceClip(stem);
  clip.preload = "auto";
  upcoming.set(stem, clip);
}

export function playVoice(stem, enabled, previous) {
  previous?.pause();
  if (!enabled || !stem || document.hidden) return null;
  const clip = upcoming.get(stem) ?? voiceClip(stem);
  upcoming.delete(stem);
  clip.volume = .78;
  clip.play().catch(() => {}); // The same line is always visible as a caption.
  return clip;
}
