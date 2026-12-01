const layouts = import.meta.glob("./landscape/layouts/*.json", {import:"default"});
const ready = new Map();
const pending = new Map();

function key(id, compact) { return id+"-"+(compact ? "compact" : "full"); }

export function districtLayout(id, compact) { return ready.get(key(id,compact)); }

export function loadDistrictLayout(id, compact) {
  const name=key(id,compact);
  if (!pending.has(name)) {
    const load=layouts["./landscape/layouts/"+name+".json"];
    if (!load) return Promise.reject(Error("Unknown district layout " + name));
    pending.set(name,load().then(layout => {
      ready.set(name,layout);
      return layout;
    }).catch(error => { pending.delete(name); throw error; }));
  }
  return pending.get(name);
}
