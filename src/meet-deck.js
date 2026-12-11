import * as THREE from "three";
import {consolidateRigidPieces} from "./rendering.js";

export function dressDeck(party,discs,x,z,{mesh,std,basic,textures,geometries}){
  const hardware=new THREE.Group();party.add(hardware);
  const metal=std(0x878b88,{metalness:.85,roughness:.34}),rubber=std(0x272b2e,{roughness:.78});
  const dial=new THREE.CylinderGeometry(.013,.015,.017,12);
  const button=new THREE.BoxGeometry(.033,.009,.028);
  function painted(width,height,paint){
    const c=document.createElement("canvas");c.width=width;c.height=height;paint(c.getContext("2d"));
    const texture=new THREE.CanvasTexture(c);texture.colorSpace=THREE.SRGBColorSpace;textures.push(texture);return texture;
  }
  // Road cases sit on rubber casters. The aluminium edging, corner guards
  // and recessed latches catch the light even from across the dance area.
  const panelMap=painted(768,224,g=>{
    g.fillStyle="#34353a";g.fillRect(0,0,768,224);
    let seed=3984;
    const noise=()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296;};
    for(let i=0;i<9500;i++){
      g.fillStyle=noise()>.5?"rgba(202,191,174,.15)":"rgba(0,0,0,.22)";
      g.fillRect(noise()*768,noise()*224,1+noise()*2,1);
    }
    for(const x of [32,644]){
      g.fillStyle="#202224";g.fillRect(x,67,90,70);
      g.strokeStyle="#85857f";g.lineWidth=4;g.strokeRect(x+2,69,86,66);
      g.fillStyle="#666563";g.fillRect(x+21,82,47,16);g.fillRect(x+38,98,14,20);
      g.fillStyle="#a5a097";g.fillRect(x+24,83,42,3);
    }
    g.save();g.translate(240,153);g.rotate(-.034);g.fillStyle="#a9a59b";g.fillRect(0,0,110,24);
    g.fillStyle="#393637";g.font="bold 16px monospace";g.fillText("AUDIO  02",8,17);g.restore();
    for(const x of [12,135,283,435,632,754])for(const y of [12,212]){
      g.fillStyle="#a4a39b";g.beginPath();g.arc(x,y,3.2,0,Math.PI*2);g.fill();
      g.fillStyle="#444544";g.fillRect(x-1.8,y,3.6,1);
    }
  });
  const plywood=std(0xffffff,{map:panelMap,roughness:.72});
  const rail=std(0xa2a8a5,{metalness:.73,roughness:.38}),box=new THREE.BoxGeometry(1,1,1);
  const piece=(m,X,Y,Z,w,h,d)=>{const p=mesh(hardware,box,m,X,Y,Z);p.scale.set(w,h,d);return p;};
  for(const [cx,cy,w,h] of [[x,.31,1.62,.36],[x-.016,.74,1.55,.41]]){
    piece(rubber,cx,cy,z,w,h,.54);piece(plywood,cx,cy,z+.277,w-.017,h-.015,.010);
    for(const yy of [cy-h/2,cy+h/2])piece(rail,cx,yy,z,w+.017,.021,.57);
    for(const side of [-1,1]){
      piece(rail,cx+side*(w/2-.014),cy,z+.275,.025,h,.015);
      for(const yy of [cy-h/2+.028,cy+h/2-.028])piece(metal,cx+side*(w/2-.032),yy,z+.284,.065,.056,.022);
    }
  }
  for(const side of [-1,1]){
    const caster=mesh(hardware,new THREE.CylinderGeometry(.052,.052,.052,12),rubber,x+side*.62,.062,z+.16);
    caster.rotation.z=Math.PI/2;piece(metal,x+side*.62,.113,z+.16,.059,.063,.067);
  }
  for(const side of [-1,1]){
    const cable=new THREE.CatmullRomCurve3([new THREE.Vector3(x+side*.72,1.02,z-.12),
      new THREE.Vector3(x+side*.83,.57,z-.20),new THREE.Vector3(x+side*.95,.023,z-.24),
      new THREE.Vector3(x+side*1.54,.018,z-.40),new THREE.Vector3(x+side*2.75,.017,z-.33)]);
    mesh(hardware,new THREE.TubeGeometry(cable,22,.014,5,false),rubber);
  }
  for(const [i,disc] of discs.entries()){
    const vinyl=painted(256,256,g=>{
      g.fillStyle="#242528";g.fillRect(0,0,256,256);
      for(let r=48;r<126;r+=1.8){
        g.strokeStyle=r%4<2?"#4c4a48":"#33363b";g.lineWidth=.85;g.beginPath();g.arc(128,128,r,0,Math.PI*2);g.stroke();
      }
      g.fillStyle=i?"#ab7850":"#48686e";g.beginPath();g.arc(128,128,43,0,Math.PI*2);g.fill();
      g.fillStyle="#e7d8bb";g.fillRect(96,119,36,3);g.fillRect(111,125,41,2);g.fillRect(148,67,6,26);
      g.fillStyle="#252425";g.beginPath();g.arc(128,128,4,0,Math.PI*2);g.fill();
    });
    const top=mesh(disc,new THREE.CircleGeometry(.185,48),std(0xffffff,{map:vinyl,roughness:.54}),0,.010,0);top.rotation.x=-Math.PI/2;
    const edge=mesh(disc,new THREE.TorusGeometry(.183,.004,6,48),metal,0,.005,0);edge.rotation.x=Math.PI/2;
    const baseX=x+(i?1:-1)*.49,baseZ=z-.16;
    mesh(hardware,new THREE.CylinderGeometry(.022,.027,.037,12),metal,baseX+.185,1.158,baseZ);
    const curve=new THREE.CatmullRomCurve3([new THREE.Vector3(baseX+.185,1.184,baseZ),new THREE.Vector3(baseX+.18,1.177,baseZ+.12),new THREE.Vector3(baseX+.098,1.166,baseZ+.20)]);
    mesh(hardware,new THREE.TubeGeometry(curve,12,.0038,6,false),metal,0,0,0);
    mesh(hardware,button,rubber,baseX+.092,1.165,baseZ+.21);
  }
  const panel=painted(256,512,g=>{
    g.fillStyle="#333637";g.fillRect(0,0,256,512);g.fillStyle="#202324";g.fillRect(6,12,244,486);
    for(const x of [49,105,161,217]){
      g.fillStyle="#b0b2a6";for(let y=20;y<282;y+=57){g.fillRect(x-14,y,26,3);g.fillRect(x-19,y+7,36,2);}
      g.fillStyle="#111415";g.fillRect(x-4,295,8,108);g.fillStyle="#6f7576";
      for(let y=299;y<404;y+=13)g.fillRect(x+8,y,8,1);
    }
    g.fillStyle="#6b7070";g.fillRect(43,453,168,2);g.fillStyle="#181719";g.fillRect(44,457,168,12);
  });
  mesh(hardware,new THREE.PlaneGeometry(.43,.47),std(0xffffff,{map:panel,roughness:.53}),x,1.143,z).rotation.x=-Math.PI/2;
  for(const h of [-.155,-.055,.055,.155])for(const v of [-.13,-.069,-.008])mesh(hardware,dial,rubber,x+h,1.155,z+v);
  const pad=[basic(0x6aaaa8),basic(0xaa8b69)];
  for(const s of [-1,1])for(let j=0;j<3;j++)mesh(hardware,button,pad[(j+1)%2],x+s*(.59+j*.045),1.146,z+.195);
  consolidateRigidPieces(hardware);
  hardware.traverse(n=>{if(n.geometry?.userData.disposeWithActor)geometries.push(n.geometry);});
}
