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
  assert.deepEqual(errors,[]);
}finally{await browser.close();await server.close();}
