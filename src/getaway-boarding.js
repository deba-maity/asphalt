import * as THREE from "three";
import {getawayPerformer} from "./getaway-cast.js";
import {rigBoardingDoors} from "./boarding-doors.js";
import {seatBikePassenger} from "./vehicle.js";
import {dismountSeconds,releaseSeconds} from "./getaway-timeline.js";

// The live edit between the films and the road uses the player's own vehicle,
// paint and actual tyre contact plane on every district and vehicle class.
export class GetawayBoarding {
  constructor(world){
    this.group=new THREE.Group();this.group.name="Getaway crew";world.group.add(this.group);
    this.group.visible=false;this.actors=[];this.closed=false;
    this.local=new THREE.Vector3();this.point=new THREE.Vector3();this.heading=new THREE.Vector3();
    Promise.allSettled([getawayPerformer("driver"),getawayPerformer("partner")]).then(results=>{
      for(const [index,r] of results.entries())if(r.status==="fulfilled"){
        if(this.closed){r.value.dispose();continue;}
        this.actors[index]=r.value;this.group.add(r.value.root);
      }
    });
  }
  stage(game,time,leaving){
    const player=game.player,car=player.mesh,bike=player.spec.kind==="bike";
    if(!this.active){
      this.active=true;
      this.doors=bike?null:rigBoardingDoors(car);
      if(bike){
        this.pillion=seatBikePassenger(car,{id:"sable",color:"#925756"});
        this.rider=car.userData.rider?.lod;
      }
    }
    const {smoothstep,lerp}=THREE.MathUtils;
    const duration=leaving?dismountSeconds:releaseSeconds;
    const t=THREE.MathUtils.clamp(time,0,duration);
    const width=this.doors?.halfWidth??.50,z=this.doors?.doorZ??.03,y=player.surfaceY??0;
    const openness=leaving?smoothstep(t,0,.60)*(1-smoothstep(t,1.55,2.31)):smoothstep(t,.48,1.02)*(1-smoothstep(t,2.22,2.82));
    this.doors?.open(openness,openness);
    this.group.visible=true;
    if(bike){if(this.pillion)this.pillion.visible=leaving?t<.49:t>2.03;if(this.rider)this.rider.visible=leaving?t<.30:t>1.91;}
    car.updateWorldMatrix(true,false);
    for(const [i,actor] of this.actors.entries()){
      if(!actor)continue;
      const s=i?1:-1, offset=i?.13:0;
      const boarding=leaving?1-smoothstep(t,.25+offset,1.45+offset):smoothstep(t,1.27+offset,2.38+offset);
      const walking=leaving?smoothstep(t,1.36+offset,2.88):1-smoothstep(t,0,1.36+offset);
      this.local.set(s*lerp(width+.49,bike?0:width*.34,boarding),0,z+(bike&&i?.46:0));
      if(!leaving){this.local.x+=s*walking*.83;this.local.z+=walking*(2.3+i*.46);}
      car.localToWorld(this.local);this.point.copy(this.local);
      let yaw=car.rotation.y+(leaving?s*Math.PI/2:-s*Math.PI/2);
      if(leaving && walking>0){
        this.heading.copy(game.getaway.pad.position).sub(this.point);this.heading.y=0;this.heading.normalize();
        this.point.addScaledVector(this.heading,walking*(2.15+i*.38));
        yaw=Math.atan2(this.heading.x,this.heading.z);
      }else if(!leaving && walking>.035)yaw=car.rotation.y+Math.PI+s*.22;
      const visible=leaving?t>.46+offset:t<2.16+offset;
      actor.root.visible=visible;actor.root.position.set(this.point.x,y+.02-boarding*(bike?.17:.62),this.point.z);
      actor.root.rotation.y=yaw;
      actor.pose(time+i,walking*2.65+i*.27,walking>0 && walking<1?2.1:0,{climb:bike?boarding*.6:0,crouch:boarding,reach:openness*.55});
    }
  }
  stow(riding=true){
    if(!this.active)return;
    this.active=false;this.group.visible=false;this.doors?.dispose();this.doors=null;
    if(this.rider)this.rider.visible=riding;
    if(this.pillion)this.pillion.visible=riding;
  }
  dispose(){
    this.closed=true;this.stow();for(const actor of this.actors)actor?.dispose();this.group.removeFromParent();
  }
}
