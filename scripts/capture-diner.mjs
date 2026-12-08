// With the development server running, pass its origin and a local FFmpeg binary.
import { chromium } from "playwright";
import { spawn } from "node:child_process";
import { once } from "node:events";
import { mkdtemp, mkdir, writeFile, rm, rmdir } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";

const [origin,ffmpeg]=process.argv.slice(2);
if(!origin || !ffmpeg)throw Error("Pass the local game URL and FFmpeg path.");
const fps=24, duration=7.5, rate=24000, count=duration*rate;
// Original street ambience, shoe impacts, the door bell and the cup settling in its saucer.
const wav=Buffer.alloc(44+count*2);
wav.write("RIFF");wav.writeUInt32LE(wav.length-8,4);wav.write("WAVEfmt ",8);wav.writeUInt32LE(16,16);
wav.writeUInt16LE(1,20);wav.writeUInt16LE(1,22);wav.writeUInt32LE(rate,24);wav.writeUInt32LE(rate*2,28);
wav.writeUInt16LE(2,32);wav.writeUInt16LE(16,34);wav.write("data",36);wav.writeUInt32LE(count*2,40);
let seed=24537,low=0,last=0;
for(let i=0;i<count;i++){
  const t=i/rate;seed=(Math.imul(seed,1664525)+1013904223)>>>0;const noise=seed/2147483648-1;
  low+=.043*(noise-low);last+=.38*(noise-last);let value=.10*low+.018*last;
  for(const offset of [0,.21]){
    const age=(t+offset)%.48;
    if(t<4.25)value+=Math.exp(-age*52)*(.049*noise+.084*Math.sin(2*Math.PI*78*age))*(1-.12*t);
  }
  for(const [start,hz,amp] of [[3.91,1165,.055],[4.04,1548,.038],[5.31,2180,.051],[5.345,2814,.018]]){
    if(t>start)value+=amp*Math.exp(-(t-start)*7.4)*Math.sin(2*Math.PI*hz*(t-start));
  }
  wav.writeInt16LE(Math.round(32767*Math.max(-.95,Math.min(.95,value))*Math.min(1,t*6,(duration-t)*3)),44+i*2);
}
const tmp=await mkdtemp(join(tmpdir(),"race-diner-")),sound=join(tmp,"ambience.wav");
await writeFile(sound,wav);
const out=fileURLToPath(new URL("../src/cinematic/after-yard/",import.meta.url));await mkdir(out,{recursive:true});
const browser=await chromium.launch({headless:true,executablePath:process.env.PLAYWRIGHT_CHROMIUM_EXECUTABLE,
  args:["--use-angle=swiftshader","--enable-unsafe-swiftshader"]});
try{
  const page=await browser.newPage();
  await page.route("**/scripts/diner-take.html",route=>route.fulfill({contentType:"text/html",body:"<!doctype html><body></body>"}));
  await page.goto(new URL("scripts/diner-take.html",origin).href);
  await page.evaluate(async()=>{window.take=await(await import("/scripts/diner-stage.js")).dinerStage();});
  for(const person of ["mira","vega","hana","sable","jules","noor"]){
    await page.evaluate(id=>window.take.cast(id),person);
    const proc=spawn(ffmpeg,["-v","error","-y","-f","image2pipe","-framerate",String(fps),"-i","pipe:0","-i",sound,
      "-c:v","libx264","-pix_fmt","yuv420p","-crf","21","-preset","fast","-threads","2","-c:a","aac","-b:a","56k",
      "-movflags","+faststart","-shortest",join(out,person+".mp4")],{stdio:["pipe","ignore","inherit"],windowsHide:true});
    const exit=once(proc,"close");
    try {
      for(let i=0;i<duration*fps;i++){
        const jpg=await page.evaluate(t=>window.take.frame(t),i/fps);
        if(!proc.stdin.write(Buffer.from(jpg,"base64")))await once(proc.stdin,"drain");
      }
    } finally {proc.stdin.end();}
    const [code]=await exit;if(code)throw Error("Video encoder exited "+code);
    console.log(person,"diner film complete");
  }
}finally{await browser.close();await rm(sound);await rmdir(tmp);}
