import {shoeSounds} from "./footsteps.js";
import {heightBesideVehicle} from "./road-projection.js";
import {motorcyclePerformance} from "./motorcycle-performance.js";
import {prepareRoadHelmet,parkRoadHelmet} from "./riding-helmet.js";
import * as THREE from "three";
import {seatAt} from "./getaway-cast.js";
import {takeBankOpening} from "./bank-opening.js";
import {GetawayCurb} from "./getaway-curb.js";
import {rigBoardingDoors} from "./boarding-doors.js";
import {filmFleet} from "./fleet.js";
import {createVehicle,disposeVehicle,seatBikePassenger} from "./vehicle.js";
import {dismountSeconds,departureSeconds} from "./getaway-timeline.js";

const {smoothstep:smooth,lerp,clamp}=THREE.MathUtils;
const turn=(a,b,u)=>a+Math.atan2(Math.sin(b-a),Math.cos(b-a))*u;
const doorSound=new URL("./cinematic/getaway-door.mp3",import.meta.url).href;
const saddleSound=new URL("./cinematic/getaway-saddle.mp3",import.meta.url).href;

// The bank and curb share the same two performers and holdall. The curb uses the player's vehicle.
export class GetawayBoarding {
  constructor(world,recordedBank=false){
    this.cast=takeBankOpening();this.shoes=shoeSounds();
    const {group,actors,props}=this.cast;this.group=group;this.actors=actors;this.props=props;
    world.group.add(group);this.closed=false;
    this.reflector=new THREE.PointLight(0x7398d8,0,9,2);this.group.add(this.reflector);
    this.local=new THREE.Vector3();this.point=new THREE.Vector3();this.heading=new THREE.Vector3();this.grip=new THREE.Vector3();this.seatTarget=new THREE.Vector3();this.sole=new THREE.Vector3();
    this.curb=new GetawayCurb(world);
    this.recordedBank=recordedBank;this.bankLoading=false;
    this.ready=this.cast.ready.then(()=>{
      if(!this.closed && this.curb.group.visible)for(const actor of this.actors)if(actor)this.curb.include(actor.root);
    });
    if(!recordedBank)this.loadBank();
  }
  loadBank(){
    this.recordedBank=false;
    if(this.rehearsed)this.stow(false);
    if(this.bankLoading || this.bank)return;
    this.bankLoading=true;
    this.cast.interior.then(bank=>{if(!this.closed)this.bank=bank;this.bankLoading=false;});
  }

