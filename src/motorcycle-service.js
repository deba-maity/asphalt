import {shoeSounds} from "./footsteps.js";
import {pitReplyAt} from "./scene-foley.js";
import {BoxGeometry,CylinderGeometry,Group,MathUtils,Mesh,MeshStandardMaterial,Vector3} from "three";
import {getawayPerformer} from "./getaway-cast.js";
import {heightBesideVehicle} from "./road-projection.js";
import {serviceRemaining} from "./pit-lane.js";
import {serviceSeconds} from "./race-format.js";
import {wearRoadHelmet} from "./riding-helmet.js";

const {smoothstep:smooth,clamp,lerp}=MathUtils;
const v=()=>new Vector3();
function progressRate(t,begin,end){
  const u=clamp((t-begin)/(end-begin),0,1);
  return 6*u*(1-u)/(end-begin);
}

export function openBikeService(game,kiss,stopNumber){
  game.pitPerformance?.close();
  const player=game.player,bike=player.mesh,data=bike.userData;
  const shoes=shoeSounds();
  const stage=new Group();stage.name="Motorcycle service crew";game.scene.add(stage);
  const axle=v(),grip=v(),bolt=v(),hand=v(),other=v(),eye=v(),aim=v(),cameraMark=v(),local=v();
  const tool=new Group(),steel=new MeshStandardMaterial({color:0xadb5ab,metalness:.82,roughness:.29});
  const bar=new Mesh(new BoxGeometry(.018,.024,.16),steel),socket=new Mesh(new CylinderGeometry(.026,.026,.055,10),steel);
  bar.position.z=.075;socket.rotation.z=Math.PI/2;tool.add(bar,socket);stage.add(tool);tool.visible=false;
  const pivots=[v(),v()],faces=[v(),v()],axis=v(),up=v(),contact=v(),offset=v();
  let mechanic=null,closed=false;
  const repair=player.health<65 || stopNumber%2===0;
  const state={ready:null,frame,close};game.pitPerformance=state;
  state.ready=getawayPerformer("mechanic").then(actor=>{
    if(closed){actor.dispose();return;}
    mechanic=actor;actor.root.name="Pit mechanic";stage.add(actor.root);
  }).catch(()=>{});

  function pitKiss(driver,guest,weight){
    const temple=driver.bones.Bip01LEye,mouth=guest.bones.Bip01MUpperLip;
    driver.leanOnBike(0,true,0,0,.92*weight);
    guest.kissPosture(.08*weight,-.19*weight,weight);
    mouth.getWorldPosition(eye);driver.attend(eye,weight);
    temple.getWorldPosition(eye);guest.attend(eye,.58*weight);
    driver.bones.Bip01Spine.getWorldPosition(pivots[0]);
    guest.bones.Bip01Spine.getWorldPosition(pivots[1]);
    temple.getWorldPosition(faces[0]);mouth.getWorldPosition(faces[1]);
    // The lips meet the padded cheek of the open helmet. Find a mark both
    // seated bodies can reach without translating either pelvis off its seat.
    offset.copy(faces[0]).sub(driver.bones.Bip01REye.getWorldPosition(local)).setLength(.046);
    offset.y-=.041;
    const r=pivots[0].distanceTo(faces[0]),s=pivots[1].distanceTo(faces[1]);
    pivots[1].sub(offset);axis.subVectors(pivots[1],pivots[0]);
    const distance=Math.max(.001,axis.length());axis.divideScalar(distance);
    const along=clamp((r*r-s*s+distance*distance)/(2*distance),-r,r);
    up.copy(offset).multiplyScalar(4.1);up.y=1;
    up.addScaledVector(axis,-up.dot(axis)).normalize();
    contact.copy(pivots[0]).addScaledVector(axis,along).addScaledVector(up,Math.sqrt(Math.max(0,r*r-along*along)));
    driver.leanToContact(temple,contact,weight);
    temple.getWorldPosition(contact).add(offset);guest.leanToContact(mouth,contact,weight);
    driver.bones.Bip01LUpperArm.getWorldPosition(hand);
    guest.bones.Bip01LHand.getWorldPosition(other).lerp(hand,weight);
    guest.reachFor("L",other,undefined,.36*weight);guest.grasp("L",.38*weight);
    data.rider.arms[1].glove.getWorldPosition(hand);driver.reachFor("R",hand,undefined,.40*weight);
    guest.bones.Bip01LForearm.getWorldPosition(hand);
    driver.bones.Bip01LHand.getWorldPosition(other).lerp(hand,weight);
    driver.reachFor("L",other,undefined,.34*weight);driver.grasp("L",.32*weight);
    wearRoadHelmet(guest,bike,true,1,local);
  }
  function frame(){
    if(!player.pit || closed)return false;
    const t=serviceSeconds-serviceRemaining(player.pit);
    game.startGrid?.update(game);
    bike.getWorldPosition(stage.position);stage.position.y=player.surfaceY??game.world.roadSurfaceY;
    stage.rotation.y=bike.rotation.y;stage.updateWorldMatrix(true,false);
    stage.worldToLocal(data.frontFork.getWorldPosition(axle));
    stage.worldToLocal(data.rider.arms[1].glove.getWorldPosition(grip));
    bolt.copy(grip);
    if(!repair)bolt.lerp(axle,.39);
    bolt.x=repair?grip.x:Math.min(grip.x,.19);
    const approach=smooth(t,0,1.20),leave=smooth(t,3.57,4.99);
    const work=smooth(t,.72,1.47)*(1-smooth(t,3.27,3.86));
    const x=2.05-1.39*approach+1.07*leave,z=axle.z+.18+.30*(1-approach)+.19*leave;
    if(mechanic){
      const speed=1.42*progressRate(t,0,1.2)+1.09*progressRate(t,3.57,4.99);
      const root=mechanic.root;stage.localToWorld(local.set(x,0,z));
      root.position.set(x,heightBesideVehicle(player,local)-stage.position.y-.29*work,z);
      // A step back clears the front wheel, then the shoulders open toward the line.
      root.rotation.y=-1.76+.69*smooth(t,3.62,4.8);
      mechanic.pose(t+.32,1.42*approach-1.09*leave,speed,{crouch:.64*work,reach:.22*work,gradeX:player.roadSlopeX,gradeZ:player.roadSlopeZ});
      if(work>0){
        for(const [i,side] of ["L","R"].entries()){
          hand.set(x+(i?.08:-.10),.087,z+(i?.13:-.16));
          stage.localToWorld(hand);hand.y=heightBesideVehicle(player,hand)+.087;
          mechanic.stepFoot(side,hand,0,work);
        }
      }
      const gripTool=smooth(t,.93,1.48)*(1-smooth(t,3.08,3.55));
      tool.visible=gripTool>.84 && !repair;
      tool.position.copy(bolt);tool.rotation.x=.48*Math.sin((t-1.5)*7);
      hand.copy(bolt);
      if(!repair){local.set(0,0,.14).applyQuaternion(tool.quaternion);hand.add(local);}
      hand.x+=.045;stage.localToWorld(hand);
      mechanic.bones.Bip01RHand.getWorldPosition(other).lerp(hand,gripTool);
      if(gripTool){mechanic.reachFor("R",other,undefined,.5*gripTool);mechanic.grasp("R",gripTool*.66);}
      hand.copy(grip);hand.z+=.06;stage.localToWorld(hand);
      const steady=smooth(t,.74,1.41)*(1-smooth(t,3.23,3.75));
      mechanic.bones.Bip01LHand.getWorldPosition(other).lerp(hand,steady);
      if(steady){mechanic.reachFor("L",other,undefined,.43*steady);mechanic.grasp("L",steady*.32);}
      mechanic.attend(stage.localToWorld(eye.copy(bolt)),.85*work);
      shoes.sync(mechanic,game.audio?.enabled && !game.paused,.16);
    }
    const cast=data.roadCast;
    if(cast){
      cast.update(game.time);
      const [driver,passenger]=cast.actors;
      if(driver){
        const turn=smooth(t,3.11,3.59)*(1-smooth(t,3.77,4.20));
        const greeting=kiss && passenger?turn:0;
        if(mechanic && !greeting){
          mechanic.bones.Bip01LEye.getWorldPosition(eye);
          driver.attend(eye,.63*smooth(t,.35,1.3)*(1-smooth(t,2.99,3.55)));
        }
        if(greeting)pitKiss(driver,passenger,greeting);
        if(kiss && passenger && t>=pitReplyAt)passenger.speak(passenger.role+"-kiss",t-pitReplyAt,.43);
        wearRoadHelmet(driver,bike,false,1,local);
      }
    }
    const detail=game.reducedMotion?0:smooth(t,.45,1.65), goodbye=kiss && !game.reducedMotion?smooth(t,2.85,3.76):0;
    const aspect=game.camera.aspect,extra=Math.max(0,1.38/aspect-1)*1.2;
    cameraMark.set(-2.94-extra+.58*detail-.06*goodbye,1.54-.20*detail+.23*goodbye,axle.z-1.78+.42*detail+2.20*goodbye);
    aim.set(.16,.91+.05*detail+.43*goodbye,lerp(axle.z+.42,axle.z+.77,goodbye));
    game.camera.position.copy(stage.localToWorld(cameraMark));
    game.camera.lookAt(stage.localToWorld(aim));game.camera.fov=51;game.camera.updateProjectionMatrix();
    game.cameraReady=false;
    return true;
  }
  function close(){
    if(closed)return;
    closed=true;shoes.pause();mechanic?.dispose();stage.removeFromParent();
    bar.geometry.dispose();socket.geometry.dispose();steel.dispose();
    if(game.pitPerformance===state)game.pitPerformance=null;
    game.cameraReady=false;
  }
  return state;
}
