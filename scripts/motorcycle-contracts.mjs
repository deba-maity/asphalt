import assert from "node:assert/strict";
import {chromium} from "playwright";
import {createServer} from "vite";

const server=await createServer({logLevel:"error",server:{host:"127.0.0.1",port:0,watch:null,hmr:false}});
await server.listen();
let browser;
try{
  browser=await chromium.launch({args:process.platform==="win32"?["--use-angle=d3d11"]:["--use-angle=swiftshader","--enable-unsafe-swiftshader"]});
  const page=await browser.newPage();
  await page.route("**/rider-studio",route=>route.fulfill({contentType:"text/html",body:"<main></main>"}));
  await page.goto(new URL("rider-studio",server.resolvedUrls.local[0]).href);
  const report=await page.evaluate(async()=>{
    const {Group,Vector3,Raycaster}=await import("/node_modules/three/build/three.module.js");
    const {vehicles}=await import("/src/data.js");
    const {createVehicle,disposeVehicle,alignVehicleToSurface,animateVehicle,loadVehicleDetail}=await import("/src/vehicle.js");
    const {motorcyclePerformance}=await import("/src/motorcycle-performance.js");
    const {getawayPerformer}=await import("/src/getaway-cast.js");
    const scene=new Group(),a=new Vector3(),b=new Vector3();
    const driver=await getawayPerformer("driver"),guest=await getawayPerformer("jules");
    scene.add(driver.root,guest.root);
    const bikes=[],soles=[driver,guest].map(actor=>["L","R"].map(side=>{
      const foot=actor.bones["Bip01"+side+"Foot"],sole=foot.getWorldPosition(new Vector3());
      sole.y=0;sole.z+=.085;return foot.worldToLocal(sole);
    }));
    const ray=new Raycaster(),down=new Vector3(0,-1,0);
    for(const spec of vehicles.filter(spec=>spec.kind==="bike")){
      await loadVehicleDetail(spec);
      const bike=createVehicle(spec,spec.color),rig=bike.userData.rider;
      scene.add(bike);alignVehicleToSurface(bike,0);
      const motion=motorcyclePerformance(bike);
      for(let i=0;i<36;i++)animateVehicle(bike,0,false,i/30,0,false,false,1/30);
      const seat=rig.hips.getWorldPosition(a).y;
      let highest=0,maxGrip=0,maxSeatGap=0,pegGap=0,hardwareGap=0;
      for(let i=0;i<=36;i++){
        motion.perform(driver,false,i/36,i/12);
        highest=Math.max(highest,driver.bones.Bip01RFoot.getWorldPosition(a).y);
      }
      const parkedAnkle=driver.bones.Bip01LFoot.getWorldPosition(a).y;
      const data=bike.userData,body=data.bikeParts.bodies[0];
      const seats=[[driver,data.footrest,body],[guest,data.rearFootrest,data.passengerPegHardware??body]];
      for(const [,peg,hardware] of seats){
        hardware.updateWorldMatrix(true,true);
        for(const side of [-1,1]){
          data.leanRig.localToWorld(a.set(side*peg[0],peg[1],peg[2]));a.y+=.035;
          ray.set(a,down);const hit=ray.intersectObject(hardware,true)[0];
          hardwareGap=Math.max(hardwareGap,hit?Math.abs(hit.distance-.035):1);
        }
      }
      for(const [speed,steer,boost,brake] of [[9,-.5,false,false],[28,.65,true,false],[18,-.3,false,true]]){
        for(let i=0;i<45;i++)animateVehicle(bike,speed,boost,4+i/30,steer,brake,false,1/30);
        motion.perform(driver,false,1,6);motion.perform(guest,true,1,6);
        for(const [i,side] of ["L","R"].entries()){
          const palm=driver.bones["Bip01"+side+"Hand"].getWorldPosition(a);
          palm.lerp(driver.bones["Bip01"+side+"Finger2"].getWorldPosition(b),.67);
          const error=palm.distanceTo(rig.arms[i].glove.getWorldPosition(b));
          maxGrip=Math.max(maxGrip,error);
          for(const [j,[actor,peg]] of seats.entries()){
            const sole=actor.bones["Bip01"+side+"Foot"].localToWorld(a.copy(soles[j][i]));
            data.leanRig.localToWorld(b.set((i?1:-1)*peg[0],peg[1],peg[2]));
            pegGap=Math.max(pegGap,sole.distanceTo(b));
          }
        }
        rig.frame.worldToLocal(driver.bones.Bip01Pelvis.getWorldPosition(a));
        rig.frame.worldToLocal(guest.bones.Bip01Pelvis.getWorldPosition(b));
        maxSeatGap=Math.max(maxSeatGap,Math.abs(b.x-a.x));
      }
      motion.perform(guest,true,0,10);motion.perform(driver,false,0,11);
      const ground=driver.bones.Bip01Pelvis.getWorldPosition(a);
      const dismountGap=Math.abs(ground.x-motion.stand(false,-1,b).x);
      const reverseFeet=["L","R"].map(()=>({low:1,high:0,planted:0,slip:0}));
      const lastStep=[null,null];
      for(let i=0;i<145;i++){
        bike.position.z+=.96/60;
        animateVehicle(bike,-.96,false,12+i/60,0,false,false,1/60);
        motion.perform(driver,false,1,12+i/60);
        for(const [j,side] of ["L","R"].entries()){
          const foot=driver.bones["Bip01"+side+"Foot"].getWorldPosition(a),row=reverseFeet[j];
          const stance=rig.backFeet[j].lift<.001;
          if(i>60){
            row.low=Math.min(row.low,foot.y);row.high=Math.max(row.high,foot.y);
            if(stance && lastStep[j].stance){
              row.planted++;row.slip=Math.max(row.slip,Math.abs(foot.z-lastStep[j].z));
            }
          }
          lastStep[j]={stance,z:foot.z};
        }
      }
      bike.position.z=0;
      let slopeError=0;
      for(const [sx,sz] of [[.14,-.08],[-.17,.11]]){
        alignVehicleToSurface(bike,1.7,sx,sz);
        for(let i=0;i<45;i++)animateVehicle(bike,0,false,12+i/30,0,false,false,1/30);
        motion.perform(driver,false,1,14);
        const foot=driver.bones.Bip01LFoot.getWorldPosition(a);
        slopeError=Math.max(slopeError,Math.abs(foot.y-(1.7+sx*foot.x+sz*foot.z+.085)));
      }
      bikes.push({id:spec.id,clearance:highest-seat,parkedAnkle,maxGrip,maxSeatGap,pegGap,hardwareGap,dismountGap,slopeError,reverseFeet});
      disposeVehicle(bike);
    }
    const walks=[];
    for(const actor of [driver,guest]){
      actor.root.scale.setScalar(1);actor.root.quaternion.identity();actor.root.position.set(0,0,0);
      let previous=null,planted=0,swing=0,turnDrift=0,stepsAtStop=0,stepsAtRest=0;
      const silent=actor.footfall.count;
      for(let i=0;i<=180;i++){
        const t=i/30,distance=Math.min(t,3.2)*1.45;
        actor.root.position.z=distance;actor.root.rotation.y=Math.min(Math.max(t-3.2,0),.8)*1.6;
        const facing=actor.root.rotation.y;actor.pose(t,distance,t<3.2?1.45:0);
        turnDrift=Math.max(turnDrift,Math.abs(actor.root.rotation.y-facing));
        actor.bones.Bip01LFoot.getWorldPosition(a);
        if(previous!==null && t>.6 && t<3.15){
          const speed=(a.z-previous)*30;
          if(Math.abs(speed)<.27)planted++;
          if(speed>2.6)swing++;
        }
        previous=a.z;
        if(i===96)stepsAtStop=actor.footfall.count-silent;
        if(i===132)stepsAtRest=actor.footfall.count-silent;
      }
      walks.push({role:actor.role,planted,swing,turnDrift,stepsAtStop,pivotSteps:stepsAtRest-stepsAtStop,stepsAfter:actor.footfall.count-silent-stepsAtRest});
    }
    driver.dispose();guest.dispose();return {bikes,walks};
  });
  console.log(JSON.stringify(report));
  assert.ok(report.bikes.length>=10);
  for(const bike of report.bikes){
    const row=JSON.stringify(bike);
    assert.ok(bike.clearance>.085,"Boot must pass over the saddle "+row);
    assert.ok(bike.parkedAnkle>.06 && bike.parkedAnkle<.108,"The supporting boot must reach the pavement "+row);
    assert.ok(bike.maxGrip<.050,"Palm must remain on its handlebar "+row);
    assert.ok(bike.pegGap<.025 && bike.hardwareGap<.012,"Driver and passenger soles must rest on physical pegs through lean, acceleration and braking "+row);
    assert.ok(bike.maxSeatGap<.17,"Passenger must bank with the motorcycle "+row);
    assert.ok(bike.slopeError<.033,"The supporting boot must follow the sloping road "+row);
    for(const foot of bike.reverseFeet){
      assert.ok(foot.planted>=35 && foot.low<.105 && foot.high-foot.low>.049,"Both backing boots must take weight and swing clear "+row);
      assert.ok(foot.slip<.009,"The supporting boot must stay on the pavement while the bike rolls "+row);
    }
    assert.ok(bike.dismountGap<.095,"Dismount must finish beside the bike "+row);
  }
  for(const row of report.walks){
    assert.ok(row.planted>=13 && row.swing>=12,JSON.stringify(row));
    assert.ok(row.stepsAtStop>=4 && row.stepsAtStop<=8 && row.pivotSteps<=2 && row.stepsAfter===0,"Footsteps follow weight transfer and stop with the walker "+JSON.stringify(row));
    assert.ok(row.turnDrift<.001,"The gait must preserve world heading "+JSON.stringify(row));
  }
}finally{await browser?.close();await server.close();}
