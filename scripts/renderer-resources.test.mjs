import test from "node:test";
import assert from "node:assert/strict";
import {BoxGeometry,Group,Mesh,MeshStandardMaterial,Scene,Texture,ShaderMaterial} from "three";
import {RendererResources} from "../src/renderer-resources.js";

test("retiring a renderer releases surviving GPU resources once and keeps their source data reusable",()=>{
  const gpu=new RendererResources(),scene=new Scene(),geometry=new BoxGeometry(),map=new Texture();
  const material=new MeshStandardMaterial({map}),car=new Mesh(geometry,material);
  scene.environment=map;scene.add(car);const vertices=geometry.attributes.position;
  const counts=new Map([geometry,material,map].map(target=>[target,0]));
  for(const resource of counts.keys())resource.addEventListener("dispose",()=>counts.set(resource,counts.get(resource)+1));
  gpu.remember(scene);gpu.remember(car);assert.equal(gpu.refs.size,3);
  material.dispose();assert.equal(gpu.refs.size,2);
  gpu.retire();assert.deepEqual([...counts.values()],[1,1,1]);assert.equal(gpu.refs.size,0);
  assert.equal(geometry.attributes.position,vertices);assert.equal(material.map,map);
  const next=new Group();next.add(car);gpu.remember(next);gpu.retire();
  assert.deepEqual([...counts.values()],[2,2,2]);
});

test("uniform samplers release the retired context after late binding a shared shadow atlas",()=>{
  const gpu=new RendererResources(),atlas=new Texture(),mark=new Texture(),scene=new Scene();
  const shader=new ShaderMaterial({uniforms:{cast:{value:null},marks:{value:[mark]}}});
  scene.add(new Mesh(new BoxGeometry(),shader));gpu.remember(scene);
  shader.uniforms.cast.value=atlas;gpu.remember(scene);
  let releases=0;for(const map of [atlas,mark])map.addEventListener("dispose",()=>releases++);
  gpu.retire();assert.equal(releases,2);
});
