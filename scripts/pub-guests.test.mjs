import assert from "node:assert/strict";
import test from "node:test";
import {Vector3} from "three";
import {conversationDistance} from "../src/conversation-distance.js";
import {meetFloor} from "../src/meet-path.js";
import {pubGuestMovement} from "../src/pub-guests.js";
import {pubObstacles} from "../src/mercer-pub.js";

const people=["mira","vega","hana","sable","jules","noor"];
const floor=meetFloor(pubObstacles);
test("Pub guests turn to walk, keep the aisles open and stop for the driver",()=>{
  const cast=new Map(people.map(id=>[id,pubGuestMovement(id,floor)]));
  const driver={x:-5.6,z:3.7,age:0,partner:null},before=new Vector3(),walks=[];
  for(const [id,guest] of cast){
    for(let frame=0;frame<1800;frame++){
      driver.age=frame/30;
      const previous=guest.state.yaw;before.copy(guest.state.place);
      const pose=guest.update(driver,false,false),step=pose.place.distanceTo(before);
      assert(floor.open(pose.place.x,pose.place.z));
      assert(Math.abs(pose.yaw-previous)<=2.65/30+.00001);
      if(step>.005){
        const forward=((pose.place.x-before.x)*Math.sin(pose.yaw)+(pose.place.z-before.z)*Math.cos(pose.yaw))/step;
        assert(forward>.38);
      }
      for(const other of cast.values())if(other!==guest)assert(pose.place.distanceTo(other.state.place)>.70);
    }
    if(guest.state.metres>0)walks.push(id);
    if(["mira","noor"].includes(id))assert(guest.state.metres>6);
  }
  assert.deepEqual(walks,["mira","noor"]);
  for(const guest of cast.values()){
    const previous=guest.state.metres;driver.partner="mira";
    for(let i=0;i<120;i++){driver.age+=1/30;guest.update(driver,true,false);}
    assert(guest.state.metres-previous<.12);
  }
});
test("A reduced-motion visit leaves the room's starting positions stable",()=>{
  for(const id of people){
    const guest=pubGuestMovement(id,floor),start=guest.state.place.clone();
    for(let i=0;i<720;i++)guest.update({x:2,z:2,age:i/30,partner:null},false,true);
    assert.equal(start.distanceTo(guest.state.place),0);
  }
});
test("Looking toward a guest selects them and a close tie keeps the current prompt",()=>{
  const nearby=conversationDistance(0,-.65,0,1.6);
  const facing=conversationDistance(.1,1.10,0,1.6);
  assert(facing<nearby);
  assert(conversationDistance(0,-.65,Math.PI,1.6)<conversationDistance(.1,1.10,Math.PI,1.6));
  assert(conversationDistance(0,.98,0,1.6,true)<conversationDistance(0,.92,0,1.6));
  assert.equal(conversationDistance(0,1.62,0,1.6,true),Infinity);
});
