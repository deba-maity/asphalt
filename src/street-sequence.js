import phrasing from "./cinematic/street-phrasing.json" with {type:"json"};

export const finishSeconds=25.4;

export function streetSequence(person) {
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
  const board=depart+4.15,grid=board+2.75,drop=grid+2.95;
  line(grid+.15,"party-call","Starter","Hey! Move ’em up!");
  function shot(t) {
    if(t<1.13)return "dance";
    if(t<2.02)return "decks";
    if(t<3.92)return "duet";
    if(t<7.35)return "approach";
    if(t<depart)return person?"conversation":"approach";
    if(t<grid)return "boarding";
    return "flag";
  }
  return {lines,depart,board,grid,drop,end:drop+1.60,shot};
}
