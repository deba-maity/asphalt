import assert from "node:assert/strict";
import {chromium} from "playwright";
import {createServer} from "vite";

const server=await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,watch:null,hmr:false}});
await server.listen();const browser=await chromium.launch({args:process.platform==="win32"?["--use-angle=d3d11"]:[]});
try{
  const page=await browser.newPage();
  await page.route("**/meet-recovery",r=>r.fulfill({contentType:"text/html",body:"<main><button>Return</button></main>"}));
  await page.goto(new URL("meet-recovery",server.resolvedUrls.local[0]).href);
  const errors=[];page.on("pageerror",e=>errors.push(e.message));
  for(const [kind,failure] of [["party","context"],["finish","draw"]]){
    await page.evaluate(async kind=>{
      const {playStreetFilm}=await import("/src/street-film.js"),{vehicles,maps}=await import("/src/data.js");
      const {passengerById}=await import("/src/street-meet.js");
      window.returned=[];
      playStreetFilm(document.querySelector("main"),{kind,spec:vehicles.find(v=>v.id==="bike0"),color:"#b42336",person:passengerById("jules"),district:maps[0],won:true,compact:true,audio:()=>false,done:skipped=>window.returned.push(skipped)});
    },kind);
    const canvas=page.locator(".street-film[data-render=live] canvas");await canvas.waitFor({timeout:60000});
    await canvas.evaluate((canvas,failure)=>{
      const gl=canvas.getContext("webgl2");
      if(failure==="context"){gl.getExtension("WEBGL_lose_context").loseContext();return;}
      const saved=gl.drawElements.bind(gl);
      gl.drawElements=()=>{gl.drawElements=saved;throw new Error("Test renderer interruption");};
    },failure);
    await page.waitForFunction(()=>window.returned.length,{},{timeout:10000});
    assert.deepEqual(await page.evaluate(()=>[window.returned,document.querySelector("main>button").inert,!!document.querySelector(".street-film")]),[[true],false,false]);
    console.log(kind,failure,"returned to the underlying game");
  }
  await page.evaluate(async()=>{
    const {playStreetFilm}=await import("/src/street-film.js"),{vehicles}=await import("/src/data.js");
    const {passengerById}=await import("/src/street-meet.js");
    playStreetFilm(document.querySelector("main"),{kind:"finish",spec:vehicles.find(v=>v.id==="bike0"),color:"#b42336",
      person:passengerById("jules"),won:true,compact:true,reducedMotion:true,audio:()=>false,done(){}});
    document.querySelector(".street-film").style.cssText="position:fixed;inset:0;overflow:hidden";
  });
  const held=page.locator('.street-film[data-shot="crowd"] canvas');
  await held.waitFor({timeout:60000});
  await held.evaluate(canvas=>{
    const gl=canvas.getContext("webgl2"),draw=gl.drawElements.bind(gl);
    gl.drawElements=(...args)=>{
      if(canvas.width<canvas.height)canvas.dataset.portraitShot=canvas.closest(".street-film").dataset.shot;
      return draw(...args);
    };
  });
  await page.setViewportSize({width:390,height:844});
  await page.waitForFunction(()=>document.querySelector(".street-film canvas")?.dataset.portraitShot==="crowd",null,{timeout:1800});
  await page.locator(".street-film .skip-film").click();
  console.log("The held reduced-motion picture repainted on rotation");
  assert.deepEqual(errors,[]);
}finally{await browser.close();await server.close();}
