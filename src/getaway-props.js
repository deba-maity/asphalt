import * as THREE from "three";
import {consolidateRigidPieces} from "./rendering.js";

// The soft holdall and scarf follow the actors across the live curbside cut.
export function getawayProps(){
  const materials=[],geometry=[],textures=[];
  function material(color,options={}){
    const m=new THREE.MeshStandardMaterial({color,roughness:.91,...options});materials.push(m);return m;
  }
  function add(group,shape,surface){
    const item=new THREE.Mesh(shape,surface);geometry.push(shape);group.add(item);return item;
  }
  const weave=document.createElement("canvas");weave.width=256;weave.height=128;
  const ink=weave.getContext("2d");ink.fillStyle="#584243";ink.fillRect(0,0,256,128);
  for(let y=0;y<128;y+=3){ink.fillStyle=y%2?"#604647":"#493a39";ink.fillRect(0,y,256,1);}
  for(let x=0;x<256;x+=3){ink.fillStyle="#43323240";ink.fillRect(x,0,1,128);}
  for(const y of [25,94]){ink.fillStyle="#465450";ink.fillRect(0,y,256,9);ink.fillStyle="#9c9281";for(let x=0;x<256;x+=6)ink.fillRect(x,y+1,3,1);}
  // Broken warp threads and faded corners read differently from the continuous webbing.
  let seed=1879;
  const grain=()=>{seed=(1664525*seed+1013904223)>>>0;return seed/4294967296;};
  for(let i=0;i<920;i++){
    const x=grain()*256,y=grain()*128;
    ink.fillStyle=i%3?"rgba(223,202,174,.09)":"rgba(20,20,23,.16)";
    ink.fillRect(x,y,1+grain()*4,.6+grain());
  }
  const fabric=new THREE.CanvasTexture(weave);
  fabric.colorSpace=THREE.SRGBColorSpace;textures.push(fabric);
  const bag=new THREE.Group();bag.name="Striped cash holdall";
  const fixed=new THREE.Group();bag.add(fixed);
  const profile=[[-.30,.065],[-.288,.13],[-.249,.173],[-.16,.181],[-.035,.174],[.12,.182],[.24,.169],[.286,.126],[.298,.059]];
  const shell=add(bag,new THREE.LatheGeometry(profile.map(([z,r])=>new THREE.Vector2(r,z)),28),
    material(0xffffff,{map:fabric,bumpMap:fabric,bumpScale:.0011,roughness:.89}));
  // The weight pulls the cloth down between the webbing. Flatten the base
  // and break up the circular profile with shallow lengthwise folds.
  const vertices=shell.geometry.getAttribute("position");
  const angles=[],shellIndices=shell.geometry.index.array,panels=[];
  const spread=vertices.clone();
  for(let i=0;i<vertices.count;i++){
    const x=vertices.getX(i),z=vertices.getZ(i),length=vertices.getY(i),angle=Math.atan2(z,x);
    angles[i]=Math.atan2(x,-z);
    const fold=1+.061*Math.cos(5*angle+length*6)+.035*Math.sin(3*angle-length*9);
    const neck=1-THREE.MathUtils.smoothstep(Math.abs(length),.16,.252);
    const crease=(1-THREE.MathUtils.smoothstep(Math.abs(angles[i]),.45,.98))*(Math.abs(length)<.254?1:0);
    const minX=Math.sign(x)*Math.max(.003,Math.abs(x*fold)-.073*crease);
    const height=Math.min(.120,z*fold)+.019*Math.cos(length*11);
    vertices.setXYZ(i,minX,length,height);
    spread.setXYZ(i,minX+Math.sign(x)*.074*crease*neck,length,height+.007*crease*neck);
  }
  for(let i=0;i<shellIndices.length;i+=3){
    const a=shellIndices[i],b=shellIndices[i+1],c=shellIndices[i+2];
    const along=(vertices.getY(a)+vertices.getY(b)+vertices.getY(c))/3;
    if(Math.abs(along)<.242 && [a,b,c].every(k=>Math.abs(angles[k])<.46))continue;
    panels.push(a,b,c);
  }
  shell.geometry.setIndex(panels);shell.geometry.morphAttributes.position=[spread];shell.updateMorphTargets();
  shell.geometry.computeVertexNormals();shell.rotation.x=Math.PI/2;shell.scale.z=.82;
  shell.castShadow=true;
  const leather=material(0x513d3a),binding=material(0x585951),webbing=material(0x505b53),teeth=material(0xbac1b6,{metalness:.68,roughness:.41});
  function tube(group,points,r,surface){
    return add(group,new THREE.TubeGeometry(new THREE.CatmullRomCurve3(points.map(p=>new THREE.Vector3(...p))),18,r,6,false),surface);
  }
  const lining=new THREE.PlaneGeometry(.19,.50,8,10),inner=lining.attributes.position;
  for(let i=0;i<inner.count;i++){
    const across=inner.getX(i),length=inner.getY(i),u=across/.095;
    inner.setXYZ(i,across,.084+.051*u*u+.008*Math.cos(length*20),length);
  }
  lining.computeVertexNormals();
  add(bag,lining,material(0x31282b,{side:THREE.DoubleSide,roughness:.97}));
  const zipper=[],handles=[];
  const slider=add(bag,new THREE.BoxGeometry(.023,.012,.029),teeth);
  const tab=add(slider,new THREE.TorusGeometry(.016,.003,6,12),teeth);
  tab.position.z=.018;tab.rotation.x=-.97;
  for(const s of [-1,1]){
    tube(fixed,[[s*.141,-.074,-.219],[s*.154,.012,-.143],[s*.162,.074,-.115],[s*.12,.117,-.092]],.0037,binding);
    tube(fixed,[[s*.135,-.081,.218],[s*.149,.014,.146],[s*.159,.073,.125],[s*.115,.122,.098]],.0037,binding);
    const cap=add(fixed,new THREE.CircleGeometry(.077,20),leather);cap.position.z=s*.295;cap.rotation.y=s<0?Math.PI:0;
    const handle=tube(bag,[[s*.091,.143,-.145],[s*.056,.231,-.083],[s*.013,.259,0],[s*.052,.228,.083],[s*.091,.143,.145]],.012,webbing);
    // Only the free loop folds. The stitched ends remain at the brass rings
    // as the webbing takes the load and straightens under the fingers.
    const taut=handle.geometry.attributes.position,slack=taut.clone();
    for(let i=0;i<slack.count;i++){
      const fold=THREE.MathUtils.smoothstep(taut.getY(i),.147,.255);
      slack.setXYZ(i,taut.getX(i)+s*.056*fold,taut.getY(i)-.062*fold,taut.getZ(i)+.017*fold);
    }
    handle.geometry.morphAttributes.position=[slack];handle.updateMorphTargets();handles.push(handle);
    for(const end of [-1,1]){
      const ring=add(fixed,new THREE.TorusGeometry(.021,.0032,6,14),teeth);
      ring.rotation.y=Math.PI/2;ring.position.set(s*.092,.134,end*.145);
    }
    zipper.push(tube(bag,[[s*.020,.143,-.24],[s*.022,.158,0],[s*.020,.143,.24]],.004,teeth));
  }
  const disguise=new THREE.Group();disguise.name="Getaway mask";
  const linen=document.createElement("canvas");linen.width=256;linen.height=128;
  const dye=linen.getContext("2d");dye.fillStyle="#c6c0b4";dye.fillRect(0,0,256,128);
  for(let y=0;y<128;y+=2){dye.fillStyle=y%6?"#ada99f":"#bdb7ab";dye.fillRect(0,y,256,1);}
  dye.strokeStyle="#eeead33e";dye.lineWidth=1;
  for(let x=-128;x<256;x+=3){dye.beginPath();dye.moveTo(x,0);dye.lineTo(x+128,128);dye.stroke();}
  for(const y of [5,11,107,116,121]){dye.fillStyle=y===116?"#807d76":"#f0e8d0";dye.fillRect(0,y,256,y===116?3:1);}
  dye.strokeStyle="#e9e3cc";dye.lineWidth=1.4;
  for(let x=0;x<256;x+=16){dye.beginPath();dye.moveTo(x,112);dye.lineTo(x+7,108);dye.lineTo(x+14,112);dye.stroke();}
  const yarn=new THREE.CanvasTexture(linen);yarn.colorSpace=THREE.SRGBColorSpace;textures.push(yarn);
  const kerchief=material(0x963f42,{map:yarn,side:THREE.DoubleSide}),teal=material(0x286863,{map:yarn,side:THREE.DoubleSide});
  const rows=8,columns=32,positions=[],uv=[],draft=[],breath=[],indices=[];
  // A kerchief wraps over the nose bridge and tucks below the jaw. The
  // hanging point in front and the alternating folds follow the head.
  for(let row=0;row<rows;row++){
    const v=row/(rows-1);
    for(let column=0;column<=columns;column++){
      const a=column*2*Math.PI/columns,front=Math.max(0,Math.cos(a));
      const fold=1+.046*Math.sin(v*13+.9*a)+.023*Math.cos(6*a+v*2);
      const x=Math.sin(a)*(.080-.021*v)*fold;
      const y=-.040-.016*(1-front)-v*(.062+.088*front**2);
      const z=.014+Math.cos(a)*(.087-.025*v)*fold+front*(.038+.012*Math.sin(v*Math.PI));
      positions.push(x,y,z);uv.push(column/columns,1-v);
      const tip=v*v*front,cheek=Math.sin(v*Math.PI)*front;
      draft.push(x+.021*tip,y+.029*tip,z-.035*tip);
      breath.push(x,y-.003*cheek,z+.008*cheek);
      if(row && column){
        const k=row*(columns+1)+column;indices.push(k-columns-2,k-columns-1,k,k-columns-2,k,k-1);
      }
    }
  }
  const wrap=new THREE.BufferGeometry();wrap.setAttribute("position",new THREE.Float32BufferAttribute(positions,3));
  wrap.setAttribute("uv",new THREE.Float32BufferAttribute(uv,2));
  wrap.morphAttributes.position=[new THREE.Float32BufferAttribute(draft,3),new THREE.Float32BufferAttribute(breath,3)];
  wrap.setIndex(indices);wrap.computeVertexNormals();
  const scarf=add(disguise,wrap,kerchief);scarf.name="Woven kerchief";
  const glasses=new THREE.Group();glasses.name="Driver's glasses";disguise.add(glasses);
  const lenses=material(0x162121,{metalness:.29,roughness:.16}),frame=material(0x34332e,{metalness:.67,roughness:.30});
  for(const sign of [-1,1]){
    const shape=new THREE.Shape();
    shape.moveTo(-.028,.010);shape.bezierCurveTo(-.020,.018,.020,.018,.028,.009);
    shape.bezierCurveTo(.032,-.002,.021,-.021,.004,-.020);shape.bezierCurveTo(-.014,-.020,-.029,-.010,-.028,.010);
    const glass=add(glasses,new THREE.ShapeGeometry(shape,12),lenses);glass.position.set(sign*.034,0,.107);
    glass.rotation.y=sign*.28;glass.material.side=THREE.DoubleSide;
    tube(glasses,[[sign*.009,.008,.112],[sign*.031,.016,.111],[sign*.061,.011,.102],[sign*.075,.004,.074],[sign*.080,-.006,.012]],.0025,frame);
  }
  tube(glasses,[[-.010,.006,.111],[0,.010,.117],[.010,.006,.111]],.0025,frame);
  for(const group of [fixed,disguise]){
    consolidateRigidPieces(group);
    group.traverse(child=>{if(child.geometry?.userData.disposeWithActor)geometry.push(child.geometry);});
  }
  const fitted=[],cloth=[];
  function dress(actor){
    const mask=disguise.clone(true);fitted.push(mask);
    const textile=mask.getObjectByName(scarf.name);cloth.push({actor,textile});
    if(actor.role==="courier"){mask.getObjectByName(glasses.name).removeFromParent();textile.material=teal;}
    const b=actor.bones;
    // Work in character coordinates, then parent to the moving head while
    // preserving the fitted position and world scale of the accessories.
    const center=b.Bip01REye.getWorldPosition(new THREE.Vector3()).lerp(b.Bip01LEye.getWorldPosition(new THREE.Vector3()),.5);
    actor.root.worldToLocal(center);mask.position.copy(center);mask.position.z-=.079;
    actor.root.add(mask);b.Bip01Head.attach(mask);
  }
  function dispose(){
    bag.removeFromParent();for(const mask of fitted)mask.removeFromParent();
    for(const item of [...geometry,...materials,...textures])item.dispose();
  }
  return {bag,dress,dispose,
    flutter(time,courierPace,driverPace){
      for(const {actor,textile} of cloth){
        const courier=actor.role==="courier",pace=THREE.MathUtils.clamp(courier?courierPace:driverPace,0,1);
        const phase=time*(2.29+.76*pace)+(courier?.77:2.41);
        textile.morphTargetInfluences[0]=pace*(.57+.28*Math.sin(phase*2.4)+.13*Math.sin(phase*3.2));
        textile.morphTargetInfluences[1]=.52+.45*Math.sin(phase);
      }
    },
    lipMark(point){return bag.localToWorld(point.set(.071,.150,-.10));},
    tabMark(point){return tab.localToWorld(point.set(0,.011,0));},
    setTension(amount){
    for(const handle of handles)handle.morphTargetInfluences[0]=1-amount;
  },setOpen(amount){
    slider.position.set(.010,.158,-.21+.42*amount);tab.rotation.z=.32*Math.sin(amount*Math.PI);
    shell.morphTargetInfluences[0]=amount;
    zipper.forEach((edge,i)=>edge.position.x=(i?1:-1)*amount*.050);
  }};
}
