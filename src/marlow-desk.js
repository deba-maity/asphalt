import * as THREE from "three";

const {lerp,smoothstep:smooth}=THREE.MathUtils;

// A brass tag stays on the ring throughout the slide, the pickup and its settling swing.
export function marlowDesk(hotel,clerk,{mesh,std,basic,textures}){
  const brass=std(0xcaa15a,{roughness:.28,metalness:.8});
  const walnut=std(0x4a2a21,{roughness:.52}),inlay=std(0x795440,{roughness:.48});
  const slab=document.createElement("canvas");slab.width=768;slab.height=256;
  const grain=slab.getContext("2d");grain.fillStyle="#414943";grain.fillRect(0,0,768,256);
  // Broken mineral veins follow the same bedding across the entire stone top.
  for(let vein=0;vein<24;vein++){
    const a=vein*41.97;
    grain.beginPath();grain.strokeStyle=vein%3?"rgba(202,192,164,.23)":"rgba(16,32,28,.37)";
    grain.lineWidth=.7+1.4*(.5+.5*Math.sin(a));
    for(let x=0;x<=768;x+=4){
      const y=vein*19-202+x*.22+12*Math.sin(x*.014+a)+3.3*Math.sin(x*.066+a)+1.6*Math.cos(x*.141-a);
      if(x===0)grain.moveTo(x,y);else grain.lineTo(x,y);
    }
    grain.stroke();
  }
  const stone=new THREE.CanvasTexture(slab);stone.colorSpace=THREE.SRGBColorSpace;textures.push(stone);
  const marble=std(0xc0c3ba,{map:stone,roughness:.31,metalness:.06}),enamel=std(0x244e42,{roughness:.25});
  const paper=std(0xdfd2ab),cube=new THREE.BoxGeometry(1,1,1);
  const box=(p,m,x,y,z,w,h,d)=>{
    const item=mesh(p,cube,m,x,y,z);item.scale.set(w,h,d);return item;
  };
  const cylinder=(p,m,x,y,z,r,R,h)=>mesh(p,new THREE.CylinderGeometry(r,R,h,28),m,x,y,z);
  function lettering(text,w,h,bg,ink,font){
    const c=document.createElement("canvas");c.width=512;c.height=192;
    const g=c.getContext("2d");g.fillStyle=bg;g.fillRect(0,0,512,192);
    g.strokeStyle=ink;g.lineWidth=4;g.strokeRect(8,8,496,176);g.textAlign="center";g.textBaseline="middle";
    g.fillStyle=ink;g.font=font+"px Georgia";g.fillText(text,256,102,476);
    const map=new THREE.CanvasTexture(c);map.colorSpace=THREE.SRGBColorSpace;textures.push(map);
    return [new THREE.PlaneGeometry(w,h),basic(0xffffff,{map,side:THREE.DoubleSide})];
  }
  const z=-11.37;
  box(hotel,walnut,.10,.51,z,2.94,1.02,.57);
  box(hotel,marble,.10,1.025,z,3.05,.055,.67);
  box(hotel,brass,.10,.97,z+.288,2.93,.015,.013);
  for(let i=0;i<42;i++)box(hotel,inlay,-1.32+i*.068,.49,z+.291,.023,.83,.022);
  mesh(hotel,...lettering("THE MARLOW",.84,.18,"#253a35","#d7bc79",52),.10,.66,z+.307);
  const bellX=.70,bellZ=z+.23;
  cylinder(hotel,walnut,bellX,1.067,bellZ,.085,.094,.026);
  const dome=mesh(hotel,new THREE.SphereGeometry(.072,24,16,0,Math.PI*2,0,Math.PI/2),brass,bellX,1.078,bellZ);
  dome.scale.y=.72;
  const button=cylinder(hotel,brass,bellX,1.139,bellZ,.023,.012,.019);
  cylinder(hotel,brass,-1.00,1.066,z,.127,.15,.025);
  cylinder(hotel,brass,-1.00,1.24,z,.018,.028,.33);
  const shade=mesh(hotel,new THREE.SphereGeometry(.21,28,20,0,Math.PI*2,0,Math.PI*.55),enamel,-1.00,1.42,z);
  shade.scale.set(1.13,.58,.71);
  const bulb=mesh(hotel,new THREE.SphereGeometry(.040,12,8),basic(0xffdfa4),-1,1.412,z);
  bulb.scale.x=1.7;
  const lamp=new THREE.PointLight(0xffc084,2.8,3.7,2);lamp.position.set(-1,1.40,z+.07);hotel.add(lamp);
  const book=box(hotel,walnut,-.58,1.07,z+.06,.43,.03,.26);book.rotation.y=.18;
  for(const side of [-1,1]){
    const page=box(hotel,paper,-.58+side*.103,1.091,z+.06-side*.018,.20,.013,.24);
    page.rotation.set(0,.18,.038*-side);
  }
  const ledger=document.createElement("canvas");ledger.width=320;ledger.height=384;
  const g=ledger.getContext("2d");g.fillStyle="#dfd3ae";g.fillRect(0,0,320,384);
  g.fillStyle="#544934";g.font="21px Georgia";g.fillText("Room register",22,38);
  g.strokeStyle="#9e8e6c";g.lineWidth=1.5;
  for(let row=0;row<11;row++){
    const y=60+row*29;g.beginPath();g.moveTo(16,y);g.lineTo(302,y);g.stroke();
    if(row<8){g.font="italic 14px Georgia";g.fillText(["12   L. East","24   C. Rios","03   J. Hale","17   A. Ford"][row%4],26,y+20);}
  }
  const sheet=new THREE.CanvasTexture(ledger);sheet.colorSpace=THREE.SRGBColorSpace;textures.push(sheet);
  const entry=mesh(hotel,new THREE.PlaneGeometry(.19,.23),std(0xece1c7,{map:sheet}),-.48,1.100,z+.041);
  entry.rotation.order="YXZ";entry.rotation.set(-Math.PI/2,.18,0);
  const keys=new THREE.Group(),fob=new THREE.Group();hotel.add(keys);keys.add(fob);
  const ring=mesh(keys,new THREE.TorusGeometry(.022,.0035,8,22),brass);ring.rotation.y=.25;
  const key=box(keys,brass,.003,-.037,.007,.012,.067,.006);key.rotation.z=.16;
  box(keys,brass,.009,-.058,.007,.022,.011,.006);
  fob.position.set(-.005,-.015,-.007);
  box(fob,enamel,0,-.055,0,.079,.107,.010);
  mesh(fob,...lettering("307",.075,.061,"#294a3f","#ffda95",112),0,-.052,.006);
  const reverse=mesh(fob,...lettering("307",.075,.061,"#294a3f","#ffda95",112),0,-.052,-.006);reverse.rotation.y=Math.PI;
  const thumb=new THREE.Vector3(),index=new THREE.Vector3();
  const palm=new THREE.Vector3(),point=new THREE.Vector3(),eyes=new THREE.Vector3();
  const reach=(actor,side,target,weight)=>{
    actor.bones["Bip01"+side+"Hand"].getWorldPosition(palm).lerp(target,weight);
    actor.reachFor(side,palm);
  };
  function reset(){
    keys.position.set(.44,1.070,-11.55);keys.rotation.set(-Math.PI*.5,0,.16);fob.rotation.set(0,0,0);
    if(clerk){clerk.root.position.set(.42,0,-11.94);clerk.root.rotation.set(0,-.11,0);clerk.pose(0,0,0,{nod:.09});}
    keys.visible=true;button.position.y=1.139;
  }
  reset();
  return function draw(t,driver,guest,cameraAt,portrait){
    reset();
    if(t<21.2)return;
    const visitor=guest||driver,age=t-21.2;
    const press=smooth(t,21.27,21.74)*(1-smooth(t,21.80,22.23)),slide=smooth(t,22.38,23.21);
    const take=smooth(t,23.16,23.68),raise=smooth(t,23.48,24.39),turn=smooth(t,24.01,24.90);
    const pocket=smooth(t,24.61,25.34);
    visitor.root.position.set(.45+.025*press,0,-10.71-.06*press);
    visitor.root.rotation.set(0,Math.PI-.18+.73*(guest?turn:0),0);
    visitor.pose(age,0,0,{nod:.22*press+.18*take-.14*turn});visitor.speak(null,0,.30+.50*turn);
    if(guest){
      driver.root.position.set(-.37,0,-10.59);driver.root.rotation.set(0,2.77-.41*turn,0);
      driver.pose(age+1.3,0,0,{nod:.15*Math.sin(turn*Math.PI)});driver.speak(null,0,.36+.39*turn);
      visitor.bones.Bip01LEye.getWorldPosition(eyes);driver.attend(eyes,.84);
    }
    button.position.y-=.012*smooth(t,21.72,21.76)*(1-smooth(t,21.81,21.90));
    keys.position.set(lerp(.44,.48,slide),1.070,lerp(-11.55,-11.105,slide));
    if(clerk){
      clerk.pose(age+.8,0,0,{talk:.34,nod:.17*Math.sin(smooth(t,22.03,23.97)*Math.PI)});
      clerk.speak("marlow-key",t-22.02,.44);
      point.copy(keys.position);point.y+=.055;reach(clerk,"R",point,.92*(1-smooth(t,23.10,23.65)));
      clerk.grasp("R",.26*(1-take));visitor.bones.Bip01LEye.getWorldPosition(eyes);clerk.attend(eyes,.90);
    }
    point.set(bellX,1.171,bellZ);reach(visitor,"R",point,press);visitor.grasp("R",.09+press*.23,true);
    const hold=smooth(t,22.74,23.35);
    point.set(.48-.22*raise,1.15+.28*raise,-11.04+.36*raise);
    visitor.root.localToWorld(thumb.set(-.17,.90,.14));point.lerp(thumb,pocket);
    reach(visitor,"R",point,hold);
    point.set(.48-.22*raise,1.057+.36*raise,-11.12+.29*raise);
    if(hold>0)visitor.pointAt("R",point,hold*(.80-.47*raise)*(1-pocket));
    visitor.grasp("R",.24+take*.68);
    visitor.bones.Bip01RFinger02.getWorldPosition(thumb);visitor.bones.Bip01RFinger12.getWorldPosition(index);
    point.lerpVectors(thumb,index,.5);point.y-=.012;
    keys.position.lerp(point,take);if(pocket===0)keys.position.y=Math.max(1.071,keys.position.y);
    keys.visible=pocket<.96;
    const clearance=Math.max(pocket,smooth(keys.position.y,1.071,1.21));
    keys.rotation.set(lerp(-Math.PI*.50,-.09,clearance),.41*clearance,.16+.09*raise);
    fob.rotation.z=.44*Math.sin((t-23.47)*13)*Math.exp(-Math.max(0,t-23.47)*2.3)*take;
    if(guest){driver.bones.Bip01REye.getWorldPosition(eyes);}
    else if(clerk){clerk.bones.Bip01REye.getWorldPosition(eyes);}
    else eyes.set(.42,1.6,-11.89);
    point.copy(keys.position).lerp(eyes,turn);visitor.attend(point,.90);
    if(t<22.95){
      cameraAt(1.65-age*.11,1.59,-9.72,.35,1.40,-11.46,portrait?53:40);
    }else if(t<24.05){
      cameraAt(.97,1.39,-10.74,.43-.07*raise,1.13+.22*raise,-11.22+.18*raise,portrait?58:44);
    }else{
      const u=smooth(t,24.05,25.4);
      cameraAt(-.18-.23*u,1.62,-11.89,guest ? .20 : .39,1.48,-10.70,portrait?55:40);
    }
  };
}
