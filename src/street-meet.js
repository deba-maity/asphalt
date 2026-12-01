export const passengers = [
  {
    id: "mira", name: "Mira", role: "Night runner", color: "#f5af70",
    portrait: new URL("./cinematic/mira.webp", import.meta.url).href,
    intro: "Win this one and I’m going home with you.",
    win: "You kept your word. My place?",
    loss: "They got the flag. We get a rematch.",
  },
  {
    id: "vega", name: "Vega", role: "Mechanic · +1 lap of range", color: "#78d6cb",
    portrait: new URL("./cinematic/vega.webp", import.meta.url).href,
    intro: "That engine sounds sweet. Let’s make them hear it.",
    win: "First across! Now that’s how you wake a bit of iron.",
    loss: "Give me a minute with the wrench. Then one more run.",
  },
  {
    id: "hana", name: "Hana", role: "Route scout", color: "#d9b0ef",
    portrait: new URL("./cinematic/hana.webp", import.meta.url).href,
    intro: "I know a shortcut. Keep up and I’ll show you.",
    win: "Told you that corner was ours. Pick the next route.",
    loss: "We lost them on the exit. I’ve got an idea.",
  },
];

const rivalCrew = [
  {id:"sable",name:"Sable",role:"Rally navigator",portrait:new URL("./cinematic/sable.webp",import.meta.url).href,
    intro:"Keep the seat warm. I’m riding with you.",win:"Now that was a clean finish.",loss:"My gloves are still on. Again?"},
  {id:"jules",name:"Jules",role:"Endurance crew",portrait:new URL("./cinematic/jules.webp",import.meta.url).href,
    intro:"Save some tyre for the last turn.",win:"First place. The next round is on me.",loss:"Good run. We can find a second."},
  {id:"noor",name:"Noor",role:"Bike crew",portrait:new URL("./cinematic/noor.webp",import.meta.url).href,
    intro:"Give me the outside lane.",win:"They never saw us coming.",loss:"One more. I know where we lost them."},
];
const gridCrew = [...passengers,...rivalCrew];
export const rivalDrivers = ["Knox","Switch","Reyes","Jett","Nine"];
export const gridPhoto = new URL("./cinematic/starting-grid.webp", import.meta.url).href;
export const passengerById = id => gridCrew.find(person => person.id === id);
export const hasStreetMeet = mode => mode === "sprint" || mode === "race";

// The other five seats each have a distinct co-driver, including on rematches
// with someone recruited from the opposing grid.
export function rivalPassenger(index, playerId) {
  if (!passengerById(playerId)) return null;
  return gridCrew.filter(person => person.id !== playerId)[index]?.id ?? null;
}

export function rematchOffer(standings, passengerId) {
  if (!passengerId || !standings?.[0]?.me || standings.length < 2) return null;
  const driver = standings.at(-1);
  const person = passengerById(driver.passengerId);
  return person && person.id !== passengerId ? {driver,person} : null;
}

export function passengerCards(selected) {
  return passengers.map(person => `<button type="button" class="passenger-card" data-action="pick-passenger" data-id="${person.id}" aria-pressed="${person === selected}" style="--crew-color:${person.color}">
    <img src="${person.portrait}" alt="" width="440" height="880">
    <span class="passenger-id"><strong>${person.name}</strong><small>${person.role}</small></span>
    <span class="passenger-quote">“${person.intro}”</span>
    <span class="seat-mark" aria-hidden="true">✓</span>
  </button>`).join("");
}

export function playCrewVoice(person, cue, enabled, previous) {
  previous?.pause();
  if (!enabled || !person || document.hidden) return null;
  const clip = new Audio(new URL(`./cinematic/voices/${person.id}-${cue}.mp3`, import.meta.url).href);
  clip.volume = .78;
  clip.play().catch(() => {}); // The same line is always visible as a caption.
  return clip;
}
