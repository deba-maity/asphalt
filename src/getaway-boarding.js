import * as THREE from "three";
import {getawayPerformer,seatAt} from "./getaway-cast.js";
import {warmBank,buildBank} from "./bank-interior.js";
import {GetawayCurb} from "./getaway-curb.js";
import {getawayProps} from "./getaway-props.js";
import {rigBoardingDoors} from "./boarding-doors.js";
import {filmFleet} from "./fleet.js";
import {createVehicle,disposeVehicle,seatBikePassenger} from "./vehicle.js";
import {dismountSeconds,releaseSeconds} from "./getaway-timeline.js";

const {smoothstep:smooth,lerp,clamp}=THREE.MathUtils;
const turn=(a,b,u)=>a+Math.atan2(Math.sin(b-a),Math.cos(b-a))*u;
const doorSound=new URL("./cinematic/getaway-door.mp3",import.meta.url).href;
const saddleSound=new URL("./cinematic/getaway-saddle.mp3",import.meta.url).href;

// The bank and curb share the same two performers and holdall. The curb uses the player's vehicle.
export class GetawayBoarding {
  constructor(world){
    this.group=new THREE.Group();this.group.name="Getaway crew";world.group.add(this.group);
    this.group.visible=false;this.actors=[];this.closed=false;
    this.props=getawayProps();this.group.add(this.props.bag);
    this.reflector=new THREE.PointLight(0x7398d8,0,9,2);this.group.add(this.reflector);
    this.local=new THREE.Vector3();this.point=new THREE.Vector3();this.heading=new THREE.Vector3();this.grip=new THREE.Vector3();this.seatTarget=new THREE.Vector3();this.sole=new THREE.Vector3();
    this.curb=new GetawayCurb(world);
    this.bankLoading=true;
    this.ready=Promise.allSettled([getawayPerformer("courier",true),getawayPerformer("lookout",true)]).then(results=>{
      for(const [index,r] of results.entries())if(r.status==="fulfilled"){
        if(this.closed){r.value.dispose();continue;}
        const actor=r.value;this.actors[index]=actor;this.group.add(actor.root);
        if(!index)this.props.dress(actor);
        if(this.curb.group.visible)this.curb.include(actor.root);
      }
    });
    const clerk=getawayPerformer("driver",true).then(actor=>{
      if(this.closed){actor.dispose();return null;}
      this.clerk=actor;return actor;
    }).catch(()=>null);
    Promise.all([this.ready,warmBank(),clerk]).then(([,maps,teller])=>{
      if(!this.closed && this.actors[0] && this.actors[1])this.bank=buildBank(maps,teller);
    }).catch(error=>console.warn("Meridian interior could not load",error)).finally(()=>{this.bankLoading=false;});
  }

