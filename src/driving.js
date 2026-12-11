import { looseSurfaceTyres } from './race-format.js';
import { damp } from './timing.js';
const clamp = (x, lo, hi) => Math.max(lo, Math.min(hi, x));

// Score distance actually travelled sideways. A stationary handbrake, a wall
// correction or driving straight with the handbrake held cannot farm nitro.
export function scoreDrift(actor,fromX,fromZ,dt) {
  const end=actor.mesh.position, metres=Math.hypot(end.x-fromX,end.z-fromZ);
  const sliding=actor.onRoad && actor.drifting && !actor.boosting && Math.abs(actor.slip)>.065;
  const validStep = metres <= Math.abs(actor.speed)*dt+1.2;
  actor.dareTravelStep = validStep ? metres : 0;
  actor.dareDriftStep = sliding ? actor.dareTravelStep : 0;
  if(sliding && validStep) {
    actor.driftMetres=(actor.driftMetres||0)+metres;
    actor.boost=Math.min(100,actor.boost+metres*.32);
  }else if(actor.driftMetres) {
    if(actor.driftMetres>=5) {
      actor.lastDrift=Math.round(actor.driftMetres);actor.driftNotice=1.6;
    }
    actor.driftMetres=0;
  }
  actor.driftNotice=Math.max(0,(actor.driftNotice||0)-dt);
}

export const nitroBonusKph = 50;
export const motorcycleBackingSpeed = .96;
const spoolSeconds = 1.45;

export function engineAcceleration(spec) {
  return 4 + spec.accel * (spec.kind === 'bike' ? .115 : spec.kind === 'heavy' ? .078 : .105);
}

// Lightweight arcade dynamics: a real travel vector catches up with the
// chassis heading. Releasing drift recovers grip continuously, not by snapping
// the car sideways. All rates use seconds and are shared across render modes.
export function driveStep(state, input, spec, dt) {
  if (!Number.isFinite(dt) || dt <= 0) return state;
  const bike = spec.kind === 'bike', heavy = spec.kind === 'heavy', monster = spec.kind === 'monster';
  const tyres = state.onGravel ? looseSurfaceTyres(spec, !!state.roadBranch) : null;
  const top = (spec.maxSpeed || (bike ? 240 : monster ? 155 : heavy ? 185 : 285)) / 5.7;
  const gas = clamp(Number(input.gas) || 0, 0, 1), brake = clamp(Number(input.brake) || 0, 0, 1);
  const steerTarget = clamp(Number(input.steer) || 0, -1, 1);
  const before = state.speed;
  if (brake > .01) {
    const deceleration=(5+spec.braking*.12)*brake;
    // A stopped motorcycle is walked back by its rider. Braking from speed
    // still uses the full front and rear brakes right up to a standstill.
    if(bike && state.speed<deceleration*dt){
      const pushing=dt-Math.max(0,state.speed)/deceleration;
      state.speed=Math.min(0,state.speed)-1.48*brake*pushing;
    }else state.speed-=deceleration*dt;
  }
  else if (gas > .01) state.speed += engineAcceleration(spec) * (tyres?.[1] ?? 1) * gas * dt;
  else state.speed *= Math.exp(-dt * (bike && state.speed<0 ? 4.2 : input.hand ? 1.5 : .36));
  if(!input.boost)state.boostEmpty=false;
  const boosting = !!input.boost && !state.boostEmpty && state.boost > 0 && state.speed > 10 && brake < .1;
  state.boost = clamp(state.boost + (boosting ? -20 : 5.5) * dt, 0, 100);
  if(boosting && state.boost===0)state.boostEmpty=true;
  const spool = clamp((state.nitroSpool || 0) + dt * (boosting ? 1 / spoolSeconds : -1 / .85), 0, 1);
  state.nitroSpool = spool;
  state.nitroPressure = spool * spool * (3 - 2 * spool);
  if (boosting) state.speed += (bike ? 13 : heavy || monster ? 9 : 12) * state.nitroPressure * dt;
  if (input.hand && state.speed > 0) state.speed *= Math.exp(-dt * .38);
  const terrainLimit = top * (tyres?.[0] ?? 1);
  const headroom = tyres ? Math.min(nitroBonusKph / 5.7 * tyres[0], (top - terrainLimit) * .79) : nitroBonusKph / 5.7;
  const limit = terrainLimit + state.nitroPressure * headroom;
  // A closed valve or a change of surface takes speed off progressively.
  const maximum = before > limit ? Math.max(limit, before - (tyres ? 11 : 7) * dt) : limit;
  state.speed = clamp(state.speed, bike ? -motorcycleBackingSpeed : -top * .24, maximum);
  state.steerInput = damp(state.steerInput || 0, steerTarget, steerTarget ? 8 : 11, dt);
  const steer = Math.abs(state.steerInput) < .008 ? 0 : state.steerInput;
  const ratio = clamp(Math.abs(state.speed) / top, 0, 1);
  const grip = (.45 + spec.handling * .009) * (bike ? 1.12 : monster ? .62 : heavy ? .68 : 1) * (tyres?.[2] ?? 1);
  const drifting = !!input.hand && state.speed > 12 && Math.abs(steer) > .08;
  const targetYaw = -steer * (.5 + grip) * (state.speed < 0 ? -1 : 1) *
    clamp(Math.abs(state.speed) / (bike && state.speed<0 ? 4.2 : 12), 0, 1.05) * (1 - ratio * .52) * (drifting ? 1.55 : 1);
  // The tyres take up a change of line as the motorcycle rolls into its bank.
  // Retain direct steering at walking pace, including when pushing backwards.
  const yawRate=bike && state.speed>4?damp(state.yawRate||0,targetYaw,13-4*ratio,dt):targetYaw;
  state.heading += yawRate * dt;
  const forwardX = -Math.sin(state.heading), forwardZ = -Math.cos(state.heading);
  const traction = drifting ? (bike ? 3.4 : 2.0) : (10 + grip * 3) * (tyres?.[2] ?? 1);
  state.velocityX = damp(state.velocityX || 0, forwardX * state.speed, traction, dt);
  state.velocityZ = damp(state.velocityZ || 0, forwardZ * state.speed, traction, dt);
  // Brakes reduce existing momentum as well as the requested forward speed.
  if (brake > .1 && before > 0) {
    const drag = Math.exp(-dt * brake * 1.5);
    state.velocityX *= drag; state.velocityZ *= drag;
  }
  const lateral = state.velocityX * -forwardZ + state.velocityZ * forwardX;
  state.slip = Math.atan2(lateral, Math.max(1, Math.abs(state.speed)));
  state.acceleration = (state.speed - before) / dt;
  state.yawRate = yawRate;
  state.boosting = boosting; state.drifting = drifting;
  return state;
}
