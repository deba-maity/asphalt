import test from "node:test";
import assert from "node:assert/strict";
import {dailyTrial,dailyBest,recordDaily} from "../src/daily-trial.js";

test("the daily grid is identical across time zones and rotates all four districts",()=>{
  const a=dailyTrial(Date.parse("2026-12-01T23:59:59Z"));
  assert.deepEqual(dailyTrial(Date.parse("2026-12-02T05:29:59+05:30")),a);
  assert.notEqual(dailyTrial(Date.parse("2026-12-02T00:00:00Z")).key,a.key);
  const choices=Array.from({length:28},(_,i)=>dailyTrial((a.day+i)*86400000));
  assert.equal(new Set(choices.map(t=>t.map.id)).size,4);
  assert.ok(choices.every(t=>t.vehicle && t.key.includes(t.vehicle.id)));
  assert.ok(new Set(choices.map(t=>t.vehicle.id)).size>=12);
});
test("only the quickest completed time belongs to the selected day, including overnight finishes",()=>{
  const t=dailyTrial(Date.parse("2026-03-17T23:59:58Z")),later=dailyTrial((t.day+14)*86400000);
  assert.equal(dailyBest(t),null);assert.equal(recordDaily(t,NaN),null);
  assert.equal(recordDaily(t,83.125),8313);assert.equal(recordDaily(t,93),8313);
  assert.equal(recordDaily(t,80),8000);assert.equal(dailyBest(later),null);
  assert.equal(recordDaily(later,86.1),8610);recordDaily(t,77);
  assert.equal(dailyBest(later),8610);assert.equal(dailyBest(t),null);
});
