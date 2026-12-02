import assert from "node:assert/strict";
import {createServer} from "vite";
import {chromium} from "playwright";

const server=await createServer({logLevel:"error",server:{port:0,host:"127.0.0.1",hmr:false,watch:null}});
let browser;
try{
  await server.listen();browser=await chromium.launch({headless:true,args:["--mute-audio"]});
  const page=await browser.newPage();
  await page.goto(server.resolvedUrls.local[0]);await page.waitForFunction(()=>window.__nightshift);
  const report=await page.evaluate(async()=>{
    const {game}=window.__nightshift;
    game.clearPreview();game.frame=()=>{};game.audio.setEnabled(false);
    const {maps,modes,vehicles}=await import("/src/data.js");
    const {nearestPointOnPath}=await import("/src/road-projection.js");
    const {flyoverEnd,flyoverHalfWidth,flyoverSurface}=await import("/src/flyover.js");
    const Vector3=game.camera.position.constructor;
    const rows=[];
    for(const map of maps){
      await game.warmCourse(map,"cruise");
      await game.start({mode:modes.find(m=>m.id==="cruise"),map,vehicle:vehicles.find(v=>v.name==="Vanta RS"),difficulty:"medium",color:"#426481"});
      const w=game.world,p=game.player;
      const wide=game.makeActor(vehicles.find(v=>v.kind==="monster"),"#707070",false,"Test truck");
      const bike=game.makeActor(vehicles.find(v=>v.kind==="bike"),"#707070",false,"Test bike");
      const {disposeVehicle}=await import("/src/vehicle.js");
      let attempts=0,worst=-Infinity,bridges=0;
      for(const road of w.shortcutRoads.filter(r=>r.elevated)){
        for(let i=1;i<road.points.length-2;i++){
          if(Math.min(road.heightProfile[i],road.heightProfile[i+1])<1.3)continue;
          const a=road.points[i],b=road.points[i+1],center=a.clone().lerp(b,.5);
          const dir=b.clone().sub(a).normalize(), normal=new Vector3(dir.z,0,-dir.x);
          for(const actor of [p,wide,bike])for(const side of [-1,1])for(const yaw of [0,.61,Math.PI/2]){
            const mesh=actor.mesh, turn=Math.atan2(-dir.x,-dir.z)+yaw;
            mesh.position.copy(center).addScaledVector(normal,side*(road.halfWidth+3.2));mesh.rotation.y=turn;
            actor.roadBranch=road;actor.roadHeight=road.heightProfile[i];actor.velocityX=normal.x*side*11;actor.velocityZ=normal.z*side*11;
            if(!w.constrainToRoad(actor) || actor.roadBranch!==road)throw Error(road.label+" lost its upper surface");
            game.alignActorToRoad(actor);
            const cs=Math.cos(turn),sn=Math.sin(turn);
            for(const pt of mesh.userData.footprint.points){
              const x=pt.x*mesh.scale.x,z=pt.z*mesh.scale.z;
              const hit=nearestPointOnPath({x:mesh.position.x+cs*x+sn*z,z:mesh.position.z-sn*x+cs*z},road.points,false);
              worst=Math.max(worst,hit.distance-road.halfWidth);
              if(hit.distance>road.halfWidth+.18)throw Error(road.label+" body hung over the edge by "+(hit.distance-road.halfWidth));
            }
            const outside=(actor.velocityX*normal.x+actor.velocityZ*normal.z)*side;
            if(outside>.001)throw Error(road.label+" kept outward velocity");
            // Driving back from a collision must move the car away from the rail.
            const before=nearestPointOnPath(mesh.position,road.points,false).distance;
            mesh.position.addScaledVector(normal,-side*.7);w.constrainToRoad(actor);
            if(nearestPointOnPath(mesh.position,road.points,false).distance>=before-.55)throw Error(road.label+" stuck on the parapet");
            attempts++;
          }
        }
        bridges++;
      }
      let axleSamples=0, moving=0;
      for(const crossing of w.crossings){
        const layout=w.flyovers.find(f=>f.stationIndex===crossing.stationIndex);
        const pos=new Vector3(), delta=new Vector3(), first=crossing.group.children[0].position.clone();
        w.update(.02,7.4,layout.mid,300,false); // Reduced camera motion
        if(first.distanceTo(crossing.group.children[0].position)>1)moving++;
        for(let t=0;t<25;t+=.17){
          crossing.update(t,layout.mid,300);crossing.group.updateMatrixWorld(true);
          for(const vehicle of crossing.group.children.filter(o=>o.visible)){
            for(const wheel of vehicle.userData.axles){
              wheel.pivot.getWorldPosition(pos);delta.copy(pos).sub(layout.mid);
              const along=delta.dot(layout.forward), across=Math.abs(delta.dot(layout.normal));
              if(across>flyoverHalfWidth-.13 || Math.abs(along)>flyoverEnd+.1)throw Error("Overpass tyre outside deck");
              if(Math.abs(pos.y-wheel.radius-flyoverSurface(along))>.12)throw Error("Overpass axle floats: "+[map.id,along,pos.y,wheel.radius]);
              axleSamples++;
            }
          }
        }
      }
      if(!attempts || !axleSamples || !moving)throw Error("Missing deck coverage "+map.id);
      rows.push({map:map.name,bridges,attempts,axleSamples,worstOverhang:+worst.toFixed(3)});
      disposeVehicle(wide.mesh);disposeVehicle(bike.mesh);game.stop();
    }
    return rows;
  });
  assert.equal(report.length,4);console.log("DECK CONTACT PASS",JSON.stringify(report));
}finally{await browser?.close();await server.close();}
