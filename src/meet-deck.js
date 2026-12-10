import * as THREE from "three";

export function dressDeck(party,discs,x,z,{mesh,std,basic,textures}){
  const metal=std(0x878b88,{metalness:.85,roughness:.34}),rubber=std(0x272b2e,{roughness:.78});
  const dial=new THREE.CylinderGeometry(.013,.015,.017,12);
  const button=new THREE.BoxGeometry(.033,.009,.028);
  function painted(width,height,paint){
    const c=document.createElement("canvas");c.width=width;c.height=height;paint(c.getContext("2d"));
    const texture=new THREE.CanvasTexture(c);texture.colorSpace=THREE.SRGBColorSpace;textures.push(texture);return texture;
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
    mesh(party,new THREE.CylinderGeometry(.022,.027,.037,12),metal,baseX+.185,1.158,baseZ);
    const curve=new THREE.CatmullRomCurve3([new THREE.Vector3(baseX+.185,1.184,baseZ),new THREE.Vector3(baseX+.18,1.177,baseZ+.12),new THREE.Vector3(baseX+.098,1.166,baseZ+.20)]);
    mesh(party,new THREE.TubeGeometry(curve,12,.0038,6,false),metal,0,0,0);
    mesh(party,button,rubber,baseX+.092,1.165,baseZ+.21);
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
  mesh(party,new THREE.PlaneGeometry(.43,.47),std(0xffffff,{map:panel,roughness:.53}),x,1.143,z).rotation.x=-Math.PI/2;
  for(const h of [-.155,-.055,.055,.155])for(const v of [-.13,-.069,-.008])mesh(party,dial,rubber,x+h,1.155,z+v);
  const pad=[basic(0x6aaaa8),basic(0xaa8b69)];
  for(const s of [-1,1])for(let j=0;j<3;j++)mesh(party,button,pad[(j+1)%2],x+s*(.59+j*.045),1.146,z+.195);
}
