import * as THREE from "three";

// Some fleet models bake doors and paint into the same mesh. Isolate the
// original panel in vehicle-local coordinates so its paint, glass and UVs
// travel with the hinge. All material copies belong to this parked car.
export function rigBoardingDoors(car) {
  const body=car.userData.footprint, points=body.points;
  const halfWidth=Math.max(...points.map(p=>Math.abs(p.x)));
  const nose=Math.min(...points.map(p=>p.z)), tail=Math.max(...points.map(p=>p.z));
  const length=tail-nose, height=body.top-body.bottom;
  const truck=["heavy","monster"].includes(car.userData.spec.kind);
  const lower=body.bottom+height*(truck?.28:.17), upper=body.bottom+height*(truck?.84:.94);
  const fourDoor=/hatch|sedan|police|suv/i.test(car.userData.spec.asset||"");
  const fore=nose+length*(truck?.25:.295), aft=nose+length*(truck?.58:fourDoor?.552:.633);
  const dimensions=new THREE.Vector4(lower,upper,fore,aft);
  const hinges=[-1,1].map(side=>{
    const pivot=new THREE.Group();pivot.name=side<0?"Driver door hinge":"Passenger door hinge";
    pivot.position.set(side*halfWidth*.90,lower,fore);return pivot;
  });
  const originals=[], levels=[], copies=new Set(), trimGeometries=[];
  const cabin=new THREE.MeshStandardMaterial({color:0x191b1d,roughness:.91,side:THREE.DoubleSide});
  const trim=new THREE.MeshStandardMaterial({color:0x4a4949,roughness:.57,metalness:.23});
  copies.add(cabin);copies.add(trim);
  car.updateWorldMatrix(true,true);
  const inverse=car.matrixWorld.clone().invert(), box=new THREE.Box3();
  function panelMaterial(material,local,side) {
    const m=material.clone(), previous=material.onBeforeCompile;
    copies.add(m);m.side=THREE.DoubleSide;
    const sourceKey=material.customProgramCacheKey();
    m.customProgramCacheKey=()=>sourceKey+"-boarding-panel-"+side;
    m.onBeforeCompile=(shader,renderer)=>{
      previous.call(m,shader,renderer);
      shader.uniforms.bayLocal={value:local};shader.uniforms.bayDoor={value:dimensions};
      shader.uniforms.bayWidth={value:halfWidth};
      shader.vertexShader=shader.vertexShader.replace("#include <common>",
        "#include <common>\nuniform mat4 bayLocal; varying vec3 bayPoint;")
        .replace("#include <project_vertex>","bayPoint=(bayLocal*vec4(transformed,1.)).xyz;\n#include <project_vertex>");
      const condition=side===0?"if (inPanel) discard;":
        "if (!inPanel || bayPoint.x*"+(side>0?"1.":"-1.")+"<0.) discard;";
      shader.fragmentShader=shader.fragmentShader.replace("#include <common>",
        "#include <common>\nuniform vec4 bayDoor; uniform float bayWidth; varying vec3 bayPoint;")
        .replace("#include <clipping_planes_fragment>",`#include <clipping_planes_fragment>
        float h=(bayPoint.y-bayDoor.x)/(bayDoor.y-bayDoor.x);
        float fore=bayDoor.z+max(h-.52,0.)*(bayDoor.w-bayDoor.z)*.57;
        float aft=bayDoor.w-max(h-.55,0.)*(bayDoor.w-bayDoor.z)*.29;
        bool inPanel=h>0. && h<1. && bayPoint.z>fore && bayPoint.z<aft
          && abs(bayPoint.x)>bayWidth*mix(.78,.66,clamp(h,0.,1.));
        `+condition);
    };
    return m;
  }
  const excluded=new Set(car.userData.wheels.flatMap(w=>[w.pivot,w.spin]));
  const candidates=[];
  function visit(node){
    if(!node.visible || excluded.has(node))return;
    if(node.isLOD && node.levels.length){
      levels.push([node,node.autoUpdate,node.levels.map(l=>l.object.visible)]);
      node.autoUpdate=false;
      node.levels.forEach((l,i)=>{l.object.visible=i===0;});
      visit(node.levels[0].object);return;
    }
    if(node.isMesh && !node.isSkinnedMesh && !node.isInstancedMesh)candidates.push(node);
    for(const child of node.children)visit(child);
  }
  visit(car);
  for(const mesh of candidates){
    const materials=Array.isArray(mesh.material)?mesh.material:[mesh.material];
    if(materials.some(m=>m.isShaderMaterial || m.isSpriteMaterial))continue;
    const local=new THREE.Matrix4().multiplyMatrices(inverse,mesh.matrixWorld);
    if(!mesh.geometry.boundingBox)mesh.geometry.computeBoundingBox();
    box.copy(mesh.geometry.boundingBox).applyMatrix4(local);
    if(box.max.y<lower || box.min.y>upper || box.max.z<fore || box.min.z>aft ||
      (box.min.x>-.49*halfWidth && box.max.x<.49*halfWidth))continue;
    const original=mesh.material;originals.push([mesh,original]);
    const materialFor=side=>{
      const patched=materials.map(m=>panelMaterial(m,local,side));
      return Array.isArray(original)?patched:patched[0];
    };
    mesh.material=materialFor(0);
    for(const [i,side] of [-1,1].entries()){
      if(side>0?box.max.x<.49*halfWidth:box.min.x>-.49*halfWidth)continue;
      const hinge=hinges[i], leaf=new THREE.Mesh(mesh.geometry,materialFor(side));
      leaf.matrix.makeTranslation(-hinge.position.x,-hinge.position.y,-hinge.position.z).multiply(local);
      leaf.matrixAutoUpdate=false;leaf.frustumCulled=false;leaf.renderOrder=mesh.renderOrder;hinge.add(leaf);
    }
  }
  function fitting(parent,mat,x,y,z,w,h,d) {
    const geometry=new THREE.BoxGeometry(w,h,d);trimGeometries.push(geometry);
    const mesh=new THREE.Mesh(geometry,mat);mesh.position.set(x,y,z);parent.add(mesh);
  }
  const fittings=new THREE.Group();car.add(fittings,...hinges);
  const span=aft-fore,doorZ=fore+span*.47,seatZ=doorZ+span*.51;
  const upholstery=new THREE.MeshStandardMaterial({color:0x2d2c2d,roughness:.91});copies.add(upholstery);
  const rimGeometry=new THREE.TorusGeometry(Math.min(.17,halfWidth*.16),.018,8,28);trimGeometries.push(rimGeometry);
  const rim=new THREE.Mesh(rimGeometry,cabin);rim.rotation.x=-.38;
  rim.position.set(-halfWidth*.41,lower+height*.38,doorZ-.05);fittings.add(rim);
  const hub=new THREE.Mesh(new THREE.CylinderGeometry(.054,.058,.035,12),cabin);trimGeometries.push(hub.geometry);
  hub.rotation.x=Math.PI/2;rim.add(hub);
  const rimRadius=rimGeometry.parameters.radius;
  for(const angle of [-1.42,1.42,Math.PI]){
    const spoke=new THREE.Group();spoke.rotation.z=angle;rim.add(spoke);
    fitting(spoke,trim,0,rimRadius*.53,0,.024,rimRadius*.80,.019);
  }
  fitting(fittings,cabin,0,lower+height*.31,fore-.045,halfWidth*1.38,.15,.25);
  for(const [i,side] of [-1,1].entries()){
    fitting(hinges[i],cabin,-side*halfWidth*.15,(upper-lower)*.27,span*.48,.035,(upper-lower)*.33,span*.83);
    fitting(hinges[i],trim,-side*halfWidth*.18,(upper-lower)*.36,span*.51,.045,.032,span*.33);
    fitting(fittings,upholstery,side*halfWidth*.37,lower+.10,seatZ-.10,halfWidth*.48,.15,span*.61);
    fitting(fittings,upholstery,side*halfWidth*.37,lower+(upper-lower)*.32,seatZ+.21,halfWidth*.47,(upper-lower)*.49,.15);
    fitting(fittings,upholstery,side*halfWidth*.37,lower+(upper-lower)*.65,seatZ+.23,halfWidth*.26,(upper-lower)*.18,.12);
  }
  // Keep closed showroom panels exactly as authored until a handle moves.
  function open(left,right){
    hinges[0].rotation.y=-left*1.06;hinges[1].rotation.y=right*1.06;
  }
  function handle(side,target){
    const hinge=hinges[side<0?0:1];
    return hinge.localToWorld(target.set(side*halfWidth*.081,(upper-lower)*.33,span*.78));
  }
  return {halfWidth,doorZ,seatZ,seatY:lower+.14,open,handle,
    wheelGrip(side,target,steer=0){
      rim.rotation.z=steer;
      return rim.localToWorld(target.set(side*rimRadius*.93,rimRadius*.36,.015));
    },
    dispose(){
    for(const [lod,auto,visible] of levels){
      lod.autoUpdate=auto;lod.levels.forEach((l,i)=>{l.object.visible=visible[i];});
    }
    for(const [mesh,original] of originals)mesh.material=original;
    for(const hinge of hinges)hinge.removeFromParent();
    fittings.removeFromParent();
    for(const geom of trimGeometries)geom.dispose();
    for(const material of copies)material.dispose();
  }};
}
