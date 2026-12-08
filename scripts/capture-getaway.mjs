// Capture original animated performances with the offscreen renderer. No desktop game window.
import {chromium} from "playwright";
import {createServer} from "vite";
import {spawn} from "node:child_process";
import {once} from "node:events";
import {mkdir,writeFile} from "node:fs/promises";

const ffmpeg=process.argv[2] || "ffmpeg",only=process.argv[3] || "all";
if(!["all","proof","walk","pickup"].includes(only))throw Error("Use scripts/edit-opening-films.py bank for the bank film.");
const out="artifacts/getaway";await mkdir(out,{recursive:true});
const server=await createServer({logLevel:"error",server:{port:0,host:"127.0.0.1",watch:null,hmr:false}});
let browser,encoder;
try{
  await server.listen();browser=await chromium.launch({headless:true,channel:process.env.TEST_BROWSER_CHANNEL || undefined,
    args:process.env.TEST_BROWSER_CHANNEL==="msedge"?["--use-angle=d3d11"]:["--use-angle=swiftshader","--enable-unsafe-swiftshader"]});
  const page=await browser.newPage();
  page.on("pageerror",e=>console.error("Film set:",e.message));
  page.on("console",m=>{if(m.type()==="error")console.error(m.text());});
  await page.goto(server.resolvedUrls.local[0]+"scripts/getaway-stage.html"+(["all","proof","walk"].includes(only)?"?walk":""));
  await page.waitForFunction(()=>window.movieFrame,null,{timeout:90000});
  for(const [name,duration,stills] of [["pickup",9,[.5,2.20,3.8,5.75,8.65]]]){
    if(!["all","proof",name].includes(only))continue;
    for(const [i,t] of stills.entries()){
      const frame=await page.evaluate(([n,t])=>window.movieFrame(n,t),[name,t]);
      await writeFile(out+"/"+name+"-"+i+".jpg",Buffer.from(frame,"base64"));
    }
    if(only==="proof")continue;
    encoder=spawn(ffmpeg,["-hide_banner","-loglevel","error","-y","-threads","1","-f","image2pipe","-framerate","24","-vcodec","mjpeg","-i","pipe:0","-filter_threads","1","-an","-c:v","libx264","-crf","19","-preset","fast","-threads","1","-pix_fmt","yuv420p",out+"/"+name+".mp4"],{windowsHide:true,stdio:["pipe","inherit","inherit"]});
    const ended=once(encoder,"close");
    for(let i=0;i<Math.round(duration*24);i++){
      const frame=await page.evaluate(([n,t])=>window.movieFrame(n,t),[name,i/24]);
      if(!encoder.stdin.write(Buffer.from(frame,"base64")))await once(encoder.stdin,"drain");
    }
    encoder.stdin.end();if((await ended)[0])throw Error(name+" master failed");encoder=null;
  }
  if(["all","proof","walk"].includes(only)){
    for(const [name,close] of [["player-on-foot",false],["driver-close",true]]){
      const atlas=await page.evaluate(close=>window.walkingAtlas(close),close);
      await writeFile("src/cinematic/"+name+".webp",Buffer.from(atlas,"base64"));
    }
  }
}finally{if(encoder && encoder.exitCode===null)encoder.kill();await browser?.close();await server.close();}
