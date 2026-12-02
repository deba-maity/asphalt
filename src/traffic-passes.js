import {passClearance} from "./contact.js";

// Only score a complete overtake. Each body must first be ahead, pass the
// driver's side with daylight between the panels, then clear the rear bumper.
export class TrafficPasses {
  constructor(){this.pending=new Map();this.count=0;}

  update(driver,traffic,time,bumped){
    const mesh=driver.mesh,pos=mesh.position;
    let reward=0;
    for(const car of traffic){
      const other=car.mesh,dx=other.position.x-pos.x,dz=other.position.z-pos.z;
      let run=this.pending.get(car);
      if(dx*dx+dz*dz>22*22 || Math.abs(pos.y-other.position.y)>1.35 ||
        !driver.onRoad || driver.speed<12 || driver.speed-car.speed<3 ||
        Math.cos(mesh.rotation.y-other.rotation.y)<.72){
        this.pending.delete(car);continue;
      }
      const gap=passClearance(mesh,other);
      if(!run){
        if(!bumped && gap.ahead>.4)this.pending.set(car,{start:time,nearest:Infinity,side:0,spoiled:false});
        continue;
      }
      if(gap.ahead>.4){
        run.start=time;run.nearest=Infinity;run.side=0;run.spoiled=bumped;continue;
      }
      if(bumped || time-run.start>5)run.spoiled=true;
      if(gap.ahead<=0 && gap.behind<=0){
        if(gap.space<.12 || (run.side && run.side!==gap.side))run.spoiled=true;
        run.nearest=Math.min(run.nearest,gap.space);run.side=gap.side;
      }
      if(gap.behind>.35){
        if(!run.spoiled && run.nearest<=1.45){this.count++;reward=run.side;}
        this.pending.delete(car);
      }
    }
    return reward;
  }
}
