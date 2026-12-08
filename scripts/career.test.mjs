import assert from "node:assert/strict";
import test from "node:test";
import { Career, raceEarnings, vehiclePrice } from "../src/career.js";
import { vehicles } from "../src/data.js";
import { records, storage, useDriverRecords } from "../src/storage.js";

test("a guest can claim a garage, buy once, reopen, and switch between independent drivers", async () => {
  const items = new Map();
  globalThis.localStorage = {
    getItem: key => items.get(key) ?? null,
    setItem: (key, value) => items.set(key, String(value)),
    removeItem: key => items.delete(key),
  };
  const career = new Career();
  assert.deepEqual(career.driver.owned, ["city-hatch", "street-sedan"]);
  assert(vehicles.every(v => Number.isSafeInteger(vehiclePrice(v))));
  const supercar = vehicles.find(v => vehiclePrice(v) === 750);
  assert.equal(await career.equip(supercar), false);
  assert.equal(await career.purchase(supercar), false);
  const guest = career.driver.id;
  useDriverRecords(guest);
  storage.setItem("best-circuit", "83.45");
  for (const ticket of ["first", "second"]) {
    assert.equal(await career.award(ticket, { coins: 400, win: true }), 400);
    assert.equal(await career.award(ticket, { coins: 400, win: true }), 0);
  }
  await career.signIn("  Ash   Lane ");
  assert.equal(career.driver.id, guest);
  await Promise.all([career.purchase(supercar), career.purchase(supercar)]);
  const recovered = new Career();
  assert.deepEqual([recovered.driver.name, recovered.driver.vehicle, recovered.driver.coins],
    ["Ash Lane", supercar.id, 50]);
  assert.equal(recovered.driver.owned.filter(v => v === supercar.id).length, 1);
  recovered.signOut();
  await recovered.signIn("Bea");
  useDriverRecords(recovered.driver.id);
  assert.equal(records.getItem("best-circuit"), null);
  assert.equal(recovered.driver.finishes, 0);
  assert.equal(recovered.driver.coins, 0);
  assert(!recovered.driver.owned.includes(supercar.id));
  await recovered.signIn("ASH LANE");
  useDriverRecords(recovered.driver.id);
  assert.equal(records.getItem("best-circuit"), "83.45");
  assert.equal(recovered.driver.finishes, 2);
  assert.equal(recovered.driver.wins, 2);
  assert.equal(recovered.driver.paint, supercar.color);
});

test("completed solo events pay for actual laps and position", () => {
  const data = { laps: [85, 84, 84], standings: [{time:250}, {me:true,time:253}] };
  assert.deepEqual(raceEarnings("race", data, false), { coins:350, win:false });
  assert.deepEqual(raceEarnings("sprint", {laps:[85], standings:[{me:true,time:85}]}, false), { coins:175, win:true });
  assert.deepEqual(raceEarnings("time", {laps:[85]}, false), {coins:100, win:false});
  assert.equal(raceEarnings("sprint", {standings:[{me:true,time:null}]}, false), null);
  assert.equal(raceEarnings("race", data, true), null);
  assert.equal(raceEarnings("time", {laps:[]}, false), null);
  assert.equal(raceEarnings("cruise", data, false), null);
});
