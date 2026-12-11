import {BoxGeometry,CylinderGeometry,Group,MathUtils,TorusGeometry,Vector3} from "three";
import {holdDrink} from "./drink-performance.js";

const smooth=MathUtils.smoothstep;
const beat=(time,start,peak,hold,end)=>smooth(time,start,peak)*(1-smooth(time,hold,end));
const companions={mira:"hana",hana:"mira",sable:"hana",vega:"jules",jules:"noor",noor:"jules"};
const offsets={mira:2.3,hana:5.7,sable:7.4,vega:1.6,jules:.2,noor:4.1};

export function fitWatch(actor,{mesh,std}){
  const watch=new Group();actor.root.add(watch);
  const steel=std(0xa6a39d,{metalness:.75,roughness:.29}),face=std(0x182d34,{roughness:.25});
  const strap=std(0x4b3331,{roughness:.61});
  const ring=mesh(watch,new TorusGeometry(.028,.007,6,18),strap);ring.rotation.x=Math.PI/2;
  const casework=mesh(watch,new CylinderGeometry(.022,.021,.009,16),steel,-.028,0,0);casework.rotation.z=Math.PI/2;
  const dial=mesh(watch,new CylinderGeometry(.018,.018,.002,16),face,-.034,0,0);dial.rotation.z=Math.PI/2;
  mesh(watch,new BoxGeometry(.002,.014,.002),steel,-.036,.005,0);
  const wrist=actor.bones.Bip01LHand.getWorldPosition(new Vector3()),forearm=actor.bones.Bip01LForearm;
  const axis=wrist.clone().sub(forearm.getWorldPosition(new Vector3())).normalize();
  watch.position.copy(actor.root.worldToLocal(wrist.addScaledVector(axis,-.052)));
  watch.quaternion.setFromUnitVectors(new Vector3(0,1,0),axis);
  forearm.attach(watch);
}

export function pubDance(duet,guests){
  const frames={hana:new Float32Array(37),sable:new Float32Array(37)};
  let age=null,clock=1.35,weight=1;
  function update(w,requested,reduced){
    const dt=MathUtils.clamp(w.age-(age??w.age),0,.12);age=w.age;
    let nearest=Infinity;
    for(const id of ["hana","sable"]){
      const {place}=guests.get(id).state;
      nearest=Math.min(nearest,Math.hypot(place.x-w.x,place.z-w.z));
    }
    const selected=id=>id==="hana" || id==="sable";
    const active=reduced || selected(requested) || selected(w.partner)?0:smooth(nearest,1.82,3.05);
    if(reduced)weight=0;else weight=MathUtils.damp(weight,active,active<weight?5.6:3.2,dt);
    clock+=dt*(weight<.015?0:weight);
    if(!duet)return;
    for(const [i,id] of ["hana","sable"].entries()){
      const f=frames[id],pose=guests.get(id).state;
      duet(i,clock,f);
      pose.place.set(-3.16+f[0],0,-2.28+f[1]);
    }
  }
  function perform(actor,posture){
    const f=frames[actor.role];
    if(!duet || !f || weight<.012)return 0;
    const target=f[2],turn=Math.atan2(Math.sin(target-posture.yaw),Math.cos(target-posture.yaw));
    actor.root.rotation.y=posture.yaw+turn*weight;
    actor.bodyTake(f,weight);
    return weight;
  }
  return {update,perform};
}

