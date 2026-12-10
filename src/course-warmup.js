import * as THREE from "three";

// During the bank sequence, link the district's visible material variants a few
// at a time. References in the compile batch keep their original world parent.
export function warmDraws(renderer,scene,camera,roots){
  const batch=new THREE.Group(),seen=new Set(),draws=[],programs=new Set();
  function collect(o){
    if(!o.isMesh && !o.isPoints && !o.isLine && !o.isSprite)return;
    const materials=Array.isArray(o.material)?o.material:[o.material];
    const key=[materials.map(m=>m.uuid).join(","),o.type,!!o.isInstancedMesh,!!o.instanceColor,!!o.geometry.attributes.tangent,!!o.geometry.attributes.color].join("/");
    if(!seen.has(key)){seen.add(key);draws.push(o);}
  }
  for(const root of roots)root.traverse(collect);
  return ()=>{
    if(!draws.length && !programs.size)return true;
    if(draws.length){
      batch.children=draws.splice(0,10);
      for(const m of renderer.compile(batch,camera,scene)){
        for(const p of renderer.properties.get(m).programs?.values()??[])programs.add(p);
      }
      batch.children=[];
    }
    for(const p of programs){
      if(!p.program){programs.delete(p);continue;}
      if(p.isReady()){p.getUniforms();p.getAttributes();programs.delete(p);break;}
    }
    return false;
  };
}

export function courseWarmup(game){
  return warmDraws(game.renderer,game.scene,game.camera,[game.player.mesh,...game.actors.map(a=>a.mesh),game.scene]);
}
