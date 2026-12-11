import test from "node:test";
import assert from "node:assert/strict";
import {automaticProfile,measuredAdapterProfile} from "../src/graphics-profile.js";

test("automatic quality accounts for integrated graphics and software rendering",()=>{
  const host=automaticProfile({cores:12,memory:8,coarse:false,saveData:false});
  const adapter=name=>({getContext:()=>({getExtension:()=>({UNMASKED_RENDERER_WEBGL:1}),getParameter:()=>name})});
  assert.equal(measuredAdapterProfile(adapter("ANGLE (AMD, AMD Radeon(TM) Graphics, D3D11)"),host),"balanced");
  assert.equal(measuredAdapterProfile(adapter("Intel Iris Xe Graphics"),host),"balanced");
  assert.equal(measuredAdapterProfile(adapter("NVIDIA GeForce RTX 3060"),host),"quality");
  assert.equal(measuredAdapterProfile(adapter("SwiftShader"),"balanced"),"battery");
  assert.equal(measuredAdapterProfile(adapter("AMD Radeon(TM) Graphics"),"battery"),"battery");
});
