import {damp,spring} from "./timing.js";

const clamp=(x,a,b)=>Math.max(a,Math.min(b,x));
function surface(x,z) {
  // A stationary surface: both axles encounter the same crest at different
  // moments. Reversing over a patch reproduces the same input in reverse.
  return .51*Math.sin(.63*x+.39*z)+.32*Math.sin(.81*z-.29*x)+.17*Math.sin(1.77*x-.93*z);
}

export function newSuspension(){
  return {heave:0,heaveVelocity:0,pitch:0,pitchVelocity:0,roll:0,rollVelocity:0,grade:null,rough:0,shift:0,fork:0};
}

export function suspensionStep(state,spec,span,position,yaw,speed,acceleration,steer,yawRate,grade,loose,shifted,dt) {
  if(!(dt>0 && Number.isFinite(dt)))return state;
  const bike=spec.kind==="bike",heavy=spec.kind==="monster" || spec.kind==="heavy";
  const rally=spec.profile==="rally" || spec.profile==="dirt",pace=Math.abs(speed);
  const softness=heavy?1.5:rally?1.25:bike?1.18:1;
  state.rough=damp(state.rough,loose?1:0,8,dt);
  state.grade=damp(state.grade??grade,grade,9,dt);
  state.shift=shifted?1:state.shift*Math.exp(-dt*20);
  const strength=(.007+.085*state.rough)*Math.min(1,pace/8);
  const sin=Math.sin(yaw),cos=Math.cos(yaw);
  const front=span?.frontZ??-1.25,rear=span?.rearZ??1.25;
  const surfaceAt=(axle,side)=>strength*surface(position.x+sin*axle+cos*side,position.z+cos*axle-sin*side);
  const nose=surfaceAt(front,0),tail=surfaceAt(rear,0);
  const roadRoll=bike?0:(surfaceAt(0,.80)-surfaceAt(0,-.80))*.28;
  const lateral=Number.isFinite(yawRate)?speed*yawRate:steer*pace*.92;
  const targetPitch=clamp(softness*acceleration*.0021,-.062,.059)+(nose-tail)/(rear-front || 2.5)
    +.60*(state.grade-grade)-state.shift*.031;
  const targetRoll=bike?0:clamp(-lateral*.0048*softness,-.095,.095)+roadRoll;
  [state.heave,state.heaveVelocity]=spring(state.heave,state.heaveVelocity,(nose+tail)*.55,heavy?12:17,dt);
  [state.pitch,state.pitchVelocity]=spring(state.pitch,state.pitchVelocity,targetPitch,bike?15:12,dt);
  [state.roll,state.rollVelocity]=spring(state.roll,state.rollVelocity,targetRoll,heavy?9:12,dt);
  state.fork=damp(state.fork,bike?clamp(-acceleration*.0031-nose*.53,0,.088):0,15,dt);
  return state;
}
