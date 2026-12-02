import assert from "node:assert/strict";
import {chromium} from "playwright";
import {createServer} from "vite";

const server=await createServer({configFile:false,optimizeDeps:{entries:["index.html"]},logLevel:"error",server:{
  host:"127.0.0.1",port:0,hmr:false,watch:null,
}});
let browser;
try {
  await server.listen();
  const url=server.resolvedUrls.local[0];
  browser=await chromium.launch({headless:true});
  const page=await browser.newPage();
  const errors=[],requests=[];
  page.on("pageerror",error=>errors.push(error.message));
  page.on("request",request=>{
    const format=/grid-start\.(mp4|webm)(?:$|\?)/.exec(request.url());
    if(format)requests.push(format[1]);
  });
  await page.route("**/blank",route=>route.fulfill({contentType:"text/html",body:"<main></main>"}));
  async function start(fallback,failAll=false,chapter="flag",quality="quality") {
    await page.goto(new URL("blank",url).href);
    requests.length=0;
    await page.unroute("**/grid-start.*");
    if(fallback==="slow"){
      let delayed=false;
      await page.route("**/grid-start.*",async route=>{
        if(!delayed){delayed=true;await new Promise(resolve=>setTimeout(resolve,4600));}
        await route.continue();
      });
    }
    if(fallback==="error")await page.route("**/grid-start.*",route=>
      failAll || route.request().url().includes(".mp4")?route.abort():route.continue());
    await page.evaluate(async ({fallback,chapter,quality})=>{
      document.documentElement.dataset.quality=quality;
      const canPlay=HTMLMediaElement.prototype.canPlayType;
      HTMLMediaElement.prototype.canPlayType=function(type){
        if(type.includes("mp4") && fallback)return fallback==="error"?"probably":"";
        return canPlay.call(this,type);
      };
      const {playGridIntro}=await import("/src/grid-intro.js");
      const log=window.film={finish:0,playing:0,ended:0,src:""};
      const layer=document.querySelector("main");
      window.cancelFilm=playGridIntro(layer,false,()=>log.finish++,()=>{
        log.playing++;log.src=layer.querySelector("video").currentSrc;
      },null,chapter);
      layer.querySelector("video")?.addEventListener("ended",()=>log.ended++);
    },{fallback,chapter,quality});
  }
  async function finish() {
    try {
      await page.waitForFunction(()=>window.film.finish!==0,null,{polling:150,timeout:60000});
    } catch (error) {
      const state=await page.evaluate(()=>{
        const v=document.querySelector("video");
        return {film:window.film,hidden:document.hidden,source:v?.currentSrc,time:v?.currentTime,duration:v?.duration,
          ready:v?.readyState,paused:v?.paused,buffered:v?.buffered.length?v.buffered.end(v.buffered.length-1):0,frames:v?.getVideoPlaybackQuality?.()};
      });
      throw Error("Grid film timed out "+JSON.stringify({requests,state}),{cause:error});
    }
    const report=await page.evaluate(()=>window.film);
    assert.equal(report.finish,1);
    assert.equal(await page.locator("video").count(),0);
    return report;
  }
  for(const fallback of ["codec","error","slow"]) {
    await start(fallback);
    const report=await finish();
    assert.equal(report.ended,1,JSON.stringify({fallback,requests,report}));
    assert.equal(report.playing,1);
    assert.match(report.src,/\.webm(?:$|\?)/);
    assert.equal(requests.includes("mp4"),fallback==="error");
  }
  for (const width of [390,1280]) {
    await page.setViewportSize({width,height:720});
    await start("codec",false,"lineup");
    const response=await finish();
    assert.equal(response.ended,1);
    assert.match(response.src,width===390?/grid-lineup-portrait\.webm/:/grid-lineup\.webm/);
  }
  await page.setViewportSize({width:844,height:390});
  for (const chapter of ["flag","lineup"]) {
    await start("codec",false,chapter,"battery");
    await page.waitForFunction(()=>window.film.playing===1,null,{polling:150,timeout:60000});
    const selected=await page.locator("video").evaluate(v=>{
      const size=[v.videoWidth,v.videoHeight];v.currentTime=Math.max(0,v.duration-.4);return size;
    });
    assert.deepEqual(selected,[640,360],"Battery selects the smaller film");
    assert.match((await finish()).src,/-mobile\.webm(?:$|\?)/);
  }
  await start("error",true);
  assert.equal((await finish()).playing,0);
  // A decoder-less phone can still follow the arrival, busy meet, car and cast.
  await page.setViewportSize({width:390,height:844});
  await page.goto(new URL("blank",url).href);
  await page.evaluate(async()=>{
    HTMLMediaElement.prototype.canPlayType=()=>"";
    const {playGridIntro}=await import("/src/grid-intro.js");
    window.stillFinish=0;playGridIntro(document.querySelector("main"),false,()=>window.stillFinish++,null,null,"lineup");
  });
  for(let index=1;index<=4;index++){
    const shot=page.locator('[data-still="'+index+'"] video');
    await shot.waitFor();
    assert.match(await shot.getAttribute("poster"),new RegExp("meet-still-tall-"+index));
  }
  await page.waitForFunction(()=>window.stillFinish===1);
  for(const method of ["button","keyboard","cancel"]) {
    await start("");
    if(method==="cancel"){
      await page.evaluate(()=>{window.cancelFilm();window.cancelFilm();});
      assert.equal(await page.evaluate(()=>window.film.finish),0);
      assert.equal(await page.locator("video").count(),0);
    } else {
      if(method==="button")await page.locator(".skip-film").click();
      else await page.keyboard.press("Escape");
      await finish();
      await page.keyboard.press("Enter");
      assert.equal(await page.evaluate(()=>window.film.finish),1);
    }
  }
  await page.goto(new URL("blank",url).href);
  await page.clock.install();
  await page.evaluate(async()=>{
    // A stalled mobile decoder can keep reporting the same frame indefinitely.
    Object.defineProperty(HTMLMediaElement.prototype,"src",{configurable:true,get(){return "";},set(){}});
    HTMLMediaElement.prototype.play=()=>Promise.resolve();
    HTMLMediaElement.prototype.canPlayType=type=>type.includes("webm")?"probably":"";
    const {playGridIntro}=await import("/src/grid-intro.js");
    const layer=document.querySelector("main");
    window.stalledFinished=0;
    const events=setInterval(()=>layer.querySelector("video")?.dispatchEvent(new Event("timeupdate")),300);
    playGridIntro(layer,false,()=>{clearInterval(events);window.stalledFinished++;});
  });
  await page.clock.runFor(15500);
  assert.equal(await page.evaluate(()=>window.stalledFinished),1,"Repeated events at a frozen playhead must yield to the race");
  assert.deepEqual(errors,[]);
  console.log("GRID INTRO PASS — codec selection, network fallback, unavailable film, button, keyboard and cancellation");
} finally {
  await browser?.close();
  await server.close();
}
