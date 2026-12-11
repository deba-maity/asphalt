// Photograph the live pub, bank, starting grid and finish for their loading covers and menu cards.
import {writeFile} from "node:fs/promises";
import {chromium} from "playwright";
import {createServer} from "vite";

const server = await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,hmr:false,watch:null}});
let browser;
try {
  await server.listen();
  browser = await chromium.launch({args:process.platform==="win32"?["--use-angle=d3d11"]:[]});
  // The photo Vega keeps on her phone is her actual green Arden, rendered
  // in the game's garage and small enough to load with the pub's materials.
  const studio=await browser.newPage({viewport:{width:400,height:230}});
  try{
    await studio.goto(new URL("scripts/asset-review.html",server.resolvedUrls.local[0]).href);
    await studio.waitForFunction(()=>window.ready);
    const screen=await studio.evaluate(async()=>{
      const garage=new Image();garage.src=new URL("/src/garage/workshop.webp",location.href);await garage.decode();
      const photo=window.review.photograph(window.review.vehicles.indexOf("Arden SE"),"#376d51");
      const canvas=document.createElement("canvas");canvas.width=192;canvas.height=384;
      const g=canvas.getContext("2d");g.fillStyle="#112027";g.fillRect(0,0,192,384);
      g.fillStyle="#e2e3ce";g.font="14px Arial";g.fillText("23:18",14,23);
      g.fillRect(160,15,17,7);g.fillRect(177,17,2,3);
      g.font="bold 16px Arial";g.fillText("My garage",13,63);
      const crop=garage.width*.46;
      g.drawImage(garage,(garage.width-crop)*.5,0,crop,garage.height,0,84,192,193);
      g.drawImage(photo,-24,130,240,138);
      g.fillStyle="#e7e4dc";g.font="bold 15px Arial";g.fillText("First night out",13,309);
      g.font="12px Arial";g.fillStyle="#9fb4b2";g.fillText("Arden SE",13,331);
      g.fillStyle="#d4dedc";g.fillRect(73,372,46,3);
      return canvas.toDataURL("image/webp",.86).split(",")[1];
    });
    await writeFile("src/cinematic/vega-garage-photo.webp",Buffer.from(screen,"base64"));
  }finally{await studio.close();}
  const page = await browser.newPage();
  await page.route("**/crew-camera", route=>route.fulfill({contentType:"text/html",body:'<!doctype html><canvas></canvas>'}));
  await page.goto(server.resolvedUrls.local[0]+"crew-camera");
  const portraits = await page.evaluate(async()=>{
    const [{createStreetFilm},{vehicles},{passengers,passengerById},{streetSequence},{Vector3}] = await Promise.all([
      import("/src/street-film-stage.js"),import("/src/data.js"),import("/src/street-meet.js"),import("/src/street-sequence.js"),import("/node_modules/three/build/three.module.js"),
    ]);
    const canvas=document.querySelector("canvas"),spec=vehicles.find(s=>s.id==="city-hatch");
    const partner=passengerById("mira"),sequence=streetSequence(null);
    const film=await createStreetFilm(canvas,{spec,color:spec.color,person:null,opening:true,capture:true});
    film.resize(1280,720);
    const image=surface=>surface.toDataURL("image/webp",.92).split(",")[1];
    const point=new Vector3();
    const card=document.createElement("canvas");card.width=724;card.height=362;
    const context=card.getContext("2d");context.imageSmoothingQuality="high";
    const photos={};
    try {
      film.draw("party",0,sequence);
      photos["mercer-meet-cover"]=image(canvas);
      film.resize(440,836);film.draw("party",0,sequence);
      photos["mercer-meet-cover-portrait"]=image(canvas);
      film.resize(1280,720);film.draw("party",2.13,sequence);
      const input={x:0,z:0,run:false},w=film.pub.begin(2.15);
      for(const {id} of passengers){
        film.pub.leave();film.draw("party",w.age,sequence);
        if(!film.pub.visit(id))throw Error("No route to "+id);
        const actor=film.guests.get(id);await actor.focusFace();
        for(let step=0;step<750 && !w.partner;step++){
          film.pub.move(input,.05);if(step%5===0)film.draw("party",w.age,sequence);
        }
        if(w.partner!==id)throw Error("Failed to reach "+id);
        const start=w.age,line={id:id+"-pub",driver:false,start,end:start+2.5};
        for(let i=0;i<62;i++){film.pub.move(input,1/30);film.draw("party",w.age,sequence,null,false,line);}
        film.draw("party",w.age,sequence,null,false,null);
        actor.bones.Bip01LEye.getWorldPosition(point);point.project(film.camera);
        const eyeX=(point.x+1)*canvas.width/2,eyeY=(1-point.y)*canvas.height/2;
        const width=canvas.width*.55,height=width*.5;
        const x=Math.max(0,Math.min(canvas.width-width,eyeX-width*.5));
        const y=Math.max(0,Math.min(canvas.height-height,eyeY-height*.37));
        context.drawImage(canvas,x,y,width,height,0,0,card.width,card.height);
        photos["yard-"+id]=image(card);
      }
    } finally { film.dispose(); }
    const arrivalCanvas=document.createElement("canvas");
    const finish=await createStreetFilm(arrivalCanvas,{spec,color:spec.color,person:partner,won:true,capture:true});
    try{
      finish.resize(1280,720);finish.draw("finish",0);
      photos["street-finish-poster"]=image(arrivalCanvas);
      finish.resize(440,836);finish.draw("finish",0);photos["street-finish-portrait"]=image(arrivalCanvas);
    }finally{finish.dispose();}
    return photos;
  });
  if(!process.argv.includes("--scenes")){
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
  }
  for(const portrait of [false,true]){
    const bank=await browser.newPage({viewport:portrait?{width:440,height:900}:{width:1280,height:720}});
    try{
      await bank.addInitScript(portrait=>localStorage.setItem("nightshift-quality",portrait?"battery":"quality"),portrait);
      await bank.goto(server.resolvedUrls.local[0]);
      const select=(action,id)=>bank.locator('[data-action="'+action+'"]'+(id?'[data-id="'+id+'"]':'')).first().click();
      await select("modes");await select("choose-mode","escape");await select("choose-map","neon");await select("start");
      await bank.waitForFunction(()=>document.querySelector("#hud")?.dataset.bankShot==="hand",undefined,{timeout:90000});
      portraits["bank-opening"+(portrait?"-portrait":"")]=await bank.evaluate(()=>{
        const g=window.__nightshift.game,crew=g.getaway.crew;crew.bank.render(g,crew,0);
        const source=g.renderer.domElement,ratio=source.width<source.height?1/1.84:16/9;
        const width=Math.min(source.width,source.height*ratio),height=width/ratio;
        const card=document.createElement("canvas");card.width=Math.round(width);card.height=Math.round(height);
        card.getContext("2d").drawImage(source,(source.width-width)/2,(source.height-height)/2,width,height,0,0,card.width,card.height);
        return card.toDataURL("image/webp",.86).split(",")[1];
      });
    }finally{await bank.close();}
  }
  for (const [name,bytes] of Object.entries(portraits)) {
    await writeFile("src/cinematic/"+name+".webp",Buffer.from(bytes,"base64"));
  }
} finally { await browser?.close(); await server.close(); }
