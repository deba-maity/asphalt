// Photograph the live pub, starting grid and finish for the menu cards.
import {writeFile} from "node:fs/promises";
import {chromium} from "playwright";
import {createServer} from "vite";

const server = await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,hmr:false,watch:null}});
let browser;
try {
  await server.listen();
  browser = await chromium.launch({args:process.platform==="win32"?["--use-angle=d3d11"]:[]});
  const page = await browser.newPage();
  await page.route("**/crew-camera", route=>route.fulfill({contentType:"text/html",body:'<!doctype html><canvas></canvas>'}));
  await page.goto(server.resolvedUrls.local[0]+"crew-camera");
  const portraits = await page.evaluate(async()=>{
    const [{createStreetFilm},{vehicles},{passengers,passengerById},{streetSequence}] = await Promise.all([
      import("/src/street-film-stage.js"),import("/src/data.js"),import("/src/street-meet.js"),import("/src/street-sequence.js"),
    ]);
    const canvas=document.querySelector("canvas"),spec=vehicles.find(s=>s.id==="city-hatch");
    const partner=passengerById("mira"),sequence=streetSequence(partner);
    const film=await createStreetFilm(canvas,{spec,color:spec.color,person:partner,opening:true,capture:true});
    film.resize(1280,720);
    const image=surface=>surface.toDataURL("image/webp",.92).split(",")[1];
    // These are source rectangles on the actual conversational close-ups.
    const framing={mira:[164,.44],jules:[166,.88],vega:[166,1.36],hana:[78,.73],sable:[85,1.12],noor:[161,1.49]};
    const card=document.createElement("canvas");card.width=724;card.height=362;
    const context=card.getContext("2d");context.imageSmoothingQuality="high";
    const photos={};
    try {
      film.draw("party",0,sequence);
      photos["mercer-meet-cover"]=image(canvas);
      const input={x:0,z:0,run:false};
      for(const {id} of passengers){
        film.pub.begin(7.45);film.pub.leave();film.draw("party",7.45,sequence);
        if(!film.pub.visit(id))throw Error("No route to "+id);
        for(let step=0;step<600 && !film.pub.state.partner;step++)film.pub.move(input,.075);
        if(film.pub.state.partner!==id)throw Error("Failed to reach "+id);
        const [left,age]=framing[id],start=film.pub.state.age;
        const line={id:id+"-stakes",driver:false,start,end:start+3.5};
        const steps=Math.ceil(age*30);
        for(let i=0;i<steps;i++){film.pub.move(input,age/steps);film.draw("party",7.45,sequence,null,false,line);}
        context.drawImage(canvas,left,106,980,490,0,0,card.width,card.height);
        photos["yard-"+id]=image(card);
      }
    } finally { film.dispose(); }
    const arrivalCanvas=document.createElement("canvas");
    const finish=await createStreetFilm(arrivalCanvas,{spec,color:spec.color,person:partner,won:true,capture:true});
    try{
      finish.resize(1280,720);finish.draw("finish",1.58);
      photos["street-finish-poster"]=image(arrivalCanvas);
    }finally{finish.dispose();}
    return photos;
  });
  await page.setViewportSize({width:1536,height:1024});
  await page.addInitScript(()=>{
    const key="lets-race-baby.career.v1.";
    localStorage.setItem(key+"guest","crew-camera");
    localStorage.setItem(key+"save.crew-camera",JSON.stringify({owned:["car0"],vehicle:"car0",paint:"#b42f38"}));
    localStorage.setItem("nightshift-quality","quality");
  });
  await page.goto(server.resolvedUrls.local[0]);
  const select=(action,id)=>page.locator('[data-action="'+action+'"]'+(id?'[data-id="'+id+'"]':'')).first().click();
  await select("modes");await select("choose-mode","sprint");await select("choose-map","neon");
  await select("choose-vehicle","car0");await select("start");await page.locator(".street-film .skip-film").click();
  await page.waitForFunction(()=>window.__nightshift?.game.running && window.__nightshift.game.startGrid);
  portraits["starting-grid"]=await page.evaluate(async()=>{
    const game=window.__nightshift.game;
    game.togglePause();
    const {camera,renderer,scene,startGrid}=game;
    await Promise.all([startGrid.ready,...game.actors.map(actor=>actor.detailReady)]);
    game.phase="countdown";game.countdown=1.17;startGrid.update(game);
    const point=(x,y,z)=>startGrid.group.localToWorld(game.player.mesh.position.clone().set(x,y,z));
    renderer.setPixelRatio(1);renderer.setSize(1536,1024,false);
    camera.aspect=1.5;camera.fov=44;camera.updateProjectionMatrix();
    camera.position.copy(point(3.9,1,5.7));camera.lookAt(point(1,1.12,-.65));
    renderer.render(scene,camera);
    return renderer.domElement.toDataURL("image/webp",.92).split(",")[1];
  });
  for (const [name,bytes] of Object.entries(portraits)) {
    await writeFile("src/cinematic/"+name+".webp",Buffer.from(bytes,"base64"));
  }
} finally { await browser?.close(); await server.close(); }
