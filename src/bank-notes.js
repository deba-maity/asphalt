import * as THREE from "three";

// All six sides of the fictional Meridian deposit bundle share one draw.
// Leave a gutter between the printed areas so the paper edges survive mipmaps.
export function bankNotes(){
  const canvas=document.createElement("canvas");canvas.width=512;canvas.height=512;
  const g=canvas.getContext("2d");
  g.fillStyle="#adad92";g.fillRect(0,0,512,512);
  function side(top,reverse){
    g.save();g.translate(0,top);
    const tint=g.createLinearGradient(0,0,500,210);
    tint.addColorStop(0,reverse?"#babfaf":"#b6be9f");tint.addColorStop(.55,"#dbd8b6");tint.addColorStop(1,"#b5bca2");
    g.fillStyle=tint;g.fillRect(0,0,512,210);
    g.strokeStyle="#688475";g.lineWidth=.65;
    for(let n=0;n<28;n++){
      g.beginPath();
      for(let x=5;x<=506;x+=2){
        const y=16+n*6.5+7*Math.sin(x*.075+n*.53)*Math.cos(x*.018);
        if(x===5)g.moveTo(x,y);else g.lineTo(x,y);
      }g.stroke();
    }
    g.strokeStyle="#445c52";g.lineWidth=2;
    for(const n of [7,11])g.strokeRect(n,n,512-2*n,210-2*n);
    for(const x of [86,405]){
      for(let i=0;i<11;i++){
        g.beginPath();
        for(let k=0;k<=240;k++){
          const t=k/240*Math.PI*2,r=37+i*1.8+4*Math.sin(t*13+i*.31);
          const px=x+Math.cos(t)*r,py=110+Math.sin(t)*r*.91;
          if(!k)g.moveTo(px,py);else g.lineTo(px,py);
        }g.lineWidth=.6;g.stroke();
      }
    }
    // An engraved view of the fictional branch's three-arch arcade.
    g.fillStyle="#c8ccb3";g.fillRect(211,68,114,75);g.strokeStyle="#536e60";g.lineWidth=1.5;
    for(let i=0;i<3;i++){
      const x=216+i*36;
      for(const inset of [0,3,6]){g.beginPath();g.moveTo(x+inset,141);g.lineTo(x+inset,104);g.arc(x+16,104,16-inset,Math.PI,0);g.lineTo(x+32-inset,141);g.stroke();}
    }
    for(let i=0;i<6;i++){g.beginPath();g.moveTo(207+i,72+i*2);g.lineTo(269,49+i*2);g.lineTo(329-i,72+i*2);g.stroke();}
    for(let i=0;i<4;i++)g.strokeRect(206-i,143+i*2,124+i*2,1);
    g.textAlign="center";g.fillStyle="#344f46";g.font="bold 56px Georgia";
    g.fillText(reverse?"M":"20",86,127);g.fillText("20",405,127);
    g.font="bold 18px Georgia";g.fillText(reverse?"MERCER DISTRICT":"MERIDIAN RESERVE",277,37);
    g.font="12px Georgia";g.fillText(reverse?"NIGHT CLEARING HOUSE":"TWENTY MERIDIAN CREDITS",281,181);
    g.font="10px monospace";g.fillText("M R  0 8 4 7 1",427,181);
    g.fillStyle="#bd976b";g.fillRect(144,0,64,210);g.fillStyle="#d4b48c";g.fillRect(147,0,58,210);
    g.fillStyle="#795e4a";g.fillRect(152,0,1,210);g.fillRect(200,0,1,210);
    g.translate(181,105);g.rotate(-Math.PI/2);g.font="bold 14px Georgia";g.fillText("NIGHT DEPOSIT",0,0);
    g.restore();
  }
  side(3,false);side(221,true);
  g.fillStyle="#c5c6ab";g.fillRect(0,439,512,71);
  for(let y=439;y<510;y+=2){g.fillStyle=y%6===1?"#87907b":"#aaa993";g.fillRect(0,y,512,1);}
  g.fillStyle="#c9a77f";g.fillRect(144,439,64,71);
  const map=new THREE.CanvasTexture(canvas);map.colorSpace=THREE.SRGBColorSpace;
  const geometry=new THREE.BoxGeometry(.151,.018,.072),uv=geometry.attributes.uv;
  for(let face=0;face<6;face++){
    const faceTop=face===2?3:face===3?221:439,height=face===2 || face===3?210:71;
    for(let i=face*4;i<face*4+4;i++){
      let u=uv.getX(i);if(face===5)u=1-u;
      const x=face<2?230+u*200:1+u*510;
      uv.setXY(i,x/512,1-(faceTop+1+(1-uv.getY(i))*(height-2))/512);
    }
  }
  geometry.clearGroups();
  return {geometry,material:new THREE.MeshStandardMaterial({map,roughness:.91,metalness:0})};
}
