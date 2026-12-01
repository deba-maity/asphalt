// Integrate the occlusion of each actual vehicle over a soft overhead light.
// This is an offline CPU rasterizer. It never starts a race or WebGL context.
import {chromium} from "playwright";
import {writeFile} from "node:fs/promises";
const base=process.argv[2] || "http://127.0.0.1:5173/";
const browser=await chromium.launch({headless:true,args:["--disable-gpu","--num-raster-threads=1"]});
try {
  const page=await browser.newPage();
  const studio=new URL("contact-studio",base).href;
  await page.route(studio,route=>route.fulfill({contentType:"text/html",body:"<title>Contact shadow baker</title>"}));
  await page.goto(studio);
  const result=await page.evaluate(async()=>{
    const THREE=await import("/node_modules/three/build/three.module.js");
    const {vehicles}=await import("/src/data.js");
    const {createVehicle,animateVehicle,disposeVehicle,loadVehicleDetail}=await import("/src/vehicle.js");
    const specs=[...vehicles,{...vehicles[1],id:"patrol",asset:"police-car",profile:"muscle"}];
    for(const [commuter,profile] of [["coupe","coupe"],["hatch","rally"]])
      specs.push({id:"street-"+commuter,kind:"car",commuter,profile,color:"#536875"});
    const cols=8,w=128,h=160,samples=21;
    const rows=Math.ceil(specs.reduce((n,spec)=>n+(spec.kind==="bike"?4:1),0)/cols);
    const sheet=document.createElement("canvas");sheet.width=cols*w;sheet.height=rows*h;
    const ctx=sheet.getContext("2d"),frames={},vertex=new THREE.Vector3();
    let slot=0;
    for(const spec of specs) {
      if(spec.asset)await loadVehicleDetail(spec,true);
      const model=createVehicle(spec,spec.color,spec.id==="patrol");
      function capture(){
        const xyz=[],faces=[];
        model.updateMatrixWorld(true);
        function extract(node){
          if(!node.visible)return;
          if(node.isLOD){extract(node.levels[0].object);return;}
          const pos=node.geometry?.getAttribute("position");
          if(pos && !node.material?.transparent){
            const offset=xyz.length/3;
            for(let j=0;j<pos.count;j++){
              vertex.fromBufferAttribute(pos,j).applyMatrix4(node.matrixWorld);xyz.push(vertex.x,vertex.y,vertex.z);
            }
            const index=node.geometry.index;
            for(let j=0;j<(index?.count ?? pos.count);j++)faces.push(offset+(index?index.getX(j):j));
          }
          for(const child of node.children)extract(child);
        }
        extract(model);return {xyz,faces};
      }
      const poses=[capture()];
      if(spec.kind==="bike")for(const steer of [0,1,-1]){
        for(let tick=0;tick<100;tick++)animateVehicle(model,30,false,tick/60,steer,false,false,1/60);
        poses.push(capture());
      }
      let x0=Infinity,z0=Infinity,x1=-Infinity,z1=-Infinity;
      for(const {xyz} of poses)for(let j=0;j<xyz.length;j+=3){
        const reach=Math.max(0,xyz[j+1])*.88+.10;
        x0=Math.min(x0,xyz[j]-reach);x1=Math.max(x1,xyz[j]+reach);
        z0=Math.min(z0,xyz[j+2]-reach);z1=Math.max(z1,xyz[j+2]+reach);
      }
      const nx=w/(x1-x0),nz=h/(z1-z0);
      const slots=[];
      for(const [pose,{xyz,faces}] of poses.entries()){
        const u=new Float32Array(xyz.length/3),v=new Float32Array(u.length);
        const mask=new Uint8Array(w*h),counts=new Uint8Array(w*h);
        for(let k=0;k<samples;k++){
          mask.fill(0);
          const radius=.86*Math.sqrt((k+.2)/samples),theta=k*2.39996323;
          const dx=Math.cos(theta)*radius,dz=Math.sin(theta)*radius;
          for(let i=0;i<u.length;i++){
            u[i]=(xyz[i*3]-dx*xyz[i*3+1]-x0)*nx;
            v[i]=(xyz[i*3+2]-dz*xyz[i*3+1]-z0)*nz;
          }
          for(let i=0;i<faces.length;i+=3){
            let a=faces[i],b=faces[i+1],c=faces[i+2];
            if(v[a]>v[b])[a,b]=[b,a];if(v[b]>v[c])[b,c]=[c,b];if(v[a]>v[b])[a,b]=[b,a];
            if(v[c]-v[a]<.00001)continue;
            const slope=(u[c]-u[a])/(v[c]-v[a]);
            const top=Math.max(0,Math.ceil(v[a]-.5)),bottom=Math.min(h,Math.ceil(v[c]-.5));
            for(let y=top;y<bottom;y++){
              const left=u[a]+(y+.5-v[a])*slope;
              const start=y+.5<v[b]?a:b,end=start===a?b:c;
              const right=u[start]+(u[end]-u[start])*(y+.5-v[start])/(v[end]-v[start] || 1);
              const x=Math.max(0,Math.ceil(Math.min(left,right)-.5)),last=Math.min(w,Math.ceil(Math.max(left,right)-.5));
              if(last>x)mask.fill(1,y*w+x,y*w+last);
            }
          }
          for(let i=0;i<counts.length;i++)counts[i]+=mask[i];
        }
        const image=ctx.createImageData(w,h);
        for(let i=0;i<counts.length;i++){
          const value=Math.round(255*(counts[i]/samples)**1.30),j=i*4;
          image.data[j]=image.data[j+1]=image.data[j+2]=value;image.data[j+3]=255;
        }
        if(pose===0)for(const wheel of model.userData.wheels.filter(wheel=>!wheel.lod)){
          // At rest, each tyre patch is directly under its bearing in model space.
          const hub=wheel.pivot.position,ix=Math.floor((hub.x-x0)*nx),iz=Math.floor((hub.z-z0)*nz);
          if(counts[iz*w+ix]<samples*.80)throw Error("Shadow lost tyre contact: "+spec.id);
        }
        ctx.putImageData(image,(slot%cols)*w,Math.floor(slot/cols)*h);
        slots.push(slot++);
      }
      const round=x=>Math.round(x*100000)/100000;
      frames[spec.id]={slots,box:[round((x0+x1)/2),round((z0+z1)/2),round(x1-x0),round(z1-z0)]};
      disposeVehicle(model);
      await new Promise(r=>setTimeout(r,10));
    }
    return {meta:{cols,rows,frames},image:sheet.toDataURL("image/webp",.96).split(",")[1]};
  });
  const directory=new URL("../src/models/",import.meta.url);
  await writeFile(new URL("contact-shadows.json",directory),JSON.stringify(result.meta)+"\n");
  await writeFile(new URL("contact-shadows.webp",directory),Buffer.from(result.image,"base64"));
  console.log("Baked tyre and chassis contact shadows for",Object.keys(result.meta.frames).length,"rigs. Package the results with python scripts/pack-mobile-art.py.");
} finally {await browser.close();}
