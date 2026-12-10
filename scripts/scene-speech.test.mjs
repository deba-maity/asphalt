import assert from "node:assert/strict";
import test from "node:test";
import tracks from "../src/cinematic/scene-visemes.json" with {type:"json"};
import {sampleSpeech} from "../src/scene-speech.js";

test("each voiced performance settles back to a resting face when replayed or skipped",()=>{
  const pose=new Float32Array(5);
  for(const [line,cues] of Object.entries(tracks)){
    const end=cues.at(-1)[0]/100;
    assert.equal(sampleSpeech(line,-.1,pose),false);
    for(let i=0;i<=Math.ceil(end*24);i++){
      assert.equal(sampleSpeech(line,i/24,pose),true);
      assert.ok(pose.every(Number.isFinite),line);
    }
    sampleSpeech(line,end+.5,pose);
    assert.ok(pose.every(value=>value===0),line);
    const first=cues.find(cue=>cue[1]!=="X");
    assert.ok(first,line);
    sampleSpeech(line,first[0]/100,pose);
    assert.ok(pose.some(value=>value!==0),line);
  }
  assert.equal(sampleSpeech("unrecorded",0,pose),false);
});