export function pubPerformance(driver,guests,cup){
  const mark=new Vector3(),palm=new Vector3(),pole=new Vector3(),attention=new Vector3();
  const coaster=new Vector3(4.14,1.101,-5.48);
  let glassHeight=0,grip=0,previous;
  function hand(actor,side,x,y,z,amount,curl){
    if(amount<.008)return;
    actor.root.localToWorld(mark.set(x,y,z));
    actor.bones["Bip01"+side+"Hand"].getWorldPosition(palm).lerp(mark,amount);
    actor.root.localToWorld(pole.set(side==="L"?.41:-.41,1.06,.045));
    actor.reachFor(side,palm,pole,.22);actor.grasp(side,amount*curl);
  }
  function glass(actor,w,near,reduced){
    const t=w.age,dt=MathUtils.clamp(t-(previous??t),0,.12);previous=t;
    const cycle=(t+3.8)%14.4,available=(1-near)*(w.partner==="jules"?0:1);
    const pickup=reduced?0:beat(cycle,.25,1.05,5.05,5.92)*available;
    const lift=reduced?0:beat(cycle,1.06,2.24,3.68,5.02)*available;
    grip=MathUtils.damp(grip,pickup,6,dt);glassHeight=MathUtils.damp(glassHeight,lift,4.8,dt);
    // The glass stays on its coaster while the empty fingers reach for it
    // and after they open. Only a closed hand can take it off the table.
    cup.visible=true;cup.position.copy(coaster);cup.rotation.set(0,actor.root.rotation.y,0);
    if(glassHeight>.007){
      holdDrink(actor,cup,coaster,glassHeight,.04,.066,0);
    }else if(grip>.008){
      actor.root.localToWorld(pole.set(-.43,1.09,.16));
      mark.copy(coaster);mark.x+=.076;mark.y+=.007;mark.z+=.022;
      actor.bones.Bip01RHand.getWorldPosition(palm).lerp(mark,grip);
      actor.reachFor("R",palm,pole,.30);actor.grasp("R",grip*.73);
    }
  }
  function social(actor,posture,w,reduced,dancing){
    const role=actor.role,idle=(1-dancing)*(1-smooth(posture.pace,.09,.70))*(1-posture.near*.84);
    const {place}=guests.get(companions[role]).state;
    const time=w.age+offsets[role],cycle=time%9.3;
    const signal=reduced?0:beat(cycle,1.0,1.88,2.42,3.25)*idle;
    if(role==="jules")glass(actor,w,posture.near,reduced);
    if(w.partner===role)return;
    const distance=posture.place.distanceTo(place);
    const responding=(1-smooth(distance,2.2,4.8))*idle;
    if(role==="sable"){
      // She checks her own wrist, then looks up at the person beside her.
      const check=reduced?0:beat(time%12.7,3.6,4.45,5.44,6.26)*idle;
      hand(actor,"L",.084,1.23,.29,check,.33);
      if(check>.01){
        actor.bones.Bip01LHand.getWorldPosition(mark);
        mark.y+=.033;mark.x-=.026;
        actor.bones.Bip01RHand.getWorldPosition(palm).lerp(mark,.85*check);
        actor.reachFor("R",palm);actor.grasp("R",.58*check,true);
        actor.attend(mark,.88*check,.75*check);
      }
    }else if(role==="hana"){
      hand(actor,"L",.27,1.38,.18,signal,.63);
    }else if(role==="mira"){
      hand(actor,"R",-.31,1.53,.24,signal*responding,.16);
    }else if(role==="noor"){
      hand(actor,"L",.26,1.12,.31,signal,.23);
    }
    if(responding>.03){
      attention.set(place.x,1.57,place.z);
      actor.attend(attention,responding*(.43+.19*signal),responding*.72);
      actor.speak(null,0,signal*(role==="mira"?.75:.43));
    }
    if(posture.near>.025){
      driver.bones.Bip01LEye.getWorldPosition(attention);
      actor.attend(attention,.63*posture.near,.89*Math.sqrt(posture.near));
    }
  }
  function brushHair(a,side,amount){
    if(amount<.01)return;
    const sign=side==="L"?1:-1;
    a.bones["Bip01"+side+"Eye"].getWorldPosition(mark);
    mark.add(attention.set(sign*.050,.025,-.059).applyQuaternion(a.root.quaternion));
    a.bones["Bip01"+side+"Finger11"].getWorldPosition(palm);
    a.bones["Bip01"+side+"Hand"].getWorldPosition(pole);
    mark.sub(palm).multiplyScalar(amount).add(pole);
    a.root.localToWorld(pole.set(sign*.40,1.31,.06));
    a.reachFor(side,mark,pole,.23);a.grasp(side,.17*amount);
  }
  function watchesTime(actor,amount){
    hand(actor,"L",.10,1.28,.29,amount,.34);
    if(amount<.02)return;
    actor.bones.Bip01LHand.getWorldPosition(mark);actor.attend(mark,.57*amount,.91*amount);
  }
  function dialogue(actor,w,cue,reduced){
    const age=cue?w.age-cue.start:0,id=cue?.id||"",speaking=!!cue && !cue.driver;
    const length=cue?cue.end-cue.start:1;
    const question=id==="driver-invite" || id==="driver-stakes" || id==="driver-question" || id==="driver-night";
    const personal=/-(hello|invite|stakes|deal|pub)$/.test(id);
    const reply=beat(age,.11,.42,Math.max(.55,length-.44),length+.12);
    for(const [person,other,isTalking] of [[actor,driver,speaking],[driver,actor,!!cue?.driver]]){
      const isGuest=person===actor;
      const thought=beat(age,.21,.46,.59,.91)*(personal?.92:.48);
      const answer=beat(age,length*.53,length*.70,length*.81,length+.08);
      other.bones[isGuest?"Bip01LEye":"Bip01REye"].getWorldPosition(attention);
      // A speaker finds a word, looks back to finish it, then lets the
      // listener take the next beat. The listening shrug is deliberately late.
      const glance=thought*(isTalking?1:.28);
      person.root.localToWorld(mark.set(isGuest?.32:-.28,1.40,.51));
      attention.lerp(mark,glance*.63);
      person.attend(attention,isTalking?.62:.79,.94);
      const smile=.12+(personal?.48:.23)*(isTalking?reply:answer);
      person.speak(isTalking?id:null,age,smile);
      person.expression({brow:(question && !isGuest?.80:.28)*reply+answer*(isTalking?-.18:.30),
        asymmetry:(isGuest?1:-1)*.30*thought,squint:smile*.63,inhaling:.30*Math.sin(w.age*2.13+offsets[actor.role])});
      if(!isGuest || !isTalking || reduced)continue;
      const pickup=beat(age,.12,.56,.82,1.29);
      if(id.endsWith("-hello")){
        if(actor.role==="hana" || actor.role==="noor")brushHair(actor,actor.role==="hana"?"L":"R",pickup);
        if(actor.role==="mira")hand(actor,"L",.10,1.27,.21,pickup*.70,.27);
      }else if(id.endsWith("-pub")){
        if(actor.role==="sable")watchesTime(actor,beat(age,.34,.88,1.22,1.76));
        else if(actor.role==="vega" || actor.role==="jules"){
          const side=actor.role==="vega"?"L":"R",sign=side==="L"?1:-1;
          hand(actor,side,sign*.39,1.15,.29,reply*.84,.33);
          actor.root.localToWorld(mark.set(sign*1.8,1.37,1.4));actor.attend(mark,pickup*.48,pickup*.78);
        }else hand(actor,"L",.26,1.15,.33,reply*.72,.21);
      }
    }
  }
  return {social,dialogue,parkGlass(){cup.visible=true;cup.position.copy(coaster);cup.rotation.set(0,0,0);}};
}
