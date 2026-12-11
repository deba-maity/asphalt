import assert from "node:assert/strict";
import test from "node:test";
import {cancelFilmCanvas,filmCanvas,filmRenderer,releaseFilmRenderer} from "../src/film-surface.js";
import {kissFoley} from "../src/scene-foley.js";
import {GetawayStory} from "../src/getaway-story.js";
import {dismountSeconds,rescueFilmSeconds} from "../src/getaway-timeline.js";
import {waitForPicture} from "../src/course-warmup.js";

test("changing cars, skipping before load, and capturing a still have independent WebGL contexts", t=>{
  t.mock.timers.enable({apis:["setTimeout"]});
  globalThis.document={createElement:()=>({})};
  t.after(()=>{delete globalThis.document;});
  function renderer(canvas){
    return {domElement:canvas,lost:false,disposals:0,shadowMap:{enabled:true},renderLists:{dispose(){}},
      getContext(){return {isContextLost:()=>this.lost};},setRenderTarget(){},setScissorTest(){},
      dispose(){this.disposals++;},forceContextLoss(){this.lost=true;}};
  }
  const first=filmCanvas(),opening=filmRenderer(first,()=>renderer(first));
  const second=filmCanvas(),other=filmRenderer(second,()=>renderer(second));
  assert.notEqual(first,second);
  releaseFilmRenderer(opening);
  const pending=filmCanvas();
  assert.equal(pending,first);
  cancelFilmCanvas(pending);
  const finish=filmRenderer(filmCanvas(),()=>assert.fail("The staged context should be reused"));
  assert.equal(finish,opening);
  assert.equal(finish.shadowMap.enabled,false);
  releaseFilmRenderer(other);
  releaseFilmRenderer(finish);
  assert.equal(other.disposals,1);
  const capture=renderer({});
  releaseFilmRenderer(capture);
  assert.equal(capture.disposals,1);
  t.mock.timers.tick(15001);
  assert.equal(opening.disposals,1);
});

test("a prepared picture waits for GPU completion and releases its fence when skipped",async t=>{
  const frames=[];
  globalThis.requestAnimationFrame=callback=>frames.push(callback);
  t.after(()=>{delete globalThis.requestAnimationFrame;});
  for(const skip of [false,true]){
    let queued=true,consumed=false,deleted=false,waits=0;
    const fence={},gl={SYNC_GPU_COMMANDS_COMPLETE:1,TIMEOUT_EXPIRED:2,isContextLost:()=>false,
      fenceSync:()=>fence,flush(){},clientWaitSync(item,flags,timeout){
        assert.equal(item,fence);assert.equal(timeout,0);waits++;return queued?2:0;
      },deleteSync(item){assert.equal(item,fence);deleted=true;}};
    const ready=waitForPicture({getContext:()=>gl},()=>consumed);
    assert.equal(frames.length,1);assert.equal(deleted,false);
    consumed=skip;queued=skip;
    frames.shift()(0);await ready;
    assert.equal(deleted,true);assert.equal(waits,skip?1:2);
  }
});

test("the extraction follows native playback across a slow animation frame and can finish a stalled stream", t=>{
  globalThis.document={hidden:false};t.after(()=>{delete globalThis.document;});
  let now=250;
  t.mock.method(performance,"now",()=>now);
  const story=Object.create(GetawayStory.prototype);
  const game={phase:"extraction",getaway:{pickupTime:dismountSeconds+.7}};
  const video={currentTime:1.65,duration:9,readyState:4,paused:false,ended:false};
  Object.assign(story,{chapter:"pickup",prepared:"pickup",video,mediaStamp:1,mediaProgressAt:0});
  const frame=1/60;
  assert.ok(Math.abs(story.pickupAdvance(game,frame)-.95)<.00001);
  game.getaway.pickupTime=dismountSeconds+video.currentTime;
  assert.equal(story.pickupAdvance(game,frame),0);
  now+=1900;
  assert.equal(story.pickupAdvance(game,frame),frame);
  game.getaway.pickupTime+=.8;
  video.currentTime+=.1;
  assert.equal(story.pickupAdvance(game,frame),0);
  assert.ok(Math.abs(video.currentTime-(game.getaway.pickupTime-dismountSeconds))<.00001);
  story.suspended=true;
  assert.equal(story.pickupAdvance(game,frame),0);
  story.suspended=false;video.ended=true;
  assert.ok(Math.abs(story.pickupAdvance(game,frame)+game.getaway.pickupTime-dismountSeconds-rescueFilmSeconds)<.00001);
});

test("the service and victory sounds follow contact, skip, mute and tab visibility", t=>{
  const clips=[];
  globalThis.document={hidden:false};
  globalThis.Audio=class {
    constructor(url){this.url=url;this.currentTime=0;this.readyState=4;this.duration=4;this.plays=0;this.pauses=0;clips.push(this);}
    play(){this.plays++;return Promise.resolve();}
    pause(){this.pauses++;}
  };
  t.after(()=>{delete globalThis.Audio;delete globalThis.document;});
  for(const [pit,start,duration] of [[false,12.63,3.04],[true,3.48,.53]]){
    const cue=kissFoley(pit),clip=clips.at(-1);
    assert.match(clip.url,pit?/pit-kiss-contact/:/victory-kiss/);
    cue.sync(start-.01,true);cue.sync(start+.11,false);
    assert.equal(clip.plays,0);
    cue.sync(start+.21,true);cue.sync(start+.22,true);
    assert.equal(clip.plays,1);
    assert.ok(Math.abs(clip.currentTime-.21)<.001);
    document.hidden=true;cue.sync(start+.24,true);
    assert.equal(clip.pauses,1);
    document.hidden=false;cue.sync(start+.26,true);
    assert.equal(clip.plays,2);
    cue.sync(start+duration+.01,true);
    assert.equal(clip.pauses,2);
    cue.sync(start+.04,true);cue.pause();cue.pause();
    assert.equal(clip.plays,3);assert.equal(clip.pauses,3);
  }
});
