import * as THREE from "three";

const smooth=THREE.MathUtils.smoothstep;

// The beam originates at the lens. The housing and thumb switch follow the
// officer's left palm when the light sweeps from the asphalt to the side window.
export function patrolTorch(parent){
  const root=new THREE.Group();root.visible=false;parent.add(root);
  const rubber=new THREE.MeshStandardMaterial({color:0x252a2d,roughness:.61});
  const steel=new THREE.MeshStandardMaterial({color:0x596169,roughness:.28,metalness:.79});
  const lens=new THREE.MeshBasicMaterial({color:0xfff0c7});
  function section(r1,r2,length,z,material){
    const mesh=new THREE.Mesh(new THREE.CylinderGeometry(r1,r2,length,18),material);
    mesh.rotation.x=Math.PI/2;mesh.position.z=z;root.add(mesh);return mesh;
  }
  section(.021,.021,.122,0,rubber);
  for(const z of [-.055,-.042,.012,.025])section(.023,.023,.005,z,steel);
  section(.034,.022,.046,.072,rubber);section(.035,.035,.009,.096,steel);
  section(.031,.031,.003,.101,lens);
  const spot=new THREE.SpotLight(0xffebcd,0,9,.22,.72,2);
  root.add(spot,spot.target);spot.position.z=.103;spot.target.position.z=4;
  const haze=new THREE.ShaderMaterial({
    transparent:true,depthWrite:false,side:THREE.DoubleSide,blending:THREE.AdditiveBlending,
    uniforms:{level:{value:0}},
    vertexShader:"varying float along;void main(){along=uv.y;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}",
    fragmentShader:"varying float along;uniform float level;void main(){gl_FragColor=vec4(.78,.77,.62,.028*level*along*along);}",
  });
  const cone=new THREE.Mesh(new THREE.ConeGeometry(.23,1.30,24,1,true),haze);
  cone.rotation.x=-Math.PI/2;cone.position.z=.76;root.add(cone);
  const aim=new THREE.Vector3(),wrist=new THREE.Vector3(),knuckle=new THREE.Vector3();
  return {
    draw(t,actor,vehicle,bike){
      root.visible=t>1.42 && actor.root.visible;
      if(!root.visible)return;
      const up=smooth(t,1.47,3.05),dip=smooth(t,3.30,4.14),lower=smooth(t,4.61,5.53);
      const sway=.035*Math.sin(t*7)*up*(1-dip);
      actor.root.localToWorld(aim.set(.25,.90+.36*up-.15*dip-.16*lower,.16+.15*up+sway));
      actor.bones.Bip01LHand.getWorldPosition(wrist);wrist.lerp(aim,smooth(t,1.42,1.96));
      actor.reachFor("L",wrist);actor.grasp("L",.76*up);
      actor.bones.Bip01LFinger2.getWorldPosition(wrist);
      actor.bones.Bip01LFinger22.getWorldPosition(knuckle);
      root.position.lerpVectors(wrist,knuckle,.62);
      actor.root.localToWorld(aim.set(.43-.10*up,.08,.95+sway));
      vehicle.localToWorld(knuckle.set(-.30,bike?1.13:.99,-.24));
      aim.lerp(knuckle,up*(1-.48*dip-.23*lower));root.lookAt(aim);
      spot.intensity=8.2*up;haze.uniforms.level.value=up;
    },
    dispose(){
      for(const child of root.children)child.geometry?.dispose();
      for(const material of [rubber,steel,lens,haze])material.dispose();
      spot.dispose();root.removeFromParent();
    }
  };
}
