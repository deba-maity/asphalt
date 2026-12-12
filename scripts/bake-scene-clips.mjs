// Render the game's own fixed performances. The walkable floor, choice of
// partner, boarding and finish continue to use the live actors.
import {createServer} from "vite";
import {chromium} from "playwright";
import {spawn,execFileSync} from "node:child_process";
import {once} from "node:events";
const ff=execFileSync("python",["-c","import imageio_ffmpeg;print(imageio_ffmpeg.get_ffmpeg_exe())"],{windowsHide:true,encoding:"utf8"}).trim();
const root="src/cinematic";
const [scene="bank",...chosen]=process.argv.slice(2);
if(!["bank","pub"].includes(scene))throw Error("Choose bank or pub");
const layouts=chosen.length?chosen:["wide","portrait"];
if(layouts.some(layout=>!["wide","portrait"].includes(layout)))throw Error("Choose wide or portrait");
const server=await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,hmr:false,watch:null}});await server.listen();
const graphics=process.platform==="win32"?["--use-angle=d3d11"]:["--use-angle=swiftshader","--enable-unsafe-swiftshader"];
const browser=await chromium.launch({headless:true,args:graphics});
try{
 for(const layout of layouts){
  const [width,height]=layout==="portrait"?[720,1280]:[1280,720];
  const page=await browser.newPage({viewport:{width,height}});const fps=60,seconds=scene==="bank"?10.5:5.8,limit=Math.round(seconds*fps);
  page.on("pageerror",e=>console.error(e.message));await page.route("**/scene-capture",r=>r.fulfill({contentType:"text/html",body:"<canvas></canvas>"}));
  await page.goto(server.resolvedUrls.local[0]+"scene-capture");
  await page.evaluate(async({width,height,scene})=>{
    const canvas=document.querySelector("canvas");
    const image=()=>canvas.toDataURL("image/jpeg",.982).split(",")[1];
    if(scene==="pub"){
      const {vehicles}=await import("/src/data.js"),{streetSequence}=await import("/src/street-sequence.js");
      const {createStreetFilm}=await import("/src/street-film-stage.js");
      const {passengerById}=await import("/src/street-meet.js");
      // Use the fixed establishing cameras. The unaccompanied player's
      // interactive tracking camera can see the vehicle parked outside.
      const person=passengerById("mira"),spec=vehicles.find(v=>v.id==="street-sedan"),sequence=streetSequence(person);
      const meet=await createStreetFilm(canvas,{spec,color:spec.color,person,capture:true,opening:true});
      meet.resize(width,height);
      while(!meet.prepareOpening(false))await new Promise(requestAnimationFrame);
      // All four inserts look into the pub, away from the chosen ride.
      window.captureFrame=t=>{meet.draw("pub-intro",1.13+t,sequence);return image();};
      return;
    }
    const T=await import("/node_modules/three/build/three.module.js");
    const {takeBankOpening}=await import("/src/bank-opening.js");
    const crew=takeBankOpening(),bank=await crew.interior;
    const renderer=new T.WebGLRenderer({canvas,antialias:true,preserveDrawingBuffer:true});
    renderer.setPixelRatio(1);renderer.setSize(width,height,false);renderer.outputColorSpace=T.SRGBColorSpace;
    renderer.toneMapping=T.ACESFilmicToneMapping;
    const game={renderer,lowPower:false,reducedMotion:false,running:false};
    while(!bank.openingReady(game,crew))await new Promise(requestAnimationFrame);
    window.captureFrame=t=>{bank.render(game,crew,t);return image();};
  },{width,height,scene});
  const mix=scene==="bank"?["-i","src/cinematic/bank-run-mix.mp3"]:[];
  const sound=scene==="bank"?["-c:a","aac","-b:a","128k"]:["-an"];
  const output=(scene==="bank"?"meridian-bank":"mercer-dance")+(layout==="portrait"?"-portrait":"")+".mp4";
  const args=["-hide_banner","-loglevel","error","-y","-f","image2pipe","-framerate",String(fps),"-c:v","mjpeg","-i","pipe:0",
   ...mix,"-t",String(seconds),"-c:v","libx264","-threads","3","-preset","fast","-crf","19",
   "-pix_fmt","yuv420p","-g","60","-movflags","+faststart",...sound,root+"/"+output];
  const enc=spawn(ff,args,{windowsHide:true,stdio:["pipe","ignore","inherit"]});const completion=once(enc,"exit");
  for(let i=0;i<limit;i+=5){
    const frames=await page.evaluate(({i,limit,fps})=>Array.from({length:Math.min(5,limit-i)},(_,k)=>window.captureFrame((i+k)/fps)),{i,limit,fps});
    for(const frame of frames)if(!enc.stdin.write(Buffer.from(frame,"base64")))await once(enc.stdin,"drain");
  }
  enc.stdin.end();const [code]=await completion;if(code)throw Error("Encoder exited "+code);
  await page.close();console.log(layout,width,height,fps,limit);
 }
}finally{await browser.close();await server.close();}
