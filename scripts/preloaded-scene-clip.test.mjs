import assert from "node:assert/strict";
import {test} from "node:test";
import {setImmediate as nextTurn} from "node:timers/promises";
import {PreloadedSceneClip} from "../src/preloaded-scene-clip.js";
import {BankFilm} from "../src/bank-film.js";

function media(t,Clip=PreloadedSceneClip){
  const video={hidden:true,readyState:0,src:"",loads:0,pause(){},remove(){},setAttribute(){},
    load(){this.loads++;},hasAttribute(name){return name==="src" && !!this.src;},
    removeAttribute(){this.src="";},canPlayType(){return "probably";}};
  const requests=[],revoked=[];
  t.mock.method(globalThis,"fetch",(source,{signal,cache})=>new Promise(resolve=>requests.push({source,signal,cache,resolve})));
  t.mock.method(URL,"createObjectURL",blob=>"blob:"+blob.name);
  t.mock.method(URL,"revokeObjectURL",url=>revoked.push(url));
  const doc=Object.getOwnPropertyDescriptor(globalThis,"document"),nav=Object.getOwnPropertyDescriptor(globalThis,"navigator");
  const connection={saveData:false,effectiveType:"4g"};
  Object.defineProperty(globalThis,"document",{configurable:true,value:{createElement:()=>video}});
  Object.defineProperty(globalThis,"navigator",{configurable:true,value:{connection}});
  t.after(()=>{
    if(doc)Object.defineProperty(globalThis,"document",doc);else delete globalThis.document;
    if(nav)Object.defineProperty(globalThis,"navigator",nav);else delete globalThis.navigator;
  });
  return {clip:new Clip(),video,requests,revoked,connection};
}

test("switching orientation discards a late fetch and releases the selected video after use",async t=>{
  const {clip,video,requests,revoked}=media(t);
  assert.equal(clip.reserveSource("wide"),true);
  clip.reserveSource("wide");
  assert.equal(requests.length,1);
  assert.equal(requests[0].cache,"force-cache");
  clip.reserveSource("portrait");
  assert.equal(requests[0].signal.aborted,true);
  requests[0].resolve({ok:true,blob:async()=>({name:"wide"})});
  requests[1].resolve({ok:true,blob:async()=>({name:"portrait"})});
  await nextTurn();
  assert.equal(video.src,"blob:portrait");
  assert.equal(clip.ready,false);
  video.readyState=2;
  assert.equal(clip.ready,true);
  video.error={code:3};
  assert.equal(clip.ready,false);
  clip.release();clip.release();
  assert.deepEqual(revoked,["blob:portrait"]);
  assert.equal(video.src,"");
});

test("a failed fetch waits for a new reservation and slow connections keep the interactive fallback",async t=>{
  const {clip,video,requests,connection}=media(t);
  clip.reserveSource("intro");
  requests[0].resolve({ok:false});
  await nextTurn();
  assert.equal(clip.reserveSource("intro"),false);
  assert.equal(requests.length,1);
  clip.release();
  connection.saveData=true;
  assert.equal(clip.reserveSource("intro"),false);
  connection.saveData=false;connection.effectiveType="3g";
  assert.equal(clip.reserveSource("intro"),false);
  connection.effectiveType="4g";video.canPlayType=()=>"";
  assert.equal(clip.reserveSource("intro"),false);
  video.canPlayType=()=>"probably";
  assert.equal(clip.reserveSource("intro"),true);
  assert.equal(requests.length,2);
  clip.release();
});

test("a cancelled bank play cannot mute the next run or clear its pending playback",async t=>{
  const {clip,video}=media(t,BankFilm);
  const starts=[],container={prepend(){video.isConnected=true;}};
  video.play=()=>new Promise((resolve,reject)=>starts.push({resolve,reject}));
  video.paused=true;video.readyState=2;
  clip.objectURL="blob:first";
  assert.ok(clip.show(container,true));
  clip.release();
  clip.objectURL="blob:second";
  assert.ok(clip.show(container,true));
  starts[0].reject(new DOMException("Blocked","NotAllowedError"));
  await nextTurn();
  assert.equal(clip.autoplayMuted,false);
  clip.show(container,true);
  assert.equal(starts.length,2);
  starts[1].resolve();await nextTurn();
  assert.equal(clip.playing,null);
  clip.release();
});

test("the last recorded bank frame covers a late garage and releases on readiness or timeout",t=>{
  const {clip,video}=media(t,BankFilm);
  clip.objectURL="blob:bank";video.readyState=2;video.isConnected=true;
  assert.ok(clip.start());
  video.currentTime=10.5;video.ended=true;
  const held=10.4+clip.advance(10.4,false);
  assert.ok(held<10.5 && held>10.498);
  assert.equal(clip.advance(held,false),0);
  assert.ok(held+clip.advance(held,true)>10.5);
  assert.ok(clip.start());clip.advance(held,false);
  clip.cutWait-=1500;
  assert.ok(held+clip.advance(held,false)>10.5);
  clip.release();
});
