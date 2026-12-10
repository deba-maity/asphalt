import * as THREE from "three";

// The route table and the folded sheet use the same print. The highlighted
// turn is returned in paper UVs so the actor can put her finger on the ink.
export function printRouteNotes(map){
  const sheet=document.createElement("canvas");sheet.width=576;sheet.height=384;
  const ink=sheet.getContext("2d");
  ink.fillStyle="#ddd2b4";ink.fillRect(0,0,576,384);
  ink.save();ink.beginPath();ink.rect(14,55,548,310);ink.clip();
  ink.translate(25,48);ink.rotate(-.10);
  for(let row=-1;row<13;row++)for(let col=-2;col<19;col++){
    const seed=Math.abs(Math.sin(row*47+col*91));
    const x=col*39+((row%3)*3),y=row*32;
    ink.fillStyle=seed>.91?"#b6b99b":seed>.52?"#c4bdab":"#cfc6b0";
    ink.fillRect(x,y,34,26);
    ink.strokeStyle="#b8b39e";ink.lineWidth=.8;ink.strokeRect(x+2,y+2,30,22);
    ink.beginPath();ink.moveTo(x+14,y+2);ink.lineTo(x+14,y+23);ink.stroke();
  }
  ink.restore();
  const xs=map.route.map(p=>p[0]),zs=map.route.map(p=>p[1]);
  const minX=Math.min(...xs),minZ=Math.min(...zs),spanX=Math.max(...xs)-minX,spanZ=Math.max(...zs)-minZ;
  const scale=Math.min(502/spanX,259/spanZ);
  const points=map.route.map(([x,z])=>[286+(x-minX-spanX/2)*scale,211+(z-minZ-spanZ/2)*scale]);
  ink.lineJoin="round";ink.lineCap="round";
  ink.beginPath();points.forEach(([x,y],i)=>ink[i?"lineTo":"moveTo"](x,y));ink.closePath();
  for(const [stroke,width] of [["#b0a38c",11],["#ede6cc",8],["#915344",3]]){
    ink.strokeStyle=stroke;ink.lineWidth=width;ink.stroke();
  }
  const index=Math.floor(points.length*.39),[mx,my]=points[index],[px,py]=points[index-1];
  ink.strokeStyle="#88432f";ink.lineWidth=2.6;ink.beginPath();
  ink.ellipse(mx,my,15,11,-.27,.14,Math.PI*2+.04);ink.stroke();
  const sign=mx<285?1:-1;
  ink.beginPath();ink.moveTo(mx+sign*14,my-5);ink.quadraticCurveTo(mx+sign*27,my-21,mx+sign*54,my-20);ink.stroke();
  ink.strokeStyle="#8f876f";ink.lineWidth=1;
  for(const index of [0,1]){
    const street=map.streets?.[index];if(!street)continue;
    const [x,y]=points[Math.min(points.length-1,street[0])];ink.fillStyle="#59584c";ink.font="11px sans-serif";
    ink.fillText(street[1],Math.max(24,Math.min(420,x+6)),Math.max(73,Math.min(336,y-8)));
  }
  ink.fillStyle="#3c433c";ink.font="bold 25px sans-serif";ink.fillText(map.name.toUpperCase(),17,36);
  ink.textAlign="right";ink.font="12px monospace";ink.fillText("MERCER YARD / ROUTE NOTES",557,35);ink.textAlign="left";
  ink.fillRect(16,45,544,2);
  const crease=ink.createLinearGradient(276,0,298,0);
  for(const [at,col] of [[0,"#534a3700"],[.44,"#534a372e"],[.5,"#fff4d656"],[1,"#fff4d600"]])crease.addColorStop(at,col);
  ink.fillStyle=crease;ink.fillRect(276,0,22,384);
  const texture=new THREE.CanvasTexture(sheet);texture.colorSpace=THREE.SRGBColorSpace;
  return {texture,from:[px/576-.5,.5-py/384],turn:[mx/576-.5,.5-my/384]};
}
