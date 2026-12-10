import {Vector3, MathUtils} from "three";
import {inLoadingBay} from "./freight.js";

const tau=Math.PI*2;
const sequence=["market","dog","walker","pair","dog","market","walker"];
const regionalSpacing={neon:128,coast:140,dock:146,mesa:183};

export function lotPoint(site,distance,along,target=new Vector3()) {
  return target.set(site.x-distance*site.c+along*site.s,site.y,site.z+distance*site.s+along*site.c);
}

// Select actual shop forecourts. Regional paths stay in the paved access strip,
// while city pedestrians use the kiosk slab between its ends and its benches.
export function streetLifeSites(world,lots) {
  const sites=[],id=world.map.id,city=id==="neon";
  for(const [x,z,degrees,,reach] of lots || []) {
    if(!city && !reach || id==="dock" && inLoadingBay(x,z,9))continue;
    const yaw=degrees*Math.PI/180, site={x,z,y:city?.106:-.319,yaw,c:Math.cos(yaw),s:Math.sin(yaw),city};
    const kind=sequence[sites.length%sequence.length];
    site.kind=kind;
    site.phase=(x*.17+z*.23)%29;
    site.speed=((kind==="pair" || kind==="dog")?.92:.88)+Math.abs(Math.sin(x+z))*(kind==="walker"?.78:.38);
    site.cartAt=city?2.75:Math.max(6.3,reach-3.65);
    site.a=city?[-2.60,2.60]:[5.4,Math.max(8.6,reach-1.3)];
    site.focus=lotPoint(site,city?2.75:(site.a[0]+site.a[1])*.5,0);
    if(sites.some(s=>s.focus.distanceToSquared(site.focus)<regionalSpacing[id]**2))continue;
    const ends=city?[lotPoint(site,3.9,-3.55),lotPoint(site,3.9,3.55)]:
      [lotPoint(site,site.a[1]+.85,-1.8),lotPoint(site,site.a[1]+.85,1.8)];
    if(ends.some(p=>!world.clearForRoadside(p,.60) || world.nearCrossStreet(p,.8)))continue;
    site.index=sites.length;
    site.walker=site.index%2?"commuter":"pedestrian";
    const nearest=world.projectMainRoad(site.focus);
    site.arc=MathUtils.lerp(world.sampleDistances[nearest.index],world.sampleDistances[nearest.index+1],nearest.fraction);
    sites.push(site);
  }
  return sites;
}

// People slow down, stop, and turn before setting off again. Integrated speed
// determines their foot phase so a pause near a shop never resets their gait.
export function promenade(site,time,offset=0) {
  const length=site.a[1]-site.a[0],speed=site.speed,ramp=.68;
  const moving=length/speed+ramp, pause=2.05,half=moving+pause;
  const cycle=half*2, positive=((time+site.phase+offset)%cycle+cycle)%cycle;
  const returning=positive>=half,local=positive%half;
  let delta=length,weight=0;
  if(local<ramp){weight=local/ramp;delta=.5*speed*local*weight;}
  else if(local<moving-ramp){weight=1;delta=speed*(local-.5*ramp);}
  else if(local<moving){const remaining=moving-local;weight=remaining/ramp;delta=length-.5*speed*remaining*weight;}
  const orient=MathUtils.smootherstep(local-moving,.24,pause-.19);
  const pivot=Math.sin(orient*Math.PI),rounds=Math.floor((time+site.phase+offset)/cycle);
  return {along:site.a[0]+(returning?length-delta:delta),weight:Math.max(weight,pivot*.44),turnStep:pivot*.13,
    metres:rounds*2*(length+.54)+(returning?length+.54:0)+delta+orient*.54,
    heading:(returning?Math.PI:0)+orient*Math.PI,phase:positive/cycle*tau};
}
