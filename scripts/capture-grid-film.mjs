// Start the dev server first. Run python scripts/grid-sound.py grid.wav,
// then node scripts/capture-grid-film.mjs <dev URL> <ffmpeg> <wav> <output.mp4>.
import { spawn } from "node:child_process";
import { once } from "node:events";
import { chromium } from "playwright";
const [base,encoder,wav,output,webm]=process.argv.slice(2);
if(!output) throw Error("Pass dev URL, ffmpeg executable, soundtrack WAV and output MP4.");
const browser=await chromium.launch({headless:true,args:[...(process.platform==="win32"?["--use-angle=d3d11"]:[]),"--num-raster-threads=1","--renderer-process-limit=1"]});
let ffmpeg;
try{
  const page=await browser.newPage({viewport:{width:960,height:540}});
  page.on("pageerror",error=>console.error(error.message));
  await page.goto(new URL("scripts/grid-film.html",base).href);
  await page.waitForFunction(()=>window.gridFilm,null,{timeout:60000});
  const duration=await page.evaluate(()=>gridFilm.duration);
  ffmpeg=spawn(encoder,["-hide_banner","-loglevel","error","-threads","1","-f","image2pipe","-framerate","25","-vcodec","mjpeg","-i","pipe:0","-i",wav,
    "-vf","scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p",
    "-c:v","libx264","-preset","medium","-crf","23","-color_range","tv","-colorspace","bt709","-color_primaries","bt709","-color_trc","bt709","-threads","1","-c:a","aac","-b:a","96k","-movflags","+faststart","-shortest","-y",output],
    {stdio:["pipe","inherit","inherit"],windowsHide:true});
  const finished=once(ffmpeg,"close");finished.catch(()=>{});
  for(let i=0;i<Math.round(duration*25);i++){
    const jpeg=await page.evaluate(t=>{gridFilm.frame(t);return document.querySelector("#output").toDataURL("image/jpeg",.95).split(",")[1];},i/25);
    if(!ffmpeg.stdin.write(Buffer.from(jpeg,"base64"))) await once(ffmpeg.stdin,"drain");
    await page.waitForTimeout(90);
  }
  ffmpeg.stdin.end();
  const [status]=await finished;if(status!==0)throw Error("ffmpeg exited with "+status);
  if(webm){
    const alternate=spawn(encoder,["-hide_banner","-loglevel","error","-threads","1","-i",output,
      "-c:v","libvpx-vp9","-crf","34","-b:v","0","-cpu-used","4","-threads","1",
      "-c:a","libopus","-b:a","80k","-y",webm],{stdio:"inherit",windowsHide:true});
    const [code]=await once(alternate,"close");if(code!==0)throw Error("WebM encode failed: "+code);
  }
}finally{
  if(ffmpeg && ffmpeg.exitCode===null) ffmpeg.kill();
  await browser.close();
}
