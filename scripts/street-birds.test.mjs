import assert from "node:assert/strict";
import test from "node:test";
import {Group,Matrix4,MeshStandardMaterial,Vector3} from "three";
import {districtBirds} from "../src/street-birds.js";

test("perched birds react to an approaching vehicle and the flock clears a crossing deck",()=>{
  const samples=[new Vector3(),new Vector3(0,0,-100),new Vector3(100,0,-100),new Vector3(100,0,0)];
  const site={x:0,z:0,y:.1,city:true,c:1,s:0,yaw:0,index:0,arc:25,focus:new Vector3(-2.75,.1,0)};
  const world={map:{id:"neon"},lowPower:true,samples,sampleDistances:[0,100,200,300,400],courseLength:400,
    trackGeometry:g=>g,material:p=>new MeshStandardMaterial(p),tunnelSpans:[],flyovers:[{stationIndex:0}],
    shortcutRoads:[{elevated:true,points:samples,heightProfile:[8,16,8,8]}]};
  const root=new Group(),birds=districtBirds(world,root,[site]),matrix=new Matrix4();
  const height=i=>{birds.mesh.getMatrixAt(i,matrix);return matrix.elements[13];};
  const place=z=>new Vector3(0,0,z);
  birds.update(.3,1,place(4),true,0);
  assert(birds.mesh.count>=5);assert(height(0)<.35 && height(1)<.35);
  assert(height(2)>19,"Airborne flock flies above the shortcut");
  birds.update(.3,1.5,place(8),true,16);
  assert.equal(birds.areas[0].launched,-Infinity,"A passing vehicle travelling away leaves the birds alone");
  birds.update(.3,2,place(5),true,16);birds.update(1,3,place(2),true,16);
  assert(height(0)>2.5 && height(1)>2.5);
  birds.update(12,16,place(150),true,12);
  assert.equal(birds.areas[0].launched,-Infinity);
  birds.update(.5,17,place(4),false,0);
  assert(height(0)<.35 && height(1)<.35);
  birds.mesh.dispose();birds.mesh.geometry.dispose();birds.mesh.material.dispose();
});