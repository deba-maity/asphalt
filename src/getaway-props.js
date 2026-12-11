import * as THREE from "three";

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
  const profile=[[-.30,.065],[-.288,.13],[-.249,.173],[-.16,.181],[-.035,.174],[.12,.182],[.24,.169],[.286,.126],[.298,.059]];
  const shell=add(bag,new THREE.LatheGeometry(profile.map(([z,r])=>new THREE.Vector2(r,z)),28),
    material(0xffffff,{map:fabric,bumpMap:fabric,bumpScale:.0011,roughness:.89}));
  // The weight pulls the cloth down between the webbing. Flatten the base
  // and break up the circular profile with shallow lengthwise folds.
  const vertices=shell.geometry.getAttribute("position");
  for(let i=0;i<vertices.count;i++){
    const x=vertices.getX(i),z=vertices.getZ(i),length=vertices.getY(i),angle=Math.atan2(z,x);
    const fold=1+.061*Math.cos(5*angle+length*6)+.035*Math.sin(3*angle-length*9);
    vertices.setXYZ(i,x*fold,length,Math.min(.120,z*fold)+.019*Math.cos(length*11));
  }
  shell.geometry.computeVertexNormals();shell.rotation.x=Math.PI/2;shell.scale.z=.82;
  shell.castShadow=true;
  const leather=material(0x513d3a),binding=material(0x585951),webbing=material(0x505b53),teeth=material(0xbac1b6,{metalness:.68,roughness:.41});
  function tube(group,points,r,surface){
    return add(group,new THREE.TubeGeometry(new THREE.CatmullRomCurve3(points.map(p=>new THREE.Vector3(...p))),18,r,6,false),surface);
  }
  const opening=add(bag,new THREE.SphereGeometry(1,24,10),material(0x1b1518));
  opening.position.y=.147;opening.scale.set(.006,.022,.195);
  const zipper=[];
  const slider=add(bag,new THREE.BoxGeometry(.023,.012,.029),teeth);
  const tab=add(slider,new THREE.TorusGeometry(.016,.003,6,12),teeth);
  tab.position.z=.018;tab.rotation.x=-.97;
  for(const s of [-1,1]){
    tube(bag,[[s*.141,-.074,-.219],[s*.154,.012,-.143],[s*.162,.074,-.115],[s*.12,.117,-.092]],.0037,binding);
    tube(bag,[[s*.135,-.081,.218],[s*.149,.014,.146],[s*.159,.073,.125],[s*.115,.122,.098]],.0037,binding);
    const cap=add(bag,new THREE.CircleGeometry(.077,20),leather);cap.position.z=s*.295;cap.rotation.y=s<0?Math.PI:0;
    tube(bag,[[s*.091,.143,-.145],[s*.056,.231,-.083],[s*.013,.259,0],[s*.052,.228,.083],[s*.091,.143,.145]],.012,webbing);
    for(const end of [-1,1]){
      const ring=add(bag,new THREE.TorusGeometry(.021,.0032,6,14),teeth);
      ring.rotation.y=Math.PI/2;ring.position.set(s*.092,.134,end*.145);
    }
    zipper.push(tube(bag,[[s*.020,.143,-.24],[s*.022,.158,0],[s*.020,.143,.24]],.004,teeth));
  }
  const disguise=new THREE.Group();disguise.name="Getaway mask";
  const kerchief=material(0x8a3634,{side:THREE.DoubleSide}),piping=material(0x99564e);
  const rows=6,columns=28,positions=[],indices=[];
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
      positions.push(x,y,z);
      if(row && column){
        const k=row*(columns+1)+column;indices.push(k-columns-2,k-columns-1,k,k-columns-2,k,k-1);
      }
    }
  }
  const wrap=new THREE.BufferGeometry();wrap.setAttribute("position",new THREE.Float32BufferAttribute(positions,3));
  wrap.setIndex(indices);wrap.computeVertexNormals();add(disguise,wrap,kerchief);
  tube(disguise,[[-.055,-.076,.108],[-.030,-.099,.127],[.012,-.112,.128],[.047,-.121,.112]],.0011,piping);
  const lenses=material(0x162121,{metalness:.29,roughness:.16}),frame=material(0x34332e,{metalness:.67,roughness:.30});
  for(const sign of [-1,1]){
    const shape=new THREE.Shape();
    shape.moveTo(-.028,.010);shape.bezierCurveTo(-.020,.018,.020,.018,.028,.009);
    shape.bezierCurveTo(.032,-.002,.021,-.021,.004,-.020);shape.bezierCurveTo(-.014,-.020,-.029,-.010,-.028,.010);
    const glass=add(disguise,new THREE.ShapeGeometry(shape,12),lenses);glass.position.set(sign*.034,0,.107);
    glass.rotation.y=sign*.28;glass.material.side=THREE.DoubleSide;
    tube(disguise,[[sign*.009,.008,.112],[sign*.031,.016,.111],[sign*.061,.011,.102],[sign*.075,.004,.074],[sign*.080,-.006,.012]],.0025,frame);
  }
  tube(disguise,[[-.010,.006,.111],[0,.010,.117],[.010,.006,.111]],.0025,frame);
  const fitted=[];
  function dress(actor){
    const mask=disguise.clone(true);fitted.push(mask);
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
  return {bag,dress,dispose,setOpen(amount){
    slider.position.set(.010,.158,-.21+.42*amount);tab.rotation.z=.32*Math.sin(amount*Math.PI);
    opening.visible=amount>.01;opening.scale.x=.006+.069*amount;
    zipper.forEach((edge,i)=>edge.position.x=(i?1:-1)*amount*.050);
  }};
}
