// Capture the hotel finish from the game.
import {chromium} from "playwright";
import {createServer} from "vite";
import {spawn} from "node:child_process";
import {once} from "node:events";
import {writeFile} from "node:fs/promises";

const ffmpeg=process.argv[2]||"ffmpeg",which=process.argv[3]||"all";
if(!["all","stills","finish"].includes(which))throw Error("Expected finish or stills.");
const server=await createServer({logLevel:"error",server:{port:0,host:"127.0.0.1",watch:null,hmr:false}});
let browser,encoder;
try{
  await server.listen();
  browser=await chromium.launch({headless:true,channel:process.env.TEST_BROWSER_CHANNEL||undefined,
    args:process.env.TEST_BROWSER_CHANNEL==="msedge"?["--use-angle=d3d11"]:["--use-angle=swiftshader","--enable-unsafe-swiftshader"]});
  const page=await browser.newPage();
  await page.route("**/film-camera",r=>r.fulfill({contentType:"text/html",body:'<!doctype html><link rel="icon" href="data:,"><canvas></canvas>'}));
  await page.goto(server.resolvedUrls.local[0]+"film-camera");
  const lengths=await page.evaluate(async()=>{
    const [{createStreetFilm,filmLength},{vehicles},{passengerById}]=await Promise.all([import("/src/street-film-stage.js"),import("/src/data.js"),import("/src/street-meet.js")]);
    const spec=vehicles.find(v=>v.id==="city-hatch"),canvas=document.querySelector("canvas");
    const stage=await createStreetFilm(canvas,{spec,color:spec.color,person:passengerById("mira"),won:true,capture:true});
    stage.resize(1280,720);
    window.filmFrame=(kind,t,imageType)=>{
      stage.draw(kind,t);return canvas.toDataURL("image/"+imageType,imageType==="webp"?.82:.94).split(",")[1];
    };
    return filmLength;
  });
  for(const [kind,times] of [["finish",[1.58,4.91,8.49,11.36,15.48,20.42]]]){
    if(which!=="all" && which!==kind && which!=="stills")continue;
    const frame=async(t,type)=>Buffer.from(await page.evaluate(([k,t,f])=>window.filmFrame(k,t,f),[kind,t,type]),"base64");
    for(const [i,t] of times.entries()){
      const name=i?"street-still-"+kind+"-"+i:"street-"+kind+"-poster";
      await writeFile("src/cinematic/"+name+".webp",await frame(t,"webp"));
    }
    if(which==="stills")continue;
    const cues=[
      ["voices/crowd-winner",7420,.84],["voices/mira-victory",10240,.84],
      ["victory-kiss",12630,.84],["voices/driver-walk",16340,.84],
    ];
    const voiceInputs=cues.flatMap(([name])=>["-i","src/cinematic/"+name+".mp3"]);
    const tracks=cues.map(([,ms,gain],i)=>`[${i+2}:a]volume=${gain},adelay=${ms}:all=1[v${i}]`).join(";");
    const voices=cues.map((_,i)=>`[v${i}]`).join("");
    const bed="volume='if(between(t,12.18,15.64),0.095,if(between(t,10.24,12.70)+between(t,16.34,18.05),0.13,if(between(t,7.42,9.32),0.22,0.51)))':eval=frame";
    const mix=`[1:a]${bed}[music];${tracks};[music]${voices}amix=inputs=${cues.length+1}:duration=first:normalize=0[a]`;
    encoder=spawn(ffmpeg,["-loglevel","error","-y","-f","image2pipe","-framerate","24","-vcodec","mjpeg","-i","pipe:0",
      "-i","src/cinematic/street-"+kind+"-mix.mp3",...voiceInputs,"-filter_complex",mix,"-map","0:v","-map","[a]",
      "-c:v","libx264","-preset","fast","-crf","21","-pix_fmt","yuv420p","-c:a","aac","-b:a","96k","-movflags","+faststart","src/cinematic/street-"+kind+".mp4"],
      {windowsHide:true,stdio:["pipe","inherit","inherit"]});
    const ended=once(encoder,"close");
    for(let i=0;i<Math.round(lengths[kind]*24);i++){
      if(!encoder.stdin.write(await frame(i/24,"jpeg")))await once(encoder.stdin,"drain");
    }
    encoder.stdin.end();if((await ended)[0])throw Error(kind+" encoder failed");encoder=null;
    console.log(kind+" exported");
  }
}finally{if(encoder && encoder.exitCode===null)encoder.kill();await browser?.close();await server.close();}