  prepareVehicle(spec,color,detailed=true){
    this.sound=new Audio(spec.kind==="bike"?saddleSound:doorSound);
    this.sound.preload="auto";this.sound.volume=.79;
    const model=detailed && filmFleet(spec.asset);
    if(!model)return;
    model.load(true).then(()=>{
      if(this.closed)return;
      this.hero=createVehicle(spec,color,false,true);
      this.hero.visible=false;this.group.parent.add(this.hero);
    }).catch(()=>{});
  }
  stage(game,time,leaving){
    this.bank?.release();
    const player=game.player,bike=player.spec.kind==="bike";
    if(this.active && this.sourceCar!==player.mesh)this.stow();
    const car=this.active?this.rigCar:!leaving && this.hero?this.hero:player.mesh;
    if(car!==player.mesh){
      car.position.copy(player.mesh.position);car.quaternion.copy(player.mesh.quaternion);car.scale.copy(player.mesh.scale);
      car.visible=true;player.mesh.visible=false;
    }
    if(!this.active){
      this.sourceCar=player.mesh;this.rigCar=car;this.active=true;this.lastT=-1;
      this.doors=bike?null:rigBoardingDoors(car);
      if(bike){
        this.pillion=car.userData.pillion || seatBikePassenger(car,{id:"sable",name:"Courier",color:"#495555"});
        if(!leaving){this.ridingScale=car.scale.clone();car.scale.multiplyScalar(.82);}
        this.rider=car.userData.rider?.lod;
      }
      if(!leaving)this.curb.show(car,this);
    }
    this.group.visible=true;car.updateWorldMatrix(true,false);
    this.reflector.visible=!leaving;
    if(leaving){this.dismount(game,time);return;}
    const t=clamp(time,0,releaseSeconds);
    const lightTurn=game.reducedMotion?.32:.5-.5*Math.cos(t*4.5);
    this.reflector.color.setRGB(.16+.65*lightTurn,.21+.13*(1-lightTurn),.83-.59*lightTurn);
    this.reflector.intensity=game.reducedMotion?5:6+3*Math.sin(t*3.7);
    car.localToWorld(this.reflector.position.set(-2.2,1.79,-1.80+1.38*lightTurn));
    const sweep=offset=>smooth(t,.86+offset,1.38+offset)*(1-smooth(t,2.30+offset,2.75+offset));
    this.doors?.open(sweep(.13),sweep(0));
    if(this.rider)this.rider.visible=!this.actors[1] && t>2.12;
    if(this.pillion)this.pillion.visible=!this.actors[0] && t>2.36;
    for(const [i,actor] of this.actors.entries())if(actor)this.arrive(game,t,i,actor);
    const audible=game.audio.enabled && !game.paused && !document.hidden;
    if(this.sound){
      if(!audible && !this.sound.paused)this.sound.pause();
      if(audible && Math.abs(this.sound.currentTime-t)>.26 && this.sound.readyState>=1)this.sound.currentTime=t;
      if(audible && this.sound.paused && !this.sound.ended && !this.soundStarting && !this.soundBlocked){
        this.soundStarting=true;
        this.sound.play().catch(e=>{this.soundBlocked=e.name!=="AbortError";}).finally(()=>{this.soundStarting=false;});
      }
    }
    this.lastT=t;
  }

  arrive(game,t,i,actor){
    const player=game.player,car=this.rigCar,bike=player.spec.kind==="bike",side=i?-1:1,offset=.13*i;
    const width=this.doors?.halfWidth??.46,z=this.doors?.doorZ??-.12;
    const seat=this.doors?.seatY??.72,y=player.surfaceY??0;
    const age=Math.max(0,t-offset),stop=1.08,distance=i?2.85:2.54;
    const q=clamp(age/stop,0,1);
    // Enter the shot mid-stride. Brake over the last two steps at the handle.
    const remain=(1-q)**1.44,metres=distance*(1-remain),pace=distance*1.44/stop*(1-q)**.44;
    const seated=clamp((age-1.12)/1.36,0,1),sill=smooth(age,1.17,1.80);
    const board=bike?smooth(age,1.25,2.48):seatAt("seat",seated);
    const inside=bike?0:width*.39,threshold=width+(bike?.15:.41);
    const fore=z+(bike && !i?.53:0);
    this.local.set(side*(lerp(threshold,inside,board)+.70*remain),0,fore+.16+remain*distance-board*.11);
    car.localToWorld(this.local);
    const ground=actor.root.position.set(this.local.x,y+.002,this.local.z);
    const lower=bike?.18:clamp(.95-seat,.38,.67);
    ground.y-=lower*(bike?board:seatAt("drop",seated))+.045*Math.sin(sill*Math.PI);
    const ahead=car.rotation.y+Math.PI;
    const faceDoor=car.rotation.y-side*Math.PI/2;
    const approach=ahead+side*.25;
    actor.root.rotation.y=turn(turn(approach,faceDoor,smooth(age,.56,1.21)),ahead,smooth(age,1.36,2.42));
    actor.root.visible=bike || board<.94;
    actor.pose(age+i*.37,metres+i*.72+.38,pace,{hurry:1,crouch:bike?board*.73+.29*Math.sin(sill*Math.PI):board*.37,
      climb:bike?.81*Math.sin(board*Math.PI):0,look:side*.22*(1-board)});
    if(bike && this.pillion && car.userData.rider){
      this.mountBike(car,actor,i,age,board);
    }else if(this.doors){
      actor.enterSeat(seated,side);
      // The inside shoe leads over the sill while the trailing shoe supports
      // the weight outside. Both then turn into the front footwell.
      const footWeight=smooth(age,.99,1.25)*(1-smooth(age,2.30,2.52));
      if(footWeight>0){
        for(const [j,foot] of (i?["R","L"]:["L","R"]).entries()){
          const crossing=smooth(age,1.23+j*.35,1.91+j*.32);
          this.point.set(side*lerp(threshold+(j?.075:-.04),inside+(j?.10:-.08),crossing),
            .075+.17*Math.sin(crossing*Math.PI)+crossing*.10,fore+(.14*j)-.27*crossing);
          car.localToWorld(this.point);actor.stepFoot(foot,this.point,.12*Math.sin(crossing*Math.PI),footWeight);
        }
      }
      const grip=smooth(age,.56,.88)*(1-smooth(age,1.28,1.56));
      if(grip>0){
        const hand=i?"R":"L";this.doors.handle(side,this.point);
        actor.bones["Bip01"+hand+"Hand"].getWorldPosition(this.grip).lerp(this.point,grip);
        actor.reachFor(hand,this.grip);actor.grasp(hand,grip*.77);
      }
    }
    if(!i)this.carryBag(car,actor,age,metres,pace,fore,width,seat,bike);
  }

