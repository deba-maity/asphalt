import { vehicles } from "./data.js";
import { storage } from "./storage.js";

const prefix = "lets-race-baby.career.v1.";
const sessionKey = prefix + "active";
const guestKey = prefix + "guest";
const rosterKey = prefix + "drivers";
const starters = ["city-hatch", "street-sedan"];
const catalog = new Map(vehicles.map(vehicle => [vehicle.id, vehicle]));
const prices = { street: 0, dirt: 180, cruiser: 200, rally: 280, naked: 320,
  coupe: 350, muscle: 450, monster: 420, interceptor: 520, sport: 600, super: 750, hyper: 1000 };
export const vehiclePrice = spec => prices[spec.profile];
export const runId = () => globalThis.crypto?.randomUUID?.() || Date.now().toString(36) + Math.random().toString(36).slice(2);
const key = id => prefix + "save." + id;

function read(keyName, fallback) {
  try { return JSON.parse(storage.getItem(keyName)) ?? fallback; }
  catch { return fallback; }
}
function save(keyName, data) { storage.setItem(keyName, JSON.stringify(data)); }
function transaction(fn) {
  const locks = globalThis.navigator?.locks;
  return locks ? locks.request(prefix, fn) : Promise.resolve(fn());
}
function newDriver(id, name = "") {
  return { id, name, coins: 0, owned: [...starters], vehicle: starters[0], paint: catalog.get(starters[0]).color,
    finishes: 0, wins: 0, receipts: [] };
}
function guestId() {
  let id = storage.getItem(guestKey);
  if (!id || read(key(id), null)?.name) {
    id = runId();
    storage.setItem(guestKey, id);
  }
  return id;
}
function load(id) {
  const base = newDriver(id), stored = read(key(id), null);
  if (!stored || typeof stored !== "object") return base;
  const owned = [...new Set([...starters, ...(Array.isArray(stored.owned) ? stored.owned.filter(v => catalog.has(v)) : [])])];
  const vehicle = owned.includes(stored.vehicle) ? stored.vehicle : base.vehicle;
  const count = n => Number.isSafeInteger(n) && n >= 0 ? n : 0;
  return { id, name: typeof stored.name === "string" ? stored.name : "", owned, vehicle,
    paint: /^#[a-f\d]{6}$/i.test(stored.paint) ? stored.paint : catalog.get(vehicle).color,
    coins: count(stored.coins), finishes: count(stored.finishes), wins: count(stored.wins),
    receipts: Array.isArray(stored.receipts) ? stored.receipts : [] };
}
export function raceEarnings(mode, data, networked) {
  if (networked) return null;
  if (mode === "time" && data.laps?.length === 1) return { coins: 100, win: false };
  if (!["sprint", "race"].includes(mode)) return null;
  const place = data.standings?.findIndex(driver => driver.me && driver.time != null) ?? -1;
  if (place < 0) return null;
  const laps = Math.min(5, Math.max(1, data.laps?.length || 1));
  return { coins: 100 * laps + ([75, 50, 25][place] ?? 0), win: place === 0 };
}
export class Career {
  constructor() {
    const active = storage.getItem(sessionKey);
    this.id = active && read(key(active), null)?.name ? active : guestId();
  }
  get driver() { return load(this.id); }
  get persisted() { return storage.saved(key(this.id)) && storage.saved(sessionKey) && storage.saved(guestKey); }
  get drivers() {
    const roster = read(rosterKey, []);
    return Array.isArray(roster) ? roster.filter(p => p && typeof p.name === "string" && typeof p.id === "string") : [];
  }
  signIn(input) {
    return transaction(() => {
      const name = input.normalize("NFKC").trim().replace(/\s+/g, " ");
      if (!name || [...name].length > 20 || /[\u0000-\u001f\u007f]/u.test(name)) throw Error("Use a driver name of 1 to 20 characters.");
      const drivers = this.drivers;
      const match = drivers.find(p => p.name.toLowerCase() === name.toLowerCase());
      if (match) this.id = match.id;
      else {
        const driver = this.driver.name ? newDriver(runId(), name) : this.driver;
        driver.name = name;
        save(key(driver.id), driver);
        save(rosterKey, [...drivers, { id: driver.id, name }]);
        this.id = driver.id;
      }
      storage.setItem(sessionKey, this.id);
      return this.driver;
    });
  }
  signOut() {
    storage.removeItem(sessionKey);
    this.id = guestId();
    return this.driver;
  }
  update(edit) {
    const id = this.id;
    return transaction(() => {
      const driver = load(id);
      const result = edit(driver);
      save(key(id), driver);
      return result;
    });
  }
  equip(spec, paint = spec.color) {
    return this.update(driver => {
      if (!driver.owned.includes(spec.id)) return false;
      driver.vehicle = spec.id;
      driver.paint = paint;
      return true;
    });
  }
  purchase(spec) {
    return this.update(driver => {
      if (!driver.owned.includes(spec.id)) {
        const price = vehiclePrice(spec);
        if (!Number.isFinite(price) || driver.coins < price) return false;
        driver.coins -= price;
        driver.owned.push(spec.id);
      }
      driver.vehicle = spec.id;
      driver.paint = spec.color;
      return true;
    });
  }
  award(ticket, earnings) {
    if (!ticket || !earnings) return Promise.resolve(0);
    return this.update(driver => {
      if (driver.receipts.includes(ticket)) return 0;
      driver.receipts.push(ticket);
      driver.coins += earnings.coins;
      driver.finishes++;
      if (earnings.win) driver.wins++;
      return earnings.coins;
    });
  }
}
