import * as THREE from "three";

// Draw the complete cast with their base-colour textures while the GPU links
// the lit variants. The actors, camera and input stay live during compilation.
export function filmLighting(renderer,scene,camera,lens){
  const changes=[],flat=new Map();
  let started=false,finished=false,closed=false,pending=[];
  const uploads=new Set();
  function preview(m){
    if(!m.isMeshStandardMaterial && !m.isMeshPhongMaterial && !m.isMeshLambertMaterial)return m;
    if(!flat.has(m)){
      const copy=new THREE.MeshBasicMaterial({map:m.map,color:m.color,side:m.side,opacity:m.opacity,transparent:m.transparent,
        alphaTest:m.alphaTest,vertexColors:m.vertexColors,depthWrite:m.depthWrite,toneMapped:m.toneMapped});
      if(!m.map && m.emissive)copy.color.add(m.emissive);
      flat.set(m,copy);
    }
    return flat.get(m);
  }
  scene.traverse(o=>{
    if(!o.isMesh)return;
    for(const m of [o.material].flat())for(const key of ["map","normalMap","metalnessMap","roughnessMap","emissiveMap","alphaMap"]){
      const t=m[key];if(t?.image && !t.isRenderTargetTexture)uploads.add(t);
    }
    const original=o.material,simple=Array.isArray(original)?original.map(preview):preview(original);
    if(original!==simple)changes.push([o,original,simple]);
  });
  function apply(simple){
    for(const [o,m,p] of changes){if(o.material===(simple?m:p))o.material=simple?p:m;}
  }
  function start(){
    if(closed||started)return;started=true;
    apply(false);
    const materials=lens?lens.compile(scene,camera):renderer.compile(scene,camera);
    const programs=new Set();
    for(const m of materials){const entries=renderer.properties.get(m);for(const p of entries.programs?.values()??[])programs.add(p);}
    pending=[...programs];
    apply(true);
  }
  function upgrade(){
    if(!started||finished||closed)return;
    // Initialize linked bindings and upload the next texture between shots so a
    // first close-up or the approaching patrol doesn't pay for all of them.
    for(let i=0;i<2 && pending.length;i++){
      const index=pending.findIndex(p=>!p.program || p.isReady());if(index<0)break;
      const program=pending.splice(index,1)[0];if(program.program){program.getUniforms();program.getAttributes();}
    }
    if(uploads.size){
      const t=uploads.values().next().value;uploads.delete(t);renderer.initTexture(t);
    }
    if(pending.length || uploads.size)return;
    apply(false);finished=true;pending=[];for(const m of flat.values())m.dispose();flat.clear();
  }
  return {begin(){apply(true);},start,upgrade,get ready(){return finished;},
    dispose(){closed=true;if(!finished)apply(false);for(const m of flat.values())m.dispose();flat.clear();pending=[];}};
}