  mountBike(car,actor,driver,t,board){
    const rider=car.userData.rider,side=driver?-1:1;
    const mount=driver?rider.hips:this.pillion;
    mount.getWorldPosition(this.seatTarget);
    actor.leanOnBike(board,driver);
    // The rider rises on the near peg before settling onto the actual saddle.
    // Align the captured pelvis itself, so different statures share a seat.
    actor.bones.Bip01Pelvis.getWorldPosition(this.heading);
    this.heading.subVectors(this.seatTarget,this.heading);
    actor.root.position.addScaledVector(this.heading,board);
    actor.root.position.y+=.10*Math.sin(board*Math.PI);
    actor.root.updateWorldMatrix(true,false);
    const saddle=car.worldToLocal(this.seatTarget);
    for(const [j,hand] of ["L","R"].entries()){
      const legSide=j?1:-1,near=legSide===side;
      const rise=near?smooth(t,1.20,1.83):smooth(t,1.41,2.36);
      const weight=smooth(t,1.05,1.38);
      this.point.set(side*(near?.65:.76),.095,saddle.z+(near?-.13:.28));
      car.localToWorld(this.point);
      if(driver)rider.legs[j].boot.getWorldPosition(this.sole);
      else car.localToWorld(this.sole.set(legSide*.29,saddle.y-.57,saddle.z+.035));
      this.point.lerp(this.sole,rise);
      this.point.y+=Math.sin(rise*Math.PI)*(near?.17:.82);
      this.point.z+=Math.cos(car.rotation.y)*.30*Math.sin(rise*Math.PI)*(near?0:1);
      this.point.x+=Math.sin(car.rotation.y)*.30*Math.sin(rise*Math.PI)*(near?0:1);
      actor.stepFoot(hand,this.point,.16*Math.sin(rise*Math.PI),weight);
      // The lookout takes both grips. The courier braces his free hand on
      // the lookout and keeps the holdall with him on the pillion.
      if(!driver && hand==="R")continue;
      if(driver)rider.arms[j].glove.getWorldPosition(this.point);
      else car.localToWorld(this.point.set(-.21,saddle.y+.19,saddle.z-.42));
      const grip=smooth(t,driver?.70:1.40,driver?1.44:2.18);
      if(grip){
        actor.bones["Bip01"+hand+"Hand"].getWorldPosition(this.grip).lerp(this.point,grip);
        actor.reachFor(hand,this.grip);actor.grasp(hand,grip*.75);
      }
    }
  }

