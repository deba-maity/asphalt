import assert from "node:assert/strict";
import {chromium} from "playwright";
import {createServer} from "vite";

const base=process.env.TEST_BASE_URL;
const server=base?null:await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,hmr:false,watch:null}});
let browser;
try {
  if(server)await server.listen();
  const url=base||server.resolvedUrls.local[0];
  const args=process.platform==="win32"?["--use-angle=d3d11"]:["--use-angle=swiftshader","--enable-unsafe-swiftshader"];
  browser=await chromium.launch({headless:true,args});
  for(const [mode,person,phone] of [["race","mira",false],["race","hana",false],["sprint","solo",true],["sprint","mira",true]]){
    const page=await browser.newPage({viewport:phone?{width:390,height:844}:{width:1024,height:640},hasTouch:phone});
    page.setDefaultTimeout(90000);
    if(person==="mira")await page.addInitScript(compact=>{
      localStorage.setItem("nightshift-quality",compact?"battery":"balanced");
      if(compact){
        const key="lets-race-baby.career.v1.";
        localStorage.setItem(key+"guest","gridbike");
        localStorage.setItem(key+"save.gridbike",JSON.stringify({owned:["bike0"]}));
      }
      window.pubPictures=[];
      const load=HTMLMediaElement.prototype.load;
      HTMLMediaElement.prototype.load=function(...args){
        if(this instanceof HTMLVideoElement && this.src.startsWith("blob:"))
          this.addEventListener("loadeddata",()=>{window.pubDecoded=true;},{once:true});
        return load.apply(this,args);
      };
      document.addEventListener("playing",event=>{
        const video=event.target;
        if(video instanceof HTMLVideoElement && video.closest(".street-film"))
          video.requestVideoFrameCallback((_,frame)=>window.pubPictures.push([video.currentSrc,frame.width]));
      },true);
    },phone);
    if(phone && person==="mira"){
      const session=await page.context().newCDPSession(page);
      await session.send("Emulation.setCPUThrottlingRate",{rate:2});
    }
    const errors=[],movies=[],voices=[];
    page.on("pageerror",err=>errors.push(err.message));
    page.on("request",r=>{
      const name=new URL(r.url()).pathname;
      // Vite serves tiny JavaScript modules for ?url imports in development.
      // Only the actual media and fetch requests transfer the movie.
      if(r.resourceType()!=="script" && /\.(webm|mp4)$/.test(name))movies.push(r.url());
      if(r.resourceType()==="media" && /yard-brief|driver-question|driver-invite|-stakes/.test(name))voices.push(name);
    });
    await page.goto(url);
    const act=(name,id)=>page.locator('[data-action="'+name+'"]'+(id?'[data-id="'+id+'"]':'')).first().click();
    await act("modes");await act("choose-mode",mode);await act("choose-map","neon");
    if(phone && person==="mira")await act("choose-vehicle","bike0");
    assert.equal(await page.locator("#co-driver").count(),0);
    const expectDance=person==="mira" && await page.evaluate(()=>!!document.createElement("video").canPlayType('video/mp4; codecs="avc1.640020"') &&
      !matchMedia("(prefers-reduced-motion: reduce)").matches && !navigator.connection?.saveData && !/^(slow-2g|2g|3g)$/.test(navigator.connection?.effectiveType));
    if(expectDance)await page.waitForFunction(()=>window.pubDecoded);
    await act("start");
    const meet=page.locator(".street-film[data-render=live]");
    await meet.locator("canvas:visible").waitFor();
    assert.equal(await meet.locator("video").count(),0);
    if(expectDance)assert.ok(await page.evaluate(()=>pubPictures.some(([source,width])=>source.startsWith("blob:") && width>=720)),
      "The original pub opening presents a fully buffered frame before free movement");
    if(person==="hana"){
      await page.keyboard.down("KeyW");await page.locator('.street-film[data-shot="pub"]').waitFor();await page.keyboard.up("KeyW");
      await page.waitForTimeout(2200);
      assert.equal(await meet.getAttribute("data-shot"),"pub","Releasing movement leaves the driver free to pick a partner");
      async function approach(name){
        await meet.getByRole("button",{name:"Find crew"}).click();
        await meet.getByRole("button",{name,exact:true}).click();
        await meet.locator('.pub-controls[data-person="'+name.toLowerCase()+'"]').waitFor();
      }
      await approach("Vega");await meet.locator('[data-reply="night"]').click();
      await page.waitForFunction(()=>document.querySelector(".film-caption")?.textContent.includes("Driver · What brought you"));
      await page.waitForFunction(()=>document.querySelector(".film-caption")?.textContent.includes("Vega · That green car"));
      await meet.locator('[data-reply="later"]').click();
      await page.waitForFunction(()=>!document.querySelector(".pub-controls").dataset.person);
      await approach("Hana");await meet.locator('[data-reply="route"]').click();
      await page.waitForFunction(()=>document.querySelector(".film-caption")?.textContent.includes("What’s your call"));
      await page.waitForFunction(()=>document.querySelector(".film-caption")?.textContent.includes("amber boards"));
      await meet.locator('[data-reply="invite"]').click();
    }
    if(person==="mira"){
      await meet.getByRole("button",{name:"Find crew"}).click();
      await meet.getByRole("button",{name:"Mira",exact:true}).click();
      await meet.locator('.pub-controls[data-person="mira"] [data-reply="invite"]').click();
      await page.waitForFunction(()=>document.querySelector(".film-caption")?.textContent.includes("You riding with me?"));
    }
    if(person==="mira")await page.waitForFunction(()=>document.querySelector(".film-caption")?.textContent.includes("take me to the Marlow"));
    if(person==="solo")await meet.getByRole("button",{name:/Walk to (car|bike)/}).click();
    if(person==="hana")await page.waitForFunction(()=>document.querySelector(".film-caption")?.textContent.includes("You riding with me?"));
    if(person==="hana")await page.waitForFunction(()=>localStorage.getItem("nightshift-co-driver")==="hana" && document.querySelector(".pub-controls")?.hidden===false);
    await page.locator('.street-film[data-shot="boarding"]').waitFor();
    await page.locator('#hud[data-grid-start] #countdown.visible').waitFor();
    const firstFlag=await page.screenshot({type:"png"});
    const lit=await page.evaluate(async encoded=>{
      const image=new Image();image.src="data:image/png;base64,"+encoded;await image.decode();
      const paper=document.createElement("canvas");paper.width=80;paper.height=48;
      const ctx=paper.getContext("2d");ctx.drawImage(image,0,0,80,48);
      const {data}=ctx.getImageData(20,12,40,24);let visible=0;
      for(let i=0;i<data.length;i+=4)if(.2126*data[i]+.7152*data[i+1]+.0722*data[i+2]>28)visible++;
      return visible/(data.length/4);
    },firstFlag.toString("base64"));
    assert.ok(lit>.12,"The first countdown must show the lit road under the HUD: "+lit);
    assert.equal(await page.locator('.street-film').count(),0);
    if(person==='hana')assert.equal(await page.evaluate(()=>localStorage.getItem('nightshift-co-driver')),'hana');
    await page.locator("#hud").waitFor();
    await page.waitForFunction(()=>document.querySelector("#countdown")?.textContent==="");
    if(!base){
      const grid=await page.evaluate(()=>{const g=window.__nightshift.game;return {cars:g.actors.length,location:g.startGrid.group.position.distanceTo(g.world.finishLine),people:g.startGrid.group.children[0].children.reduce((n,m)=>n+(m.count??0),0),passenger:g.player.passengerId};});
      assert(grid.cars>=2 && grid.people>=50 && grid.location<.01);assert.equal(grid.passenger,person==="solo"?null:person);
    }
    for(const movie of movies){
      const clip=new URL(movie);assert.equal(clip.origin,new URL(page.url()).origin);
      assert.match(clip.pathname,/\/mercer-dance(?:-portrait)?(?:-[\w-]+)?\.mp4$/);
    }
    assert.deepEqual(errors,[]);
    if(person==="solo")assert.deepEqual(voices,[]);
    else assert(voices.some(name=>name.includes(person+"-stakes")) && voices.some(name=>name.includes("driver-invite")),"Both characters play their spoken lines");
    console.log(mode,person,"live start passed");
    await page.close();
  }
}finally{
  await browser?.close();await server?.close();
}
