import {test} from "node:test";
import assert from "node:assert/strict";
import {Object3D} from "three";
import {TrafficPasses} from "../src/traffic-passes.js";

function car(x,z,speed) {
  const mesh=new Object3D();mesh.position.set(x,0,z);
  mesh.userData.footprint={points:[{x:-1,z:-2},{x:1,z:-2},{x:1,z:2},{x:-1,z:2}]};
  return {mesh,speed,onRoad:true};
}
function drive(x,{touch=false,height=0,yaw=0,speed=23}={}){
  const passes=new TrafficPasses(),driver=car(0,0,speed),traffic=car(x,-10,10);
  traffic.mesh.position.y=height;traffic.mesh.rotation.y=yaw;
  const awards=[];
  for(let i=0;i<45;i++){
    driver.mesh.position.z=-i*.6;
    const side=passes.update(driver,[traffic],i/30,touch && i===17);
    if(side)awards.push({side,z:driver.mesh.position.z});
  }
  return {count:passes.count,awards};
}
test("a complete clean pass gives one reward on the actual side after the rear bumper clears",()=>{
  for(const sign of [-1,1]){
    const {count,awards}=drive(sign*2.65);
    assert.equal(count,1);assert.equal(awards[0].side,sign);assert.ok(awards[0].z<-14);
  }
});
test("traffic on another deck, a scrape, a wide lane, and oncoming traffic cannot award nitro",()=>{
  for(const args of [[2.6,{height:4}],[1.92],[2.6,{touch:true}],[3.8],[2.6,{yaw:Math.PI}],[2.6,{speed:11}]])
    assert.equal(drive(...args).count,0);
});
