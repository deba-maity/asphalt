import phrasing from "./cinematic/street-phrasing.json" with {type:"json"};

export const finishSeconds=25.4;

export function streetSequence(person,walkSeconds=4.15) {
  const lines=[];
  function line(start,id,speaker,text) {
    const end=start+(phrasing[id]?.length??40)/20;
    lines.push({start,end,id,speaker,text});
    return end;
  }
  let depart=7.85;
  if(person) {
    const greeted=line(7.35,person.id+"-yard-intro",person.name,person.intro);
    const asked=line(greeted+.28,"driver-question","Driver","What’s your call for this run?");
    const answered=line(asked+.22,person.id+"-yard-brief",person.name,person.brief);
    const invited=line(answered+.24,"driver-invite","Driver","You riding with me?");
    depart=line(invited+.14,person.id+"-yard-ride",person.name,person.ride)+.26;
  }
  const board=depart+walkSeconds,grid=board+2.75;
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
