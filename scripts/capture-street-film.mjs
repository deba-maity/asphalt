// Build the default race-night films and the reduced-motion edit from the playable stage.
import {chromium} from "playwright";
import {createServer} from "vite";
import {spawn} from "node:child_process";
import {once} from "node:events";
import {writeFile} from "node:fs/promises";

const ffmpeg=process.argv[2]||"ffmpeg",which=process.argv[3]||"all";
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
    const stage=await createStreetFilm(canvas,{spec,color:spec.color,person:passengerById("mira"),capture:true});
    stage.resize(1280,720);
    window.filmFrame=(kind,t,imageType)=>{
      stage.draw(kind,t);return canvas.toDataURL("image/"+imageType,imageType==="webp"?.82:.94).split(",")[1];
    };
    return filmLength;
  });
  for(const [kind,times] of [["party",[1.6,4.63,6.12,11.12]],["finish",[1.58,4.91,8.49,11.36,15.48,20.42]]]){
    if(which!=="all" && which!==kind && which!=="stills")continue;
    const frame=async(t,type)=>Buffer.from(await page.evaluate(([k,t,f])=>window.filmFrame(k,t,f),[kind,t,type]),"base64");
    for(const [i,t] of times.entries()){
      const name=i?"street-still-"+kind+"-"+i:"street-"+kind+"-poster";
      await writeFile("src/cinematic/"+name+".webp",await frame(t,"webp"));
    }
    if(which==="stills")continue;
    const cues=kind==="party"?[["party-call",7160]]:[["crowd-arrival",7420],["mira-hotel",10190],["hotel-driver",13310]];
    const voiceInputs=cues.flatMap(([name])=>["-i","src/cinematic/voices/"+name+".mp3"]);
    const tracks=cues.map(([,ms],i)=>`[${i+2}:a]adelay=${ms}:all=1[v${i}]`).join(";");
    const voices=cues.map((_,i)=>`[v${i}]`).join("");
    const mix=`[1:a]volume=.76[music];${tracks};[music]${voices}amix=inputs=${cues.length+1}:duration=first:normalize=0[a]`;
    encoder=spawn(ffmpeg,["-loglevel","error","-y","-f","image2pipe","-framerate","24","-vcodec","mjpeg","-i","pipe:0",
      "-i","src/cinematic/street-"+kind+"-mix.mp3",...voiceInputs,"-filter_complex",mix,"-map","0:v","-map","[a]",
      "-c:v","libx264","-preset","fast","-crf","21","-pix_fmt","yuv420p","-c:a","aac","-b:a","96k","-movflags","+faststart","src/cinematic/street-"+kind+".mp4"],
      {windowsHide:true,stdio:["pipe","inherit","inherit"]});
    const ended=once(encoder,"close");
    for(let i=0;i<Math.round(lengths[kind]*24);i++){
      if(!encoder.stdin.write(await frame(i/24,"jpeg")))await once(encoder.stdin,"drain");
    }
    encoder.stdin.end();if((await ended)[0])throw Error(kind+" encoder failed");encoder=null;
    if(kind==="party"){
      const home=spawn(ffmpeg,["-loglevel","error","-y","-i","src/cinematic/street-party.mp4","-t","6.9","-vf","scale=800:450,fps=20","-an",
        "-c:v","libx264","-crf","27","-preset","fast","-movflags","+faststart","src/cinematic/street-attract.mp4"],{windowsHide:true,stdio:"inherit"});
      if((await once(home,"close"))[0])throw Error("Home-screen loop failed");
      const webm=spawn(ffmpeg,["-loglevel","error","-y","-i","src/cinematic/street-attract.mp4","-an","-c:v","libvpx-vp9",
        "-cpu-used","5","-crf","36","-b:v","0","-threads","2","src/cinematic/street-attract.webm"],{windowsHide:true,stdio:"inherit"});
      if((await once(webm,"close"))[0])throw Error("WebM home-screen loop failed");
    }
    console.log(kind+" exported");
  }
}finally{if(encoder && encoder.exitCode===null)encoder.kill();await browser?.close();await server.close();}
