import phrasing from "./cinematic/street-phrasing.json" with {type:"json"};

import pubLines from "./cinematic/pub-lines.json" with {type:"json"};

export const liftStart=16.15,hotelCut=18.86,finishSeconds=24.9;
export const finishLength=(won,person)=>won && person?finishSeconds:person?13.5:10.5;

export function finishShot(time,won,person){
  if(time<3.05)return "arrival";
  if(time<7.12)return "exit";
  if(time<10.24)return "crowd";
  if(!won || !person)return "result";
  if(time<12.52)return "invitation";
  if(time<15.24)return "kiss";
  if(time<liftStart)return "departure";
  if(time<hotelCut)return "lift";
  if(time<22.50)return "hotel";
  return "lobby";
}

const heldShots={arrival:1.28,exit:5.36,crowd:8.63,invitation:11.43,kiss:13.78,departure:15.69,lift:17.68,lobby:24.16};
export function heldFinishPicture(shot,time,person){
  if(shot==="result")return person?11.65:10.37;
  return heldShots[shot]??(time<18.53?17.68:time<22.32?20.54:24.16);
}

export function streetSequence(person,walkSeconds=4.15,bike=false) {
  const lines=[];
  function line(start,id,speaker,text) {
    const end=start+(phrasing[id]?.length??40)/20;
    lines.push({start,end,id,speaker,text});
    return end;
  }
  let depart=7.85;
  if(person) {
    const hello=person.id+"-hello",stakes=person.id+"-stakes";
    const greeted=line(7.35,hello,person.name,pubLines[hello]);
    const asked=line(greeted+.22,"driver-stakes","Driver",pubLines["driver-stakes"]);
    const answered=line(asked+.18,stakes,person.name,pubLines[stakes]);
    depart=line(answered+.23,"driver-deal","Driver",pubLines["driver-deal"])+.25;
  }
  const board=depart+walkSeconds,grid=board+(bike?4.25:2.75);
  function shot(t) {
    if(t<1.13)return "dance";
    if(t<2.02)return "decks";
    if(t<3.92)return "duet";
    if(t<7.35)return "approach";
    if(t<depart)return person?"conversation":"approach";
    return "boarding";
  }
  return {lines,depart,board,grid,end:grid,shot};
}
