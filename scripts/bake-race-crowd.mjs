// Render original crowd performances from the game's actors. Run against a local Vite dev server.
import {chromium} from "playwright";
import {mkdir,writeFile} from "node:fs/promises";

const base=process.env.TEST_BASE_URL||"http://127.0.0.1:5188";
const browser=await chromium.launch({headless:true,args:["--use-angle=d3d11"]});
try{
  const page=await browser.newPage();
  await page.route("**/crowd-studio",r=>r.fulfill({contentType:"text/html",body:"<canvas></canvas>"}));
  await page.goto(base+"/crowd-studio");
  await page.evaluate(async()=>{
    const {getawayPerformer}=await import("/src/getaway-cast.js");
    const THREE=await import("/node_modules/three/build/three.module.js");
    const canvas=document.querySelector("canvas"),r=new THREE.WebGLRenderer({canvas,alpha:true,antialias:true,preserveDrawingBuffer:true});
    const tileW=68,tileH=108,frames=12;
    r.setPixelRatio(1);r.setSize(tileW*frames,tileH*16,false);r.setClearColor(0,0);r.setScissorTest(true);r.outputColorSpace=THREE.SRGBColorSpace;
    const scene=new THREE.Scene(),cam=new THREE.OrthographicCamera(-.77,.77,1.22,-1.22,.1,12);
    scene.add(new THREE.HemisphereLight(0xffe8d1,0xb0acb6,1.58));
    for(const [x,z,color,energy] of [[-3.4,4,0xffddbc,1.75],[2,-3,0xb1cffe,1.45]]){const light=new THREE.DirectionalLight(color,energy);light.position.set(x,4,z);scene.add(light);}
    const point=new THREE.Vector3();
    window.bake=async(role,style)=>{
      const actor=await getawayPerformer(role);scene.add(actor.root);
      for(let mode=0;mode<2;mode++)for(let i=0;i<frames;i++){
        const phase=i/frames*Math.PI*2,wave=Math.sin(phase),pulse=.5-.5*Math.cos(phase);
        actor.pose(i/frames+style*.53,0,0,{dance:0,look:.12*Math.sin(phase),nod:.068*wave,cheer:mode?.26:0});
        for(const [side,sign] of [["L",1],["R",-1]]){
          let x=sign*.26,y=.86+sign*.048*wave,z=.18;
          if(mode){
            if(style%3===0){x=sign*(.052+.14*pulse);y=1.41+.045*wave;z=.33;}
            else if(style%3===1){x=sign*(.38+.13*wave);y=1.73+.19*pulse+(sign<0?.045:0);z=.13+.07*wave;}
            else if(side==="R"){x=-.26-.15*wave;y=1.72+.17*pulse;z=.29;}
            else{x=.20;y=1.17+.07*wave;z=.24;}
          }else if((style+Number(side==="R"))%3===0){x=sign*.14;y=1.17+.02*wave;z=.27;}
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
      const data=canvas.toDataURL("image/webp",.91).split(",")[1];actor.dispose();return data;
    };
  });
  const target=new URL("../src/cinematic/sideline/",import.meta.url);await mkdir(target,{recursive:true});
  for(const [i,role] of ["driver","hana","courier","vega","jules","lookout"].entries()){
    const image=await page.evaluate(([role,style])=>window.bake(role,style),[role,i]);
    await writeFile(new URL(role+".webp",target),Buffer.from(image,"base64"));console.log(role,Math.round(image.length*.75));
  }
}finally{await browser.close();}
