import assert from "node:assert/strict";
import {chromium} from "playwright";
import {createServer} from "vite";

const server=await createServer({logLevel:"error",server:{port:0,host:"127.0.0.1",hmr:false,watch:null}});
await server.listen();const browser=await chromium.launch({args:process.platform==="win32"?["--use-angle=d3d11"]:[]});
try{
  const page=await browser.newPage();
  await page.route("**/departure-performance",route=>route.fulfill({contentType:"text/html",body:"<main></main>"}));
  await page.goto(new URL("departure-performance",server.resolvedUrls.local[0]).href);
  for(const [vehicle,id,angle] of [["bike0","mira",null],["bike0","jules",3],["bike3","sable",null],["bike8","hana",6],["city-hatch","noor",null]]){
    const r=await page.evaluate(async({vehicle,id,angle})=>{
      const {createStreetFilm}=await import("/src/street-film-stage.js"),{vehicles}=await import("/src/data.js");
      const {passengerById}=await import("/src/street-meet.js"),{streetSequence}=await import("/src/street-sequence.js");
      const person=passengerById(id),spec=vehicles.find(v=>v.id===vehicle);
      const film=await createStreetFilm(document.createElement("canvas"),{spec,person,opening:true,compact:true,capture:true});
      try{
        film.resize(176,100);film.draw("party",2.04);
        const pub=film.pub,state=pub.begin(2.04);film.draw("party",2.04);
        if(angle===null){
          if(!pub.visit(id))throw Error("Missing guest approach");
          for(let i=0;i<1000 && !state.partner;i++){
            pub.move({x:0,z:0},1/30);if(i%4===0)film.draw("party",state.age);
          }
          if(state.partner!==id)throw Error("Guest approach did not finish");
        }else{
          const guest=film.companion.root.position,heading=angle*Math.PI/4;
          Object.assign(state,{x:guest.x+1.01*Math.sin(heading),z:guest.z+1.01*Math.cos(heading),yaw:heading+Math.PI,partner:id});
        }
        film.draw("party",state.age);
        const seconds=film.selectPartner(person),seq=streetSequence(person,seconds,spec.kind==="bike");
        let closest=Infinity;
        for(let frame=0;frame/30<seconds;frame++){
          film.draw("party",seq.depart+frame/30,seq);
          closest=Math.min(closest,film.driver.root.position.distanceTo(film.companion.root.position));
        }
        film.draw("party",seq.board-.0001,seq);
        const hips=[film.driver,film.companion].map(a=>a.bones.Bip01Pelvis);
        const last=hips.map(b=>b.getWorldPosition(b.position.clone()));
        film.draw("party",seq.board+.0001,seq);
        const atSaddle=hips.map((b,i)=>last[i].distanceTo(b.getWorldPosition(b.position.clone())));
        return {vehicle,id,seconds,closest,atSaddle};
      }finally{film.dispose();}
    },{vehicle,id,angle});
    console.log(JSON.stringify(r));assert(r.closest>.53,"The pair needs room to pass "+JSON.stringify(r));
    assert(r.atSaddle.every(gap=>gap<.16),"Both performers must carry through the cut "+JSON.stringify(r));
  }
}finally{await browser.close();await server.close();}
