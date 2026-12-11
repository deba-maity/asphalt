// Photograph original street performances from eight bearings in a windowless browser.
import {chromium} from "playwright";
import {createServer} from "vite";
import {mkdir,writeFile} from "node:fs/promises";

const server=await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,hmr:false,watch:null}});
await server.listen();
const base=server.resolvedUrls.local[0];
const browser=await chromium.launch({headless:true,args:["--use-angle=d3d11"]});
try{
  const page=await browser.newPage();
  await page.route("**/crowd-studio",r=>r.fulfill({contentType:"text/html",body:"<canvas></canvas>"}));
  await page.goto(new URL("crowd-studio",base).href);
  await page.evaluate(async()=>{
    const {getawayPerformer}=await import("/src/getaway-cast.js");
    const THREE=await import("/node_modules/three/build/three.module.js");
    const canvas=document.querySelector("canvas"),r=new THREE.WebGLRenderer({canvas,alpha:true,antialias:true,preserveDrawingBuffer:true});
    const {loadStreetPerformances}=await import("/src/dance-duet.js");
    const {talk}=await loadStreetPerformances(true);
    const take=new Float32Array(40),tileW=72,tileH=116,frames=16;
    const sheet=document.createElement("canvas");sheet.width=tileW*frames;sheet.height=tileH*16;
    const photograph=sheet.getContext("2d");photograph.imageSmoothingQuality="high";
    r.setPixelRatio(2);r.setSize(tileW*frames,tileH*16,false);r.setClearColor(0,0);r.setScissorTest(true);r.outputColorSpace=THREE.SRGBColorSpace;
    const scene=new THREE.Scene(),cam=new THREE.OrthographicCamera(-.77,.77,1.22,-1.22,.1,12);
    scene.add(new THREE.HemisphereLight(0xffe8d1,0xb0acb6,1.58));
    for(const [x,z,color,energy] of [[-3.4,4,0xffddbc,1.75],[2,-3,0xb1cffe,1.45]]){const light=new THREE.DirectionalLight(color,energy);light.position.set(x,4,z);scene.add(light);}
    const point=new THREE.Vector3();
    window.bake=async(role,style)=>{
      const actor=await getawayPerformer(role,true);scene.add(actor.root);
      for(let mode=0;mode<2;mode++)for(let i=0;i<frames;i++){
        const phase=i/frames*Math.PI*2,wave=Math.sin(phase),pulse=.5-.5*Math.cos(phase);
        const weight=.5-.5*Math.cos(phase+style*.63);
        actor.pose(style*.77+weight*.98,0,0,{dance:0,look:(mode?.15:.26)*Math.sin(phase+style*.5),nod:.048*wave,cheer:mode?.21:0});
        talk(style%2,1.32+style*1.74+pulse*1.16,take);
        actor.bodyTake(take,mode?.23:.69,.0,.64);
        for(const [side,sign] of [["L",1],["R",-1]]){
          let x=sign*.26,y=.86+sign*.048*wave,z=.18;
          if(mode){
            if(style%3===0){x=sign*(.045+(side==="L"?.055:.225)*pulse);y=1.36+.041*wave+(side==="L"?.018:0);z=.34+.035*wave;}
            else if(style%3===1){x=sign*(.38+.13*wave);y=1.73+.19*pulse+(sign<0?.045:0);z=.13+.07*wave;}
            else if(side==="R"){x=-.26-.15*wave;y=1.72+.17*pulse;z=.29;}
            else{x=.20;y=1.17+.07*wave;z=.24;}
          }else if((style+Number(side==="R"))%3===0){x=sign*(.17+.035*wave);y=1.17+.045*wave;z=.24+.046*pulse;}
          else continue;
          actor.reachFor(side,actor.root.localToWorld(point.set(x,y,z)));
          actor.grasp(side,mode?(style%3===0?.13:.42):.28);
        }
        actor.speak(null,0,mode?.84:.28);
        for(let dir=0;dir<8;dir++){
          const a=dir*Math.PI/4;cam.position.set(4*Math.sin(a),1.53,4*Math.cos(a));cam.lookAt(0,1.08,0);
          const x=i*tileW,y=(15-mode*8-dir)*tileH;
          r.setViewport(x,y,tileW,tileH);r.setScissor(x,y,tileW,tileH);r.clear();r.render(scene,cam);
        }
      }
      photograph.clearRect(0,0,sheet.width,sheet.height);photograph.drawImage(canvas,0,0,sheet.width,sheet.height);
      const data=sheet.toDataURL("image/webp",.93).split(",")[1];actor.dispose();return data;
    };
  });
  const target=new URL("../src/cinematic/sideline/",import.meta.url);await mkdir(target,{recursive:true});
  for(const [i,role] of ["driver","hana","courier","vega","jules","lookout"].entries()){
    const image=await page.evaluate(([role,style])=>window.bake(role,style),[role,i]);
    await writeFile(new URL(role+".webp",target),Buffer.from(image,"base64"));console.log(role,Math.round(image.length*.75));
  }
}finally{await browser.close();await server.close();}
