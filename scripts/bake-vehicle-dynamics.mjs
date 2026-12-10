// Build rest-pose contact outlines and motion exposure from the actual rigs.
// Run with the development server URL. The game uses the baked samples directly.
import {writeFile} from "node:fs/promises";
import {chromium} from "playwright";
const base=process.argv[2] || "http://127.0.0.1:5173/";
const browser=await chromium.launch({headless:true,args:[
  ...(process.platform==="win32"?["--use-angle=d3d11"]:[]),"--num-raster-threads=1","--renderer-process-limit=1",
]});
try{
  const page=await browser.newPage({viewport:{width:160,height:160}});
  const url=new URL("rig-bake",base).href;
  await page.route(url,route=>route.fulfill({contentType:"text/html",body:"<title>Wheel and contact studio</title>"}));
  await page.goto(url);
  const result=await page.evaluate(async()=>{
    const THREE=await import("/node_modules/three/build/three.module.js");
    const {vehicles}=await import("/src/data.js"),{modelFootprint}=await import("/src/contact.js");
    const {createVehicle,loadVehicleDetail,disposeVehicle}=await import("/src/vehicle.js");
    const resol=144,width=72,renderer=new THREE.WebGLRenderer({alpha:true,preserveDrawingBuffer:true,antialias:true});
    renderer.setSize(resol,resol,false);renderer.setClearColor(0,0);
    const scene=new THREE.Scene(),camera=new THREE.OrthographicCamera(-1,1,1,-1,.01,10);
    const surface=document.createElement("canvas");surface.width=surface.height=resol;
    const ctx=surface.getContext("2d",{willReadFrequently:true});
    const vertex=new THREE.Vector3(),hulls={},axles={},rows=[],timings={};
    const round=n=>Math.round(n*100000)/100000;
    function sideProfile(wheel,side){
      const object=wheel.spin.clone(true);scene.add(object);object.updateMatrixWorld(true);
      const colors=new Map(),rims=[],depths=[];
      object.traverse(node=>{
        if(!node.isMesh)return;
        const mat=node.material;
        if(!colors.has(mat)){
          const flat=new THREE.MeshBasicMaterial({color:mat.color,map:mat.map,vertexColors:mat.vertexColors,side:mat.side,
            transparent:mat.transparent,opacity:mat.opacity,alphaTest:mat.alphaTest});
          colors.set(mat,flat);
        }
        node.material=colors.get(mat);
        const pos=node.geometry.getAttribute("position"),tints=node.geometry.getAttribute("color");
        if(/tyre|rubber|tread|tire/i.test(mat.name))return;
        for(let i=0;i<pos.count;i++){
          if(tints && Math.max(tints.getX(i),tints.getY(i),tints.getZ(i))<.045)continue;
          vertex.fromBufferAttribute(pos,i).applyMatrix4(node.matrixWorld);
          const r=Math.hypot(vertex.y,vertex.z),out=vertex.x*side;
          if(r<wheel.radius*.30 || r>wheel.radius*.91 || out<0)continue;
          rims.push(r);depths.push(out);
        }
      });
      const quantile=(list,q,fallback)=>list.length?list.sort((a,b)=>a-b)[Math.floor((list.length-1)*q)]:fallback;
      const radius=Math.min(wheel.radius*.86,quantile(rims,.99,wheel.radius*.73));
      const depth=side*(quantile(depths,.983,wheel.radius*.22)+.0018);
      camera.left=-radius;camera.right=radius;camera.top=radius;camera.bottom=-radius;
      camera.position.set(side*3,0,0);camera.lookAt(0,0,0);camera.updateProjectionMatrix();
      renderer.render(scene,camera);ctx.clearRect(0,0,resol,resol);ctx.drawImage(renderer.domElement,0,0);
      const pixels=ctx.getImageData(0,0,resol,resol).data,strip=new Uint8ClampedArray(width*4);
      const linear=v=>v<.04045?v/12.92:((v+.055)/1.055)**2.4;
      const srgb=v=>v<.0031308?v*12.92:1.055*v**(1/2.4)-.055;
      for(let j=0;j<width;j++){
        const u=j/(width-1),dist=u*(resol/2-1),sum=[0,0,0];let alpha=0;
        for(let k=0;k<180;k++){
          const a=k*Math.PI/90;
          const x=Math.floor(resol*.5+dist*Math.cos(a)),y=Math.floor(resol*.5+dist*Math.sin(a));
          const at=(y*resol+x)*4,weight=pixels[at+3]/255;
          alpha+=weight;
          for(let c=0;c<3;c++)sum[c]+=linear(pixels[at+c]/255)*weight;
        }
        if(alpha)for(let c=0;c<3;c++)strip[j*4+c]=Math.round(255*srgb(sum[c]/alpha));
        const fade=THREE.MathUtils.smoothstep(u,.08,.24)*(1-THREE.MathUtils.smoothstep(u,.89,1));
        strip[j*4+3]=Math.round(255*fade*alpha/180);
      }
      object.removeFromParent();for(const mat of colors.values())mat.dispose();
      const slot=rows.push(strip)-1;return [slot,round(radius),round(depth)];
    }
    const patrol={...vehicles[1],id:"patrol",asset:"police-car",profile:"muscle",name:"Meridian Patrol"};
    for(const spec of [...vehicles,patrol]){
      await loadVehicleDetail(spec);
      const model=createVehicle(spec,spec.color,spec===patrol);
      if(!model.userData.asset)throw Error("Detail did not load: "+spec.id);
      const started=performance.now(),footprint=modelFootprint(model.userData.roadRig,model.userData.roadRig);
      timings[spec.id]=round(performance.now()-started);
      hulls[spec.id]={asset:spec.asset,profile:spec.profile,points:footprint.points.map(p=>[round(p.x),round(p.z)]),bottom:round(footprint.bottom),top:round(footprint.top)};
      if(!axles[spec.asset]){
        const near=model.userData.wheels.filter(w=>!w.lod);
        const profiles=[];
        for(const front of [true,false])for(const side of [-1,1]){
          const wheel=near.find(w=>w.front===front && (spec.kind==="bike" || Math.sign(w.pivot.position.x)===side));
          if(!wheel)throw Error("Missing axle: "+spec.asset+" "+front+" "+side);
          profiles.push(sideProfile(wheel,side));
        }
        axles[spec.asset]=profiles;
      }
      disposeVehicle(model);await new Promise(r=>setTimeout(r,55));
    }
    const atlas=document.createElement("canvas");atlas.width=width;atlas.height=rows.length*2;
    const context=atlas.getContext("2d"),data=context.createImageData(atlas.width,atlas.height);
    rows.forEach((row,i)=>{data.data.set(row,i*width*8);data.data.set(row,i*width*8+width*4);});
    context.putImageData(data,0,0);renderer.dispose();
    return {hulls,axles,rows:rows.length,image:atlas.toDataURL("image/png").split(",")[1],timings};
  });
  const destination=file=>new URL("../src/models/"+file,import.meta.url);
  await writeFile(destination("vehicle-dynamics.json"),JSON.stringify({hulls:result.hulls,axles:result.axles,rows:result.rows})+"\n");
  await writeFile(destination("wheel-exposure.png"),Buffer.from(result.image,"base64"));
  console.log(result.rows+" wheel profiles; rest outlines in milliseconds",result.timings);
}finally{await browser.close();}
