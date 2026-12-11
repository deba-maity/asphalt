import assert from "node:assert/strict";
import {chromium} from "playwright";
import {createServer} from "vite";

const server=await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,hmr:false,watch:null}});
await server.listen();
const browser=await chromium.launch({args:process.platform==="win32"?["--use-angle=d3d11"]:[]});
try{
  const page=await browser.newPage();
  await page.route("**/finish-performance",route=>route.fulfill({contentType:"text/html",body:"<main></main>"}));
  await page.goto(new URL("finish-performance",server.resolvedUrls.local[0]).href);
  for(const [vehicle,guest,won] of [["city-hatch","mira",true],["bike0","jules",true],["monster0","sable",true],["bike3","hana",false],["bike8","noor",true]]){
    const report=await page.evaluate(async({vehicle,guest,won})=>{
      const {createStreetFilm}=await import("/src/street-film-stage.js");
      const {vehicles}=await import("/src/data.js"),{passengerById}=await import("/src/street-meet.js");
      const {heldFinishPicture}=await import("/src/street-sequence.js");
      const {Vector3}=await import("/node_modules/three/build/three.module.js");
      const canvas=document.createElement("canvas");document.body.append(canvas);
      const film=await createStreetFilm(canvas,{spec:vehicles.find(v=>v.id===vehicle),person:passengerById(guest),won,compact:true,capture:true});
      try{
        film.resize(160,90);
        const cast=[film.driver,film.companion],last=[null,null],a=new Vector3(),b=new Vector3();
        let biggestTurn=0,lowestFoot=Infinity,nearestHands=Infinity,framesTogether=0,atHotel;
        for(let frame=142;frame<=595;frame++){
          const t=frame/30;film.draw("finish",t);
          for(const [i,actor] of cast.entries()){
            actor.root.getWorldDirection(a);
            const heading=Math.atan2(a.x,a.z);
            if(last[i]!==null && t<10.59)biggestTurn=Math.max(biggestTurn,Math.abs(Math.atan2(Math.sin(heading-last[i]),Math.cos(heading-last[i]))));
            last[i]=heading;
          }
          if(won && t>17.16){
            atHotel??=cast.map(a=>a.footfall.count);
            let closest=Infinity;
            for(const left of ["L","R"])for(const right of ["L","R"]){
              cast[0].bones["Bip01"+left+"Finger21"].getWorldPosition(a);
              cast[1].bones["Bip01"+right+"Finger21"].getWorldPosition(b);
              closest=Math.min(closest,a.distanceTo(b));
            }
            framesTogether++;nearestHands=Math.min(nearestHands,closest);
            for(const side of ["L","R"]){
              cast[1].bones["Bip01"+side+"Foot"].getWorldPosition(a);
              lowestFoot=Math.min(lowestFoot,a.y);
            }
          }
        }
        const steps=atHotel?.map((n,i)=>cast[i].footfall.count-n);
        let kissGap,hotelWalk;
        if(won){
          film.draw("finish",heldFinishPicture("kiss",12.53,guest),undefined,null,true);
          cast[0].bones.Bip01MUpperLip.getWorldPosition(a);cast[1].bones.Bip01MUpperLip.getWorldPosition(b);
          kissGap=a.distanceTo(b);
          film.draw("finish",heldFinishPicture("hotel",17,guest),undefined,null,true);a.copy(cast[0].root.position);
          film.draw("finish",heldFinishPicture("hotel",20,guest),undefined,null,true);hotelWalk=a.distanceTo(cast[0].root.position);
        }
        return {vehicle,guest,biggestTurn,lowestFoot,nearestHands,framesTogether,steps,kissGap,hotelWalk};
      }finally{film.dispose();canvas.remove();}
    },{vehicle,guest,won});
    assert(report.biggestTurn<.27,"The cast turns through the curbside walk "+JSON.stringify(report));
    if(won)assert(report.framesTogether>75 && report.lowestFoot>.38 && report.nearestHands>.10,"Passenger must stay lifted with separate handholds "+JSON.stringify(report));
    if(won)assert(report.steps[0]>=3 && report.steps[1]===0,"Only the carrier takes steps "+JSON.stringify(report));
    if(won)assert(report.kissGap<.025 && report.hotelWalk>3.2,"Reduced motion holds the kiss and advances to the hotel entrance "+JSON.stringify(report));
    console.log(JSON.stringify(report));
  }
}finally{await browser.close();await server.close();}
