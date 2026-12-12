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
  const report=await page.evaluate(async passenger=>{
    const {Group,Vector3,Triangle,Raycaster}=await import("/node_modules/three/build/three.module.js");
    const {vehicles}=await import("/src/data.js");
    const {createVehicle,disposeVehicle,alignVehicleToSurface,animateVehicle,loadVehicleDetail,seatBikePassenger}=await import("/src/vehicle.js");
    const {passengerById}=await import("/src/street-meet.js");
    const {motorcyclePerformance}=await import("/src/motorcycle-performance.js");
    const {soloSpare}=await import("/src/riding-helmet.js");
    const {getawayPerformer}=await import("/src/getaway-cast.js");
    const scene=new Group(),a=new Vector3(),b=new Vector3();
    const driver=await getawayPerformer("driver"),guest=await getawayPerformer(passenger);
    scene.add(driver.root,guest.root);
    let coat;driver.body.traverse(n=>{if(n.isSkinnedMesh && n.material.name==="m014_body")coat=n;});
    const verts=Array.from({length:coat.geometry.attributes.position.count},()=>new Vector3());
    const tri=new Triangle(),point=new Vector3(),nearest=new Vector3(),normal=new Vector3(),delta=new Vector3(),indices=coat.geometry.index;
    function coatDistance(p){
      let gap=Infinity,signed=Infinity;
      for(let j=0;j<indices.count;j+=3){
        tri.set(verts[indices.getX(j)],verts[indices.getX(j+1)],verts[indices.getX(j+2)]);tri.closestPointToPoint(p,nearest);
        const d=nearest.distanceToSquared(p);
        if(d<gap){gap=d;signed=delta.subVectors(p,nearest).dot(tri.getNormal(normal));}
      }
      return [Math.sqrt(gap),signed];
    }
    const bikes=[],soles=[driver,guest].map(actor=>["L","R"].map(side=>{
      const foot=actor.bones["Bip01"+side+"Foot"],sole=foot.getWorldPosition(new Vector3());
      sole.y=0;sole.z+=.085;return foot.worldToLocal(sole);
    }));
    const ray=new Raycaster(),down=new Vector3(0,-1,0);
    for(const spec of vehicles.filter(spec=>spec.kind==="bike")){
      await loadVehicleDetail(spec);
      const bike=createVehicle(spec,spec.color),rig=bike.userData.rider;
      scene.add(bike);alignVehicleToSurface(bike,0);
      const spare=soloSpare(bike),rack=bike.userData.leanRig;
      const dock=rack.worldToLocal(spare.getWorldPosition(new Vector3()));
      rack.rotation.z=.43;
      const rackError=spare.getWorldPosition(a).distanceTo(rack.localToWorld(b.copy(dock)));
      if(rackError>.001)throw Error(spec.id+" left the spare behind when the solo bike banked");
      spare.removeFromParent();rack.rotation.z=0;
      seatBikePassenger(bike,passengerById(passenger));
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
      let helmetStep=0,parkSlip=0,palmGap=0,padGap=0,sunk=0,headGap=Infinity,helmetSeat=0;
      let deepest=null,liftGrip=0,secondGrip=0;
      const parked=new Vector3(),lastShell=new Vector3(),rim=new Vector3(),knuckle=new Vector3();
      function sampleGrip(time){
        motion.perform(driver,false,1,time);motion.perform(guest,true,1,time);
        driver.root.updateMatrixWorld(true);coat.skeleton.update();
        for(let i=0;i<verts.length;i++)coat.getVertexPosition(i,verts[i]).applyMatrix4(coat.matrixWorld);
        for(const side of ["L","R"]){
          const prefix="Bip01"+side;
          guest.bones[prefix+"Hand"].getWorldPosition(point).lerp(guest.bones[prefix+"Finger2"].getWorldPosition(b),.67);
          palmGap=Math.max(palmGap,coatDistance(point)[0]);
          for(let i=0;i<5;i++){
            const digit=prefix+"Finger"+i;
            guest.bones[digit+"2"].getWorldPosition(point);guest.bones[digit+"1"].getWorldPosition(b);
            point.addScaledVector(a.subVectors(point,b),.65);
            const [gap,signed]=coatDistance(point);padGap=Math.max(padGap,gap);
            if(-signed>sunk){sunk=-signed;deepest={side,finger:i,time,flinch:rig.startle,pressure:data.nitroPressure};}
          }
        }
      }
      for(let i=0;i<=120;i++){
        motion.perform(guest,true,i/120,1+i/60);
        const shell=guest.roadHelmet.getWorldPosition(a);
        if(!i)parked.copy(shell);else helmetStep=Math.max(helmetStep,lastShell.distanceTo(shell));
        if(i<=9)parkSlip=Math.max(parkSlip,parked.distanceTo(shell));
        lastShell.copy(shell);
        for(const side of ["L","R"]){
          const first=side==="R";
          if(i<(first?11:35) || i>61)continue;
          guest.bones["Bip01"+side+"Hand"].getWorldPosition(point);
          point.lerp(guest.bones["Bip01"+side+"Finger2"].getWorldPosition(knuckle),.67);
          guest.roadHelmet.localToWorld(rim.set(first?-.102:.102,first?-.045:-.058,first?.022:.025));
          if(first)liftGrip=Math.max(liftGrip,point.distanceTo(rim));
          else secondGrip=Math.max(secondGrip,point.distanceTo(rim));
        }
      }
      sampleGrip(3);
      const seats=[[driver,data.footrest,body],[guest,data.rearFootrest,data.passengerPegHardware??body]];
      for(const [,peg,hardware] of seats){
        hardware.updateWorldMatrix(true,true);
        for(const side of [-1,1]){
          data.leanRig.localToWorld(a.set(side*peg[0],peg[1],peg[2]));a.y+=.035;
          ray.set(a,down);const hit=ray.intersectObject(hardware,true)[0];
          hardwareGap=Math.max(hardwareGap,hit?Math.abs(hit.distance-.035):1);
        }
      }
      let startles=0,maxStartle=0,wasStartled=false,maxHold=0,settled=0;
      for(const [start,end,steer,boost,brake] of [[5,9,-.5,false,false],[9,28,.65,true,false],[28,15,-.3,false,true],[15,31,0,true,false]]){
        for(let i=0;i<60;i++){
          const fraction=i/59;
          data.nitroPressure=boost?Math.min(1,fraction*2):0;
          animateVehicle(bike,start+(end-start)*fraction,boost,4+i/30,steer,brake,false,1/30);
          const startled=rig.startle>.45;
          if(startled && !wasStartled)startles++;
          wasStartled=startled;maxStartle=Math.max(maxStartle,rig.startle);maxHold=Math.max(maxHold,rig.clutch);
          if(boost && i===10)sampleGrip(4+i/30);
        }
        if(boost)settled=Math.max(settled,rig.startle);
        sampleGrip(6);
        headGap=Math.min(headGap,driver.bones.Bip01Head.getWorldPosition(a).distanceTo(guest.bones.Bip01Head.getWorldPosition(b)));
        guest.bones.Bip01LEye.getWorldPosition(a).lerp(guest.bones.Bip01REye.getWorldPosition(b),.5);
        helmetSeat=Math.max(helmetSeat,a.distanceTo(guest.roadHelmet.getWorldPosition(b)));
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
      const glances=[],eyeTurns=[];
      for(const side of [-1,1]){
        rig.call={stem:passenger+"-pass-1",side,time:10};rig.callTime=10.55;
        motion.perform(driver,false,1,10.55);motion.perform(guest,true,1,10.55);
        const eye=guest.bones.Bip01LEye,forward=eye.quaternion.clone();
        rig.call.rivalPosition=new Vector3(side*3,0,2);rig.call.rivalEyeHeight=1.35;
        motion.perform(driver,false,1,10.55);motion.perform(guest,true,1,10.55);
        eyeTurns.push(eye.quaternion.angleTo(forward));
        guest.helmetSocket.getWorldDirection(a);
        glances.push(side*a.x);
      }
      rig.call=null;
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
      bikes.push({id:spec.id,clearance:highest-seat,parkedAnkle,maxGrip,maxSeatGap,pegGap,hardwareGap,dismountGap,slopeError,reverseFeet,
        helmetStep,parkSlip,liftGrip,secondGrip,palmGap,padGap,sunk,deepest,helmetSeat,headGap,startles,maxStartle,maxHold,settled,glances,eyeTurns});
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
  },process.env.RACE_PASSENGER||"jules");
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
    assert.ok(bike.parkSlip<.001 && bike.helmetStep<.061 && bike.helmetSeat<.079,"Helmet stays on the rack, follows the hands and seats against the skull "+row);
    assert.ok(bike.liftGrip<.036 && bike.secondGrip<.024,"Both palms must follow the rim while lifting the spare "+row);
    assert.ok(bike.headGap>.25 && bike.palmGap<.022 && bike.sunk<.0045 && bike.padGap<.012,"Passenger clears the driver's head and grips the actual jacket surface "+row);
    assert.ok(bike.startles===2 && bike.maxStartle>.94 && bike.settled<.02 && bike.maxHold>.88,"Each new boost startles once, followed by a sustained grip "+row);
    assert.ok(bike.glances.every(angle=>angle>.23),"Passenger must turn toward the rival on either side "+row);
    assert.ok(bike.eyeTurns.every(angle=>angle>.06 && angle<.19),"Both overtakes must shift the gaze within a natural eye range "+row);
  }
  for(const row of report.walks){
    assert.ok(row.planted>=13 && row.swing>=12,JSON.stringify(row));
    assert.ok(row.stepsAtStop>=4 && row.stepsAtStop<=8 && row.pivotSteps<=2 && row.stepsAfter===0,"Footsteps follow weight transfer and stop with the walker "+JSON.stringify(row));
    assert.ok(row.turnDrift<.001,"The gait must preserve world heading "+JSON.stringify(row));
  }
}finally{await browser?.close();await server.close();}
