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
  const cases=[["city-hatch","mira",true],["bike0","jules",true],["monster0","sable",true],["bike3","hana",true],
    ["bike8","noor",true],["city-hatch","vega",true],["bike0","hana",false]];
  for(const [vehicle,guest,won] of cases){
    const report=await page.evaluate(async({vehicle,guest,won})=>{
      const {createStreetFilm}=await import("/src/street-film-stage.js");
      const {vehicles}=await import("/src/data.js"),{passengerById}=await import("/src/street-meet.js");
      const {finishLength,heldFinishPicture,liftStart}=await import("/src/street-sequence.js");
      const {Vector3,Triangle}=await import("/node_modules/three/build/three.module.js");
      const canvas=document.createElement("canvas");document.body.append(canvas);
      const film=await createStreetFilm(canvas,{spec:vehicles.find(v=>v.id===vehicle),person:passengerById(guest),won,compact:true,capture:true});
      try{
        film.resize(160,90);
        const cast=[film.driver,film.companion],last=[null,null],a=new Vector3(),b=new Vector3();
        // Measure the front forearm against the deformed torso, excluding
        // sleeve and arm triangles so the limb cannot pass inside the blouse.
        function forearmClearance(actor){
          const arm=actor.bones.Bip01LForearm.getWorldPosition(new Vector3()),hand=actor.bones.Bip01LHand.getWorldPosition(new Vector3());
          const samples=[.20,.47,.72,.87].map(f=>({at:arm.clone().lerp(hand,f),distance:Infinity,sign:1}));
          const tri=new Triangle(),closest=new Vector3(),normal=new Vector3(),delta=new Vector3();
          actor.root.updateWorldMatrix(true,true);
          actor.root.traverse(mesh=>{
            if(!mesh.isSkinnedMesh || /head|opacity|hand|hair/.test(mesh.material.name))return;
            const {skinIndex,skinWeight}=mesh.geometry.attributes,idx=mesh.geometry.index;
            const points=Array.from({length:skinIndex.count},(_,i)=>{
              let core=0;
              for(let j=0;j<4;j++)if(/Spine|Pelvis|Clavicle/.test(mesh.skeleton.bones[skinIndex.getComponent(i,j)].name))core+=skinWeight.getComponent(i,j);
              return core>.58?mesh.getVertexPosition(i,new Vector3()).applyMatrix4(mesh.matrixWorld):null;
            });
            for(let i=0;i<idx.count;i+=3){
              const a=points[idx.getX(i)],b=points[idx.getX(i+1)],c=points[idx.getX(i+2)];
              if(!a || !b || !c)continue;
              tri.set(a,b,c).getNormal(normal);
              for(const s of samples){
                tri.closestPointToPoint(s.at,closest);const distance=s.at.distanceToSquared(closest);
                if(distance<s.distance){s.distance=distance;s.sign=normal.dot(delta.subVectors(s.at,closest))<0?-1:1;}
              }
            }
          });
          return Math.min(...samples.map(s=>s.sign*Math.sqrt(s.distance)));
        }
        let clearForearm=Infinity;
        const {getawayPerformer}=await import("/src/getaway-cast.js");
        const streetCast=await Promise.all(["driver",guest].map(role=>getawayPerformer(role)));
        const headInfo=person=>{
          const meshes=[];person.root.traverse(node=>{
            if(node.isSkinnedMesh && node.material.name.endsWith("_head"))meshes.push(node.geometry);
          });
          const count=meshes.reduce((n,g)=>n+g.attributes.position.count,0);
          let neck=Infinity;
          for(const geometry of meshes){const p=geometry.attributes.position;for(let i=0;i<p.count;i++)neck=Math.min(neck,p.getZ(i));}
          return {count,neck};
        };
        const originals=streetCast.map(headInfo),portraits=cast.map(headInfo);
        streetCast.forEach(actor=>actor.dispose());
        const fittedNeck=Math.abs(originals[1].neck-portraits[1].neck);
        const detailGain=portraits.map((face,i)=>face.count/originals[i].count);
        let biggestTurn=0,lowestFoot=Infinity,nearestHands=Infinity,nearestKnees=Infinity,atLift,hipBefore,hipLow=Infinity;
        let lidsAtContact,lidsAfterRelease,maxWristAngle=0,maxContactError=0,highestCarriedToe=-Infinity;
        const elbow=new Vector3(),wrist=new Vector3(),knuckle=new Vector3(),normal=new Vector3();
        const {embraceSurface,garmentFingers}=await import("/src/embrace-surface.js");
        const contactMarks=[[0,"R","shoulderBlade"],[0,"L","waist"],[1,"L","jacketShoulder"],[1,"R","sleeve"]]
          .map(([i,side,key])=>[cast[i],side,embraceSurface(cast[1-i],key)]);
        const fingerGrips=[
          [[0,"R","shoulderBlade"],[0,"L","waist"],[1,"L","jacketShoulder"],[1,"R","sleeve"]],
          [[0,"R","thigh"],[0,"L","ribs"],[1,"L","chest"],[1,"R","collar"]]
        ].map(group=>group.map(([i,side,key])=>[cast[i],side,garmentFingers(cast[1-i],guest,key)]));
        const tips=Array.from({length:5},()=>new Vector3()),directions=tips.map(()=>new Vector3());
        let deepestPad=0;
        let feetBefore,footSlip=0,rootBefore,carriedForward=0,atHotel,steps,kissGap,hotelWalk,doorDepth;
        const firstAir=[null,null];
        for(let frame=142;frame<=Math.floor(finishLength(won,guest)*30);frame++){
          const t=frame/30;film.draw("finish",t);
          for(const [i,actor] of cast.entries()){
            actor.root.getWorldDirection(a);
            const heading=Math.atan2(a.x,a.z);
            if(last[i]!==null && t<10.59)biggestTurn=Math.max(biggestTurn,Math.abs(Math.atan2(Math.sin(heading-last[i]),Math.cos(heading-last[i]))));
            last[i]=heading;
          }
          if(won && (frame===414 || frame===457)){
            const lids=cast.map(actor=>{
              let amount=0;actor.root.traverse(n=>{
                if(n.morphTargetDictionary?.blinkL!==undefined)amount=n.morphTargetInfluences[n.morphTargetDictionary.blinkL];
              });return amount;
            });
            if(frame===414)lidsAtContact=lids;else lidsAfterRelease=lids;
          }
          if(won && t>=13.70 && t<=14.24){
            for(const [actor,side,sample] of contactMarks){
              if(!sample)throw Error("Missing wardrobe surface for "+actor.role+side);
              sample(a,normal);a.addScaledVector(normal,.011);
              actor.bones["Bip01"+side+"Finger21"].getWorldPosition(b);
              maxContactError=Math.max(maxContactError,a.distanceTo(b));
            }
          }
          if(won && (frame===585 || frame===676))clearForearm=Math.min(clearForearm,forearmClearance(cast[1]));
          if(won && (frame===418 || frame===585)){
            for(const [actor,side,fit] of fingerGrips[frame===418?0:1]){
              if(!fit)throw Error("Missing individual garment contacts for "+actor.role);
              fit(tips,directions);
              for(let finger=0;finger<5;finger++){
                const prefix="Bip01"+side+"Finger"+finger;
                actor.bones[prefix+"2"].getWorldPosition(a);actor.bones[prefix+"1"].getWorldPosition(b);
                a.addScaledVector(b.subVectors(a,b),.65);
                deepestPad=Math.max(deepestPad,-a.sub(tips[finger]).dot(directions[finger]));
              }
            }
          }
          if(won && ((t>=13.53 && t<=14.24) || t>=liftStart+1.9)){
            for(const actor of cast)for(const side of ["L","R"]){
              const key="Bip01"+side,bones=actor.bones;
              bones[key+"Forearm"].getWorldPosition(elbow);bones[key+"Hand"].getWorldPosition(wrist);
              bones[key+"Finger2"].getWorldPosition(knuckle);
              maxWristAngle=Math.max(maxWristAngle,knuckle.sub(wrist).angleTo(wrist.sub(elbow))*180/Math.PI);
            }
          }
          if(!won || t<liftStart)continue;
          const age=t-liftStart;
          const foot=(side)=>cast[1].bones["Bip01"+side+"Foot"].getWorldPosition(new Vector3());
          const boots=["L","R"].map(foot);
          feetBefore??=boots.map(p=>p.clone());
          rootBefore??=cast[0].root.position.clone();
          const hip=cast[0].bones.Bip01Pelvis.getWorldPosition(a).y;
          hipBefore??=hip;hipLow=Math.min(hipLow,hip);
          for(let i=0;i<2;i++){
            if(age<.8)footSlip=Math.max(footSlip,boots[i].distanceTo(feetBefore[i]));
            if(boots[i].y-feetBefore[i].y>.025 && firstAir[i]===null)firstAir[i]=age;
          }
          if(age<1.58)carriedForward=Math.max(carriedForward,Math.abs(cast[0].root.position.z-rootBefore.z));
          if(age<1.65)continue;
          for(const [i,side] of ["L","R"].entries()){
            cast[1].bones["Bip01"+side+"Toe0"].getWorldPosition(a);
            highestCarriedToe=Math.max(highestCarriedToe,a.y-boots[i].y);
          }
          atLift??=cast.map(actor=>actor.footfall.count);
          for(const l of ["L","R"])for(const r of ["L","R"]){
            cast[0].bones["Bip01"+l+"Finger21"].getWorldPosition(a);
            cast[1].bones["Bip01"+r+"Finger21"].getWorldPosition(b);
            nearestHands=Math.min(nearestHands,a.distanceTo(b));
          }
          cast[1].bones.Bip01LCalf.getWorldPosition(a);cast[1].bones.Bip01RCalf.getWorldPosition(b);
          nearestKnees=Math.min(nearestKnees,a.distanceTo(b));
          lowestFoot=Math.min(lowestFoot,...boots.map(p=>p.y));
        }
        if(won){
          steps=cast.map((actor,i)=>actor.footfall.count-atLift[i]);
          doorDepth=Math.max(...cast.map(actor=>actor.bones.Bip01Pelvis.getWorldPosition(a).z));
          film.draw("finish",heldFinishPicture("kiss",13.5,guest),undefined,null,true);
          cast[0].lipContact(a);cast[1].lipContact(b);kissGap=a.distanceTo(b);
          film.draw("finish",heldFinishPicture("hotel",20,guest),undefined,null,true);atHotel=cast[0].root.position.clone();
          film.draw("finish",heldFinishPicture("lobby",24,guest),undefined,null,true);hotelWalk=atHotel.distanceTo(cast[0].root.position);
        }
        return {vehicle,guest,won,biggestTurn,fittedNeck,detailGain,hipDrop:hipBefore-hipLow,footSlip,carriedForward,firstAir,
          lowestFoot,nearestHands,nearestKnees,steps,kissGap,hotelWalk,doorDepth,lidsAtContact,lidsAfterRelease,maxWristAngle,maxContactError,highestCarriedToe,deepestPad,clearForearm};
      }finally{film.dispose();canvas.remove();}
    },{vehicle,guest,won});
    const check=(value,message)=>assert(value,message+" "+JSON.stringify(report));
    check(report.biggestTurn<.27,"Cast turns through the curbside walk");
    check(report.detailGain.every(n=>n>1.5),"Both close-ups retain more facial detail than the street performers");
    check(report.fittedNeck<.02,"The close-up head meets the same garment neckline as the walking model");
    if(won){
      check(report.lidsAtContact.every(n=>n>.9) && report.lidsAfterRelease.every(n=>n<.18),"Both faces close and reopen their actual eyelid shapes");
      check(report.maxContactError<.028,"All four hands stay on their partners during the embrace");
      check(report.maxWristAngle<51,"Loaded wrists keep a continuous line into the supporting forearm");
      check(report.hipDrop>.15 && report.footSlip<.035 && report.carriedForward<.035,"Passenger stays planted as the driver takes the weight");
      check(report.firstAir.every(Number.isFinite) && report.firstAir[1]-report.firstAir[0]>=.06,"Heels release in sequence");
      check(report.lowestFoot>.39 && report.nearestHands>.1 && report.nearestKnees>.16,"Passenger stays supported with distinct handholds and knees");
      check(report.clearForearm>.025,"The passenger holds the far lapel with the front forearm clear of her ribs");
      check(report.deepestPad<.012,"Fingertips stay outside the supporting garment at the kiss and the loaded carry");
      check(report.highestCarriedToe<-.025,"Each free boot hangs with its toe below the ankle throughout the walk");
      check(report.steps[0]>=8 && report.steps[1]===0,"Only the carrier takes steps through the doorway");
      check(report.doorDepth<-8.3,"Both people enter the lobby before the scene ends");
      check(report.kissGap<.004 && report.hotelWalk>3.2,"Held shots preserve contact and carry the couple through the entrance");
    }
    console.log(JSON.stringify(report));
  }
}finally{await browser.close();await server.close();}