  prepareVehicle(spec,color,detailed=true){
    if(spec.kind==="bike")this.ready.then(()=>{
      if(!this.closed)for(const actor of this.actors)if(actor)prepareRoadHelmet(actor);
    });
    this.sound=new Audio(spec.kind==="bike"?saddleSound:doorSound);
    this.sound.preload="auto";this.sound.volume=.79;
    const model=detailed && filmFleet(spec.asset);
    if(!model)return;
    this.waitingVehicle=true;
    model.load(true).then(()=>{
      if(this.closed)return;
      this.hero=createVehicle(spec,color,false,true);
      this.hero.visible=false;this.group.parent.add(this.hero);
    }).catch(()=>{}).finally(()=>{this.waitingVehicle=false;});
  }
  prepareDoors(car){
    if(this.preparedCar===car)return;
    this.preparedDoors?.dispose();this.preparedCar=car;
    this.preparedDoors=car.userData.spec.kind==="bike"?null:rigBoardingDoors(car);
  }
  preparePicture(game){
    if(this.waitingVehicle || !this.recordedBank || !this.curb.readyShaders)return;
    if(!this.rehearsed){
      this.stage(game,0,false,true);this.rehearsed=true;
    }
    game.getaway.frameDeparture(game);
    this.curb.preparePicture(game,this);
  }
  stage(game,time,leaving,rehearsal=false){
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
      this.prepareDoors(car);this.doors=this.preparedDoors;this.preparedDoors=null;this.preparedCar=null;
      if(bike){
        this.pillion=car.userData.pillion || seatBikePassenger(car,{id:"sable",name:"Courier",color:"#495555"});
        this.motorcycle=car.userData.rider?motorcyclePerformance(car):null;
        this.rider=car.userData.rider?.lod;
      }
      if(!leaving)this.curb.show(car,this);
    }
    this.group.visible=true;car.updateWorldMatrix(true,false);
    this.reflector.visible=!leaving;
    if(leaving){
      this.dismount(game,time);
      for(const actor of this.actors)this.shoes.sync(actor,game.audio.enabled && !game.paused,.16);
      return;
    }
    const t=clamp(time,0,departureSeconds(game));
    const wind=game.reducedMotion?0:1-smooth(t,.37,1.32);
    this.props.flutter(t+10.5,wind,.91*wind);
    const lightTurn=game.reducedMotion?.32:.5-.5*Math.cos(t*4.5);
    this.reflector.color.setRGB(.16+.65*lightTurn,.21+.13*(1-lightTurn),.83-.59*lightTurn);
    this.reflector.intensity=game.reducedMotion?5:6+3*Math.sin(t*3.7);
    car.localToWorld(this.reflector.position.set(-2.2,1.79,-1.80+1.38*lightTurn));
    const sweep=offset=>smooth(t,.86+offset,1.38+offset)*(1-smooth(t,2.30+offset,2.75+offset));
    this.doors?.open(sweep(.13),sweep(0));
    if(this.rider)this.rider.visible=!this.actors[1] && t>2.12;
    if(this.pillion)this.pillion.visible=!this.actors[0] && t>2.36;
    for(const [i,actor] of this.actors.entries())if(actor)this.arrive(game,t,i,actor);
    const audible=!rehearsal && game.audio.enabled && !game.paused && !document.hidden;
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
    if(this.motorcycle){this.rideAway(game.player,t,i,actor);return;}
    const player=game.player,car=this.rigCar,bike=player.spec.kind==="bike",side=i?-1:1,offset=.13*i;
    const width=this.doors?.halfWidth??.46,z=this.doors?.doorZ??-.12;
    const seat=this.doors?.seatY??.72;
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
    const ground=actor.root.position.set(this.local.x,heightBesideVehicle(player,this.local)+.002,this.local.z);
    const lower=bike?.18:clamp(.95-seat,.38,.67);
    ground.y-=lower*(bike?board:seatAt("drop",seated))+.045*Math.sin(sill*Math.PI);
    const ahead=car.rotation.y+Math.PI;
    const faceDoor=car.rotation.y-side*Math.PI/2;
    const approach=ahead+side*.25;
    actor.root.rotation.y=turn(turn(approach,faceDoor,smooth(age,.56,1.21)),ahead,smooth(age,1.36,2.42));
    actor.root.visible=bike || board<.94;
    actor.pose(age+i*.37,metres+i*.72+.38,pace,{hurry:1,gradeX:(player.roadSlopeX||0)*(1-board),gradeZ:(player.roadSlopeZ||0)*(1-board),crouch:bike?board*.73+.29*Math.sin(sill*Math.PI):board*.37,
      climb:bike?.81*Math.sin(board*Math.PI):0,look:side*.22*(1-board)});
    if(this.doors){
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

  rideAway(player,t,i,actor){
    const rear=i===0,car=this.rigCar,end=rear?1.25:.94,distance=rear?2.55:2.83;
    const q=clamp(t/end,0,1),remain=(1-q)**1.5;
    this.motorcycle.stand(rear,-1,this.local);
    const face=car.rotation.y+Math.PI;
    if(t<end){
      parkRoadHelmet(actor,car,rear);
      this.point.set(-remain*(rear?.54:.26),0,remain*distance).applyQuaternion(car.quaternion);
      actor.root.position.copy(this.local).add(this.point);
      actor.root.position.y=heightBesideVehicle(player,actor.root.position)+.003;
      actor.root.rotation.set(0,face-.36*(1-remain),0);
      actor.root.visible=true;
      actor.pose(t+i*.28,distance*(1-remain),1.5*distance/end*Math.sqrt(1-q),{hurry:1,gradeX:player.roadSlopeX,gradeZ:player.roadSlopeZ});
    }else this.motorcycle.perform(actor,rear,smooth(t,rear?1.87:.94,rear?4.33:2.74),t);
    if(rear)this.bikeBag(actor,t,smooth(t,2.60,4.30));
  }

  bikeBag(actor,t,packed){
    const {bag}=this.props;
    actor.balanceLoad(1-packed);
    this.grip.set(-.27,.86,.11+.06*Math.sin(8*t));actor.root.localToWorld(this.grip);
    this.motorcycle.bagHandle(this.point);
    this.grip.lerp(this.point,packed);actor.reachFor("R",this.grip);actor.grasp("R",1);
    actor.bones.Bip01RFinger21.getWorldPosition(bag.position);
    bag.position.y-=.245;bag.visible=true;bag.rotation.set(.04*Math.sin(8*t)*(1-packed),actor.root.rotation.y,0);
  }

  carryBag(car,actor,t,metres,pace,fore,width,seat,bike){
    const {bag}=this.props,load=smooth(t,1.02,1.97);
    actor.balanceLoad(1-load);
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
    const breeze=game.reducedMotion?0:smooth(t,.74,1.85);
    this.props.flutter(time,breeze*.73,breeze);
    const open=smooth(t,0,.60)*(1-smooth(t,1.55,2.31));this.doors?.open(open,open);
    if(this.pillion)this.pillion.visible=!this.actors[0] && t<.49;
    if(this.rider)this.rider.visible=!this.actors[1] && t<.30;
    this.props.bag.visible=false;
    for(const [i,actor] of this.actors.entries()){
      if(!actor)continue;
      if(this.motorcycle){
        const rear=i===0,end=rear?1.36:2.15,progress=1-smooth(t,rear?.02:.78,end);
        this.motorcycle.stand(rear,-1,this.point);
        this.heading.subVectors(game.getaway.pad.position,this.point);this.heading.y=0;this.heading.normalize();
        const facing=car.rotation.y+Math.PI-.36,exit=Math.atan2(this.heading.x,this.heading.z);
        const angle=Math.atan2(Math.sin(exit-facing),Math.cos(exit-facing));
        // As the far boot reaches the road, unwind toward the pickup on the
        // supporting leg. The first running step follows the hips.
        const pivot=clamp(angle,-.86,.86);
        if(t<=end)this.motorcycle.perform(actor,rear,progress,t,-1,pivot);
        else{
          const age=t-end,remaining=Math.abs(angle-pivot),duration=Math.max(.24,remaining*1.5/4.5);
          const stride=Math.max(0,age-.32*duration*smooth(remaining,.9,2.05)),distance=stride*stride*1.5;
          actor.root.position.copy(this.point).addScaledVector(this.heading,distance);
          actor.root.position.y=heightBesideVehicle(player,actor.root.position)+.003;
          actor.root.rotation.set(0,turn(facing+pivot,exit,smooth(age,0,duration)),0);
          actor.pose(t+i,distance,stride*3,{hurry:1,gradeX:player.roadSlopeX,gradeZ:player.roadSlopeZ});
        }
        if(rear)this.bikeBag(actor,t,progress);
        continue;
      }
      const s=i?-1:1,offset=i*.15,board=1-smooth(t,.22+offset,1.52+offset);
      const start=1.40+offset,q=clamp((t-start)/(2.9-start),0,1),walk=q*q*(3-2*q),distance=2.15+i*.38;
      this.local.set(s*lerp(w+.49,bike?0:w*.32,board),0,z+(bike && !i?.46:0));car.localToWorld(this.local);
      this.heading.copy(game.getaway.pad.position).sub(this.local);this.heading.y=0;this.heading.normalize();
      this.point.copy(this.local).addScaledVector(this.heading,walk*distance);
      actor.root.visible=board<.94;
      actor.root.position.set(this.point.x,heightBesideVehicle(player,this.point)+.018-board*(bike?.19:.66),this.point.z);
      actor.root.rotation.y=turn(car.rotation.y+s*Math.PI/2,Math.atan2(this.heading.x,this.heading.z),smooth(t,1.27+offset,1.91+offset));
      actor.pose(t+i,walk*distance+i*.27,distance*6*q*(1-q)/(2.9-start),{hurry:1,gradeX:(player.roadSlopeX||0)*(1-board),gradeZ:(player.roadSlopeZ||0)*(1-board),climb:(bike?.91:.36)*Math.sin(board*Math.PI),crouch:board,reach:open*(1-board)*.62});
      if(!i && board<.76){
        actor.balanceLoad(walk);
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
    if(paused){this.sound?.pause();this.shoes.pause();}else this.soundBlocked=false;
  }
  stow(riding=true){
    this.bank?.release();this.shoes.pause();this.rehearsed=false;
    if(!this.active)return;
    this.sound?.pause();this.active=false;this.group.visible=false;this.curb.hide();this.doors?.dispose();this.doors=null;
    for(const actor of this.actors)if(actor?.roadHelmet?.parent===this.rigCar){
      actor.root.add(actor.roadHelmet);actor.roadHelmet.visible=false;
    }
    if(this.rider)this.rider.visible=riding;
    if(this.pillion)this.pillion.visible=riding;
    this.motorcycle=null;
    if(this.rigCar===this.hero){this.hero.visible=false;this.sourceCar.visible=true;}
    this.rigCar=null;this.sourceCar=null;this.rider=null;this.pillion=null;
  }
  dispose(){
    this.closed=true;this.stow();
    this.sound?.pause();
    if(this.hero){this.hero.removeFromParent();disposeVehicle(this.hero);}
    this.preparedDoors?.dispose();this.curb.dispose();this.cast.dispose();
  }
}
