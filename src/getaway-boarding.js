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
    const turn=(a,b,u)=>a+Math.atan2(Math.sin(b-a),Math.cos(b-a))*u;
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
      const s=i?1:-1, offset=i?.15:0;
      const boarding=leaving?1-smoothstep(t,.22+offset,1.52+offset):smoothstep(t,1.28+offset,2.48+offset);
      const start=leaving?1.40+offset:0,end=leaving?2.9:1.37+offset;
      const u=THREE.MathUtils.clamp((t-start)/(end-start),0,1);
      const fraction=u*u*(3-2*u),walking=leaving?fraction:1-fraction;
      const distance=leaving?2.15+i*.38:Math.hypot(.83,2.3+i*.46);
      const pace=distance*6*u*(1-u)/(end-start);
      this.local.set(s*lerp(width+.49,bike?0:width*.32,boarding),0,z+(bike && i?.46:0));
      if(!leaving){this.local.x+=s*walking*.83;this.local.z+=walking*(2.3+i*.46);}
      car.localToWorld(this.local);this.point.copy(this.local);
      let yaw=car.rotation.y+(leaving?s*Math.PI/2:-s*Math.PI/2);
      if(leaving){
        this.heading.copy(game.getaway.pad.position).sub(this.point);this.heading.y=0;this.heading.normalize();
        this.point.addScaledVector(this.heading,walking*distance);
        yaw=turn(yaw,Math.atan2(this.heading.x,this.heading.z),smoothstep(t,1.27+offset,1.91+offset));
      }else{
        yaw=turn(car.rotation.y+Math.PI+s*.27,yaw,smoothstep(t,.83+offset,1.58+offset));
      }
      actor.root.visible=boarding<.94;
      actor.root.position.set(this.point.x,y+.018-boarding*(bike?.19:.66),this.point.z);
      actor.root.rotation.y=yaw;
      actor.pose(time+i,distance*fraction+i*.27,pace,{climb:(bike?.91:.36)*Math.sin(boarding*Math.PI),
        crouch:boarding,reach:openness*(1-boarding)*.62,look:s*.18*Math.sin(boarding*Math.PI)});
      if(this.doors && openness>.16 && boarding<.88 && walking<.13){
        this.local.set(s*(width+.38*openness),.79,z+.20);car.localToWorld(this.local);
        actor.reachFor(i?"R":"L",this.local);
      }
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
