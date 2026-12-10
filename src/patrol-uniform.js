import * as THREE from "three";

// Fit the radio and cap in the performer's neutral pose, then attach them to
// the moving bones. The hand can press the physical mic from any body angle.
export function patrolUniform(actor){
  const {root,bones}=actor,mats=[],geos=[];
  const cloth=material(0x243347,.92),rubber=material(0x23262a,.74),metal=material(0x939da3,.41);
  function material(color,roughness){
    const mat=new THREE.MeshStandardMaterial({color,roughness});mats.push(mat);return mat;
  }
  function part(group,geo,mat,x,y,z){
    geos.push(geo);const obj=new THREE.Mesh(geo,mat);obj.position.set(x,y,z);group.add(obj);return obj;
  }
  const eye=new THREE.Vector3(),side=new THREE.Vector3(),point=new THREE.Vector3();
  const cap=new THREE.Group();cap.name="Patrol cap";root.add(cap);
  bones.Bip01LEye.getWorldPosition(eye);eye.lerp(bones.Bip01REye.getWorldPosition(side),.5);
  cap.position.copy(root.worldToLocal(eye));cap.position.y+=.044;cap.position.z-=.054;
  const crown=part(cap,new THREE.SphereGeometry(1,26,14,0,Math.PI*2,0,Math.PI*.54),cloth,0,.002,0);
  crown.scale.set(.108,.096,.126);
  const visor=part(cap,new THREE.SphereGeometry(1,22,8),cloth,0,-.004,.101);
  visor.scale.set(.104,.010,.098);visor.rotation.x=.10;
  const badge=part(cap,new THREE.SphereGeometry(1,9,7),metal,0,.039,.114);badge.scale.set(.015,.019,.003);
  bones.Bip01Head.attach(cap);

  const mic=new THREE.Group();mic.name="Shoulder radio microphone";root.add(mic);
  bones.Bip01LClavicle.getWorldPosition(point);point.lerp(bones.Bip01LUpperArm.getWorldPosition(side),.60);
  mic.position.copy(root.worldToLocal(point));mic.position.y-=.058;mic.position.z+=.090;mic.rotation.z=-.16;
  part(mic,new THREE.BoxGeometry(.050,.071,.022),rubber,0,0,0);
  for(let n=0;n<4;n++)part(mic,new THREE.BoxGeometry(.033,.0025,.003),metal,0,.019-.006*n,.012);
  part(mic,new THREE.BoxGeometry(.008,.024,.012),metal,.027,-.004,0);
  const lead=new THREE.CatmullRomCurve3([new THREE.Vector3(0,-.03,0),new THREE.Vector3(.013,-.083,-.002),new THREE.Vector3(.014,-.121,-.03)]);
  part(mic,new THREE.TubeGeometry(lead,11,.0042,6,false),rubber,0,0,0);
  bones.Bip01Spine2.attach(mic);
  return {button(target){return mic.localToWorld(target.set(.024,-.006,.022));},
    dispose(){cap.removeFromParent();mic.removeFromParent();for(const g of geos)g.dispose();for(const m of mats)m.dispose();}};
}
