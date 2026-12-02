// Photograph the moving grid outside the garage. The game only receives the
// encoded movie, so there is no reflection, shadow or character cost on phones.
import {chromium} from "playwright";
import {createServer} from "vite";
import {spawn} from "node:child_process";
import {once} from "node:events";
import {mkdir} from "node:fs/promises";

const ffmpeg=process.argv[2] || "ffmpeg",output=process.argv[3] || "artifacts/meet-roll-in.mp4";
await mkdir("artifacts",{recursive:true});
const server=await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,hmr:false,watch:null}});
let browser,encoder;
try{
  await server.listen();browser=await chromium.launch({headless:true,args:["--num-raster-threads=1"]});
  const page=await browser.newPage({viewport:{width:1120,height:630}});
  await page.goto(server.resolvedUrls.local[0]+"scripts/meet-roll-in.html");
  await page.waitForFunction(()=>window.arrivalShot,null,{timeout:90000});
  encoder=spawn(ffmpeg,["-hide_banner","-loglevel","error","-y","-threads","1","-f","image2pipe","-framerate","25","-vcodec","mjpeg","-i","pipe:0",
    "-filter_threads","1","-pix_fmt","yuv420p","-c:v","libx264","-preset","medium","-crf","18","-threads","1",output],{stdio:["pipe","inherit","inherit"],windowsHide:true});
  const finished=once(encoder,"close");
  for(let i=0;i<75;i++){
    const jpg=await page.evaluate(i=>window.arrivalShot(i/25),i);
    if(!encoder.stdin.write(Buffer.from(jpg,"base64")))await once(encoder.stdin,"drain");
  }
  encoder.stdin.end();if((await finished)[0]!==0)throw Error("Roll-in encoder failed");
}finally{if(encoder && encoder.exitCode===null)encoder.kill();await browser?.close();await server.close();}
