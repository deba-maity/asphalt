import assert from "node:assert/strict";
import test from "node:test";
import {Vector3} from "three";
import {lotPoint,promenade} from "../src/street-life-layout.js";

for(const city of [true,false])test((city?"City":"Regional")+" pedestrians step forward through the turn",()=>{
  const yaw=.63,site={city,x:2,y:0,z:-5,yaw,c:Math.cos(yaw),s:Math.sin(yaw),a:city?[-2.6,2.6]:[5.4,12.8],speed:1.18,phase:-4.73};
  const p=new Vector3(),q=new Vector3(),previous=new Vector3(),motion=new Vector3();
  for(const kind of ["walker","pair","dog"]){
    site.kind=kind;
    const roles=kind==="dog"?["owner","dog"]:kind==="pair"?["walk","companion"]:["walk"];
    let priorMetres=-Infinity;
    for(let frame=0;frame<2400;frame++){
      const t=frame/30,primary=promenade(site,t,roles[0]),other=promenade(site,t,roles.at(-1));
      lotPoint(site,primary.distance,primary.along,p);lotPoint(site,other.distance,other.along,q);
      assert(other.metres+1e-8>=priorMetres);
      if(frame){
        motion.subVectors(q,previous);const distance=motion.length(),direction=site.yaw+other.heading;
        if(distance>.004)assert((motion.x*Math.sin(direction)+motion.z*Math.cos(direction))/distance>.98);
        assert(Math.abs(other.metres-priorMetres-distance)<.0013);
      }
      if(kind==="pair")assert(p.distanceTo(q)>.65);
      if(kind==="dog"){
        const yaw=site.yaw+primary.heading,dx=q.x-p.x,dz=q.z-p.z;
        assert(dx*Math.cos(yaw)-dz*Math.sin(yaw)>.36);
        assert(p.distanceTo(q)<1.05);
      }
      previous.copy(q);priorMetres=other.metres;
    }
  }
});
