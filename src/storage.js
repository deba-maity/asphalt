// Private mode, disabled cookies and full storage must not prevent a race.
const memory = new Map();
const pending = new Map();
export const storage = {
  saved(key) { return !pending.has(key); },
  getItem(key) {
    // A failed write/delete must override an older value still on disk.
    if (pending.has(key)) return pending.get(key);
    try {
      const value = localStorage.getItem(key);
      if (value === null) memory.delete(key); else memory.set(key, value);
      return value;
    } catch { return memory.get(key) ?? null; }
  },
  setItem(key, value) {
    value = String(value); memory.set(key, value);
    try { localStorage.setItem(key, value); pending.delete(key); }
    catch { pending.set(key, value); }
  },
  removeItem(key) {
    memory.delete(key);
    try { localStorage.removeItem(key); pending.delete(key); }
    catch { pending.set(key, null); }
  },
};

// The first driver inherits lap records from versions with one shared garage.
let recordPrefix = "";
export function useDriverRecords(id) {
  const legacyKey = "lets-race-baby.original-driver";
  if (!storage.getItem(legacyKey)) storage.setItem(legacyKey, id);
  recordPrefix = storage.getItem(legacyKey) === id ? "" : "driver." + id + ".";
}
export const records = {
  getItem: key => storage.getItem(recordPrefix + key),
  setItem: (key, value) => storage.setItem(recordPrefix + key, value),
};
