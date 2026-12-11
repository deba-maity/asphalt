import {MathUtils,Vector3} from "three";

const marks={
  mira:[-.95,-.68,-.48],vega:[2.05,-4.57,1.25],hana:[-3.17,-3.41,.16],
  jules:[4.67,-5.23,-.80],sable:[-3.39,-2.56,2.92],noor:[5.25,-2.35,-1.12],
};
// Mira crosses to Hana to say hello. Noor goes over to Jules at the bar.
const visits={mira:[-1.89,-2.95,2.37,5.8],noor:[5.02,-3.99,-2.75,2.4]};
const ahead=new Vector3(),deltaYaw=(a,b)=>Math.atan2(Math.sin(b-a),Math.cos(b-a));

export function pubGuestMovement(role,floor){
  const [x,z,baseYaw]=marks[role],place=new Vector3(x,0,z),visit=visits[role];
  const path=visit && floor.route(place,new Vector3(visit[0],0,visit[1]));
  const length=path?.getLength()||0;
  const s={place,yaw:baseYaw,pace:0,metres:0,gesture:0,near:0,turn:0};
  let previous=null,along=0,direction=1,wait=visit?.[3]??0,visiting=false;
  function update(player,scheduled,reduced){
    const dt=MathUtils.clamp(player.age-(previous??player.age),0,.12);previous=player.age;
    const distance=Math.hypot(place.x-player.x,place.z-player.z);
    const speaking=player.partner===role,occupied=!!player.partner && !speaking;
    // A conversation at the bar belongs to its two speakers. Nearby friends
    // can finish a visit without turning the whole room towards the driver.
    s.near=(1-MathUtils.smoothstep(distance,1.48,3.12))*(occupied?.09:1);
    const engaged=speaking||scheduled||distance<(occupied?.96:2.0);
    if(!engaged && !reduced && path && !visiting){wait-=dt;if(wait<=0)visiting=true;}
    const remaining=direction>0?length-along:along;
    let desiredYaw=direction>0?baseYaw:visit[2],speed=0;
    if(visiting && !engaged && !reduced){
      path.getPointAt(MathUtils.clamp((along+direction*.22)/length,0,1),ahead);
      desiredYaw=Math.atan2(ahead.x-place.x,ahead.z-place.z);
      const facing=MathUtils.smoothstep(Math.cos(desiredYaw-s.yaw),.45,.95);
      speed=facing*Math.min(.89,Math.sqrt(remaining*3.1));
    }else{
      if(visiting)desiredYaw=s.yaw;
      if(occupied && role==="noor" && player.partner==="jules" && distance<2.6)
        desiredYaw=Math.atan2(3.42-place.x,-7.08-place.z);
      const playerYaw=Math.atan2(player.x-place.x,player.z-place.z);
      desiredYaw+=deltaYaw(desiredYaw,playerYaw)*(speaking?1:s.near*.57);
    }
    s.turn=deltaYaw(s.yaw,desiredYaw);
    s.yaw+=MathUtils.clamp(s.turn*(1-Math.exp(-dt*6.1)),-2.65*dt,2.65*dt);
    s.pace=MathUtils.lerp(s.pace,speed,1-Math.exp(-dt*(speed<s.pace?11:5.8)));
    if(visiting && s.pace>.007){
      const step=Math.min(remaining,s.pace*dt);along+=step*direction;s.metres+=step;
      path.getPointAt(MathUtils.clamp(along/length,0,1),place);
      if(remaining-step<.004){
        along=direction>0?length:0;path.getPointAt(along/length,place);
        direction*=-1;visiting=false;s.pace=0;wait=role==="mira"?8.7:11.3;
      }
    }
    const dancing=speaking || visiting || Math.abs(s.turn)>.28?0:1-s.near*.70;
    s.gesture=MathUtils.damp(s.gesture,dancing,8,dt);
    return s;
  }
  return {state:s,update};
}
