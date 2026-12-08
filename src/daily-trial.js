import {maps,vehicles} from "./data.js";
import {raceHundredths} from "./timing.js";
import { records as storage } from "./storage.js";

const dayMS=86400000,mod=(n,m)=>((n%m)+m)%m;
const rotation={
  neon:["car0","bike0","car8","car2","bike5","car7","car5"],
  coast:["car1","bike4","car3","car0","bike6","car9","bike2"],
  dock:["car2","bike1","car6","car5","bike7","car8","car7"],
  mesa:["bike3","car4","bike8","car8","monster0","car2","bike3"],
};
export function dailyTrial(now=Date.now()) {
  const day=Math.floor(Number(now)/dayMS),map=maps[mod(day,maps.length)];
  const roster=rotation[map.id],vehicle=vehicles.find(v=>v.id===roster[mod(Math.floor(day/maps.length),roster.length)]);
  const date=new Date(day*dayMS).toISOString().slice(0,10);
  return {day,date,map,vehicle,key:date+"/"+map.id+"/"+(map.layoutRevision??1)+"/"+vehicle.id};
}
const slot=trial=>"apex-alibi-daily-"+mod(trial.day,14);
function saved(trial){
  try{return JSON.parse(storage.getItem(slot(trial)));}catch{return null;}
}
export function dailyBest(trial){
  const score=saved(trial);
  return score?.key===trial.key && Number.isSafeInteger(score.ticks) && score.ticks>0 ? score.ticks : null;
}
export function recordDaily(trial,seconds){
  const ticks=raceHundredths(seconds),previous=dailyBest(trial);
  if(!Number.isSafeInteger(ticks) || ticks<=0 || ticks>8640000)return previous;
  const best=previous===null?ticks:Math.min(ticks,previous);
  // An old tab may finish after this storage slot has rotated to a newer day.
  if((saved(trial)?.day??-Infinity)<=trial.day && best!==previous)
    storage.setItem(slot(trial),JSON.stringify({day:trial.day,key:trial.key,ticks:best}));
  return best;
}
