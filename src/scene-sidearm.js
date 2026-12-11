import * as THREE from "three";

// One unlit silhouette edge and a satin top keep the handheld prop legible in a wide shot.
export function sceneSidearm(parent){
  const group=new THREE.Group();
  group.name="Sidearm";group.visible=false;parent.add(group);
  const metal=new THREE.MeshStandardMaterial({color:0x56616a,metalness:.56,roughness:.45});
  const grip=new THREE.MeshStandardMaterial({color:0x22272c,roughness:.84});
  const box=new THREE.BoxGeometry();
  function part(material,x,y,z,w,h,d,tilt=0){
    const mesh=new THREE.Mesh(box,material);mesh.position.set(x,y,z);
    mesh.scale.set(w,h,d);mesh.rotation.x=tilt;group.add(mesh);
  }
  part(metal,0,.051,.062,.039,.041,.204);
  part(grip,0,-.006,-.009,.039,.10,.050,-.23);
  part(grip,0,.010,.053,.025,.016,.062);
  const palm=new THREE.Vector3(),rest=new THREE.Vector3(),ray=new THREE.Vector3(),shoulder=new THREE.Vector3();
  return {
    draw(actor,target,weight){
      group.visible=!!actor?.root.visible && weight>.015;
      if(!group.visible)return;
      actor.bones.Bip01RUpperArm.getWorldPosition(shoulder);
      ray.subVectors(target,shoulder).normalize();
      rest.copy(shoulder).addScaledVector(ray,.47);
      rest.y-=.065;
      actor.bones.Bip01RHand.getWorldPosition(palm).lerp(rest,weight);
      actor.reachFor("R",palm);actor.grasp("R",.78*weight,true);
      actor.bones.Bip01RFinger2.getWorldPosition(palm);
      group.position.copy(parent.worldToLocal(palm));group.lookAt(target);
    },
    hide(){group.visible=false;},
    dispose(){box.dispose();metal.dispose();grip.dispose();group.removeFromParent();}
  };
}
