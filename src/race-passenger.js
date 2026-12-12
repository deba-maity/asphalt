import lines from "./cinematic/road-lines.json" with {type:"json"};

// Track the order of nearby racers along the timed course. A projected
// bumper crossing must clear a little space before it counts as a pass.
export function racePassenger(id){
  if(!lines[id+"-pass-1"])return null;
  const behind=new Map();
  let nextCheck=0,nextLine=1,lastShout=-Infinity,call=null,heardBoost=false;
  return {
    get call(){return call;},
    reset(){behind.clear();call=null;},
    sample(player,rivals,world,time){
      if(call && time-call.time>call.duration)call=null;
      if(time<nextCheck)return;
      nextCheck=time+.075;
      if(player.pit || player.speed<4 || player.finishedAt!=null){behind.clear();return;}
      const here=player.mesh.position;
      let playerDistance;
      for(const rival of rivals){
        if(rival===player)continue;
        if(rival.police || rival.finishedAt!=null || rival.pit || rival.disabledFor>0){behind.delete(rival);continue;}
        const there=rival.mesh.position,dx=there.x-here.x,dz=there.z-here.z;
        if(dx*dx+dz*dz>27*27 || Math.abs(here.y-there.y)>3.5 ||
          Math.cos(player.mesh.rotation.y-rival.mesh.rotation.y)<.25){behind.delete(rival);continue;}
        playerDistance??=(player.lap+world.lapFraction(player))*world.courseLength;
        const gap=playerDistance-(rival.lap+world.lapFraction(rival))*world.courseLength;
        if(Math.abs(gap)>32){behind.delete(rival);continue;}
        const angle=player.mesh.rotation.y;
        const alongside=dx*Math.sin(angle)+dz*Math.cos(angle);
        if(gap< -1.5 && alongside<-.55){behind.set(rival,gap);continue;}
        if(gap<1.15 || alongside<.55 || !behind.has(rival))continue;
        const last=behind.get(rival);behind.delete(rival);
        if(gap-last>19 || time-lastShout<5 || player.speed<7)continue;
        const side=dx*Math.cos(angle)-dz*Math.sin(angle);
        const stem=id+"-pass-"+nextLine;
        nextLine=3-nextLine;lastShout=time;
        call={stem,text:lines[stem],time,duration:2.25,side:Math.sign(side)||1,
          rivalPosition:there,rivalEyeHeight:rival.spec?.kind==="bike"?1.35:.92,upcoming:id+"-pass-"+nextLine};
      }
      // The first hard pull gets a short involuntary response. An actual
      // pass has priority, and tapping boost cannot repeat the voice line.
      if(!heardBoost && !call && player.boosting && player.mesh.userData?.rider?.startle>.30){
        const stem=id+"-boost";heardBoost=true;
        call={stem,text:lines[stem],time,duration:1.4,side:0,upcoming:id+"-pass-"+nextLine};
      }
    }
  };
}