  carryBag(car,actor,t,metres,pace,fore,width,seat,bike){
    const {bag}=this.props,load=smooth(t,1.02,1.97);
    const pendulum=Math.sin(metres*3.27+.6)*Math.min(1,pace/2.2);
    this.grip.set(-.30,.80+.055*pendulum,.045+.10*pendulum);
    actor.root.localToWorld(this.grip);
    if(bike && this.pillion){
      this.pillion.getWorldPosition(this.point);car.worldToLocal(this.point);
      this.point.x+=.31;this.point.y+=.12;this.point.z+=.11;
    }else this.point.set(width*.12,seat+.40,fore+.12);
    car.localToWorld(this.point);
    this.grip.lerp(this.point,load);
    this.grip.y+=Math.sin(load*Math.PI)*.31;
    actor.reachFor("R",this.grip);
    actor.grasp("R",1);
    const follow=actor.bones.Bip01RFinger21.getWorldPosition(this.local);
    follow.lerp(this.grip,smooth(load,.67,.96));bag.position.copy(follow);bag.position.y-=.246;
    bag.rotation.set(.11*pendulum+.20*Math.sin(load*Math.PI),turn(actor.root.rotation.y,car.rotation.y+.27,load),-.09*pendulum);
    bag.visible=bike || t<2.44;
  }

  dismount(game,time){
    const player=game.player,car=player.mesh,bike=player.spec.kind==="bike";
    const t=clamp(time,0,dismountSeconds),w=this.doors?.halfWidth??.50,z=this.doors?.doorZ??.03;
    const open=smooth(t,0,.60)*(1-smooth(t,1.55,2.31));this.doors?.open(open,open);
    if(this.pillion)this.pillion.visible=t<.49;
    if(this.rider)this.rider.visible=t<.30;
    this.props.bag.visible=false;
    for(const [i,actor] of this.actors.entries()){
      if(!actor)continue;
      const s=i?-1:1,offset=i*.15,board=1-smooth(t,.22+offset,1.52+offset);
      const start=1.40+offset,q=clamp((t-start)/(2.9-start),0,1),walk=q*q*(3-2*q),distance=2.15+i*.38;
      this.local.set(s*lerp(w+.49,bike?0:w*.32,board),0,z+(bike && !i?.46:0));car.localToWorld(this.local);
      this.heading.copy(game.getaway.pad.position).sub(this.local);this.heading.y=0;this.heading.normalize();
      this.point.copy(this.local).addScaledVector(this.heading,walk*distance);
      actor.root.visible=board<.94;
      actor.root.position.set(this.point.x,(player.surfaceY??0)+.018-board*(bike?.19:.66),this.point.z);
      actor.root.rotation.y=turn(car.rotation.y+s*Math.PI/2,Math.atan2(this.heading.x,this.heading.z),smooth(t,1.27+offset,1.91+offset));
      actor.pose(t+i,walk*distance+i*.27,distance*6*q*(1-q)/(2.9-start),{hurry:1,climb:(bike?.91:.36)*Math.sin(board*Math.PI),crouch:board,reach:open*(1-board)*.62});
      if(!i && board<.76){
        const swing=.065*Math.sin(walk*distance*4);
        this.grip.set(-.28,.84+swing,.10+swing);actor.root.localToWorld(this.grip);
        actor.reachFor("R",this.grip);actor.grasp("R",1);
        actor.bones.Bip01RFinger21.getWorldPosition(this.props.bag.position);
        this.props.bag.position.y-=.245;this.props.bag.rotation.set(swing,actor.root.rotation.y,-swing);
        this.props.bag.visible=true;
      }
    }
  }
  pause(paused){
    if(paused)this.sound?.pause();else this.soundBlocked=false;
  }
  stow(riding=true){
    this.bank?.release();
    if(!this.active)return;
    this.sound?.pause();this.active=false;this.group.visible=false;this.curb.hide();this.doors?.dispose();this.doors=null;
    if(this.rider)this.rider.visible=riding;
    if(this.pillion)this.pillion.visible=riding;
    if(this.ridingScale){this.sourceCar.scale.copy(this.ridingScale);this.ridingScale=null;}
    if(this.rigCar===this.hero){this.hero.visible=false;this.sourceCar.visible=true;}
    this.rigCar=null;this.sourceCar=null;this.rider=null;this.pillion=null;
  }
  dispose(){
    this.closed=true;this.stow();
    this.sound?.pause();
    if(this.hero){this.hero.removeFromParent();disposeVehicle(this.hero);}
    this.bank?.dispose();this.clerk?.dispose();this.curb.dispose();this.props.dispose();for(const actor of this.actors)actor?.dispose();this.group.removeFromParent();
  }
}
