import {MathUtils,Raycaster,Vector3} from "three";
import {photoGuides} from "./finish-photo.js";

// Photograph the current frame of a solo run. Only a gesture or resize
// redraws it; the race, audio and district animation remain paused.
export function openPhotoMode(host,game,done){
  const {camera,player,world,renderer}=game;
  const previous={position:camera.position.clone(),rotation:camera.quaternion.clone(),fov:camera.fov};
  const car=player.mesh,hull=car.userData.footprint,scale=car.scale.y;
  const height=MathUtils.clamp((hull?.top??1.5)*scale,.9,3.4);
  const radius=MathUtils.clamp((hull?.radius??2.5)*car.scale.x,1.18,5);
  const target=new Vector3().copy(car.position);target.y+=height*.49;
  const guides=photoGuides(world);
  const obstacles=world.visibilityCells.filter(({object,sphere})=>object.visible && sphere.distanceToPoint(target)<24 &&
    /wall|facade|building|frontage|kiosk|roadsideLots|pillar|flyover|parapet|outcrop|canyon/i.test(object.name)).map(cell=>cell.object);
  const ray=new Raycaster(),direction=new Vector3(),hits=[];
  let yaw=car.rotation.y+.64,pitch=.20,frame=0,drag,closed=false;
  const dialog=document.createElement("dialog");
  dialog.className="photo-mode";dialog.setAttribute("aria-label","Photo mode");
  dialog.innerHTML='<div class="photo-pan" aria-hidden="true"></div><header><div><small>Photo mode</small><strong></strong></div><button type="button" class="photo-back">Back to pause</button></header><footer><div class="photo-lenses" role="group" aria-label="Camera angle"><button data-lens="rear" aria-pressed="true">Rear</button><button data-lens="side" aria-pressed="false">Side</button><button data-lens="front" aria-pressed="false">Front</button></div><label class="photo-zoom">Distance<input type="range" min="0" max="100" value="50" aria-label="Camera distance"></label><button class="photo-save" type="button">Save photo</button><output class="photo-status" aria-live="polite"></output></footer>';
  dialog.querySelector("header strong").textContent=world.map.name;
  const pan=dialog.querySelector(".photo-pan"),zoom=dialog.querySelector("input");
  const status=dialog.querySelector("output");
  const cover=world.tunnelCover(player);
  function render(){
    frame=0;
    if(closed || game.displayLost || document.hidden)return;
    const angle=yaw-car.rotation.y,si=Math.sin(angle),co=Math.cos(angle);
    // Fit the actual body to the width of a portrait phone, including the
    // long side of an articulated or heavy vehicle viewed in profile.
    const halfTan=Math.tan(49*Math.PI/360)*camera.aspect;
    let fit=radius*2.85;
    for(const corner of hull?.points || []){
      const x=corner.x*car.scale.x,z=corner.z*car.scale.z;
      fit=Math.max(fit,(x*si+z*co)*Math.cos(pitch)+Math.abs(x*co-z*si)*1.15/halfTan);
    }
    const range=fit*(.60+.008*Number(zoom.value)),flat=range*Math.cos(pitch);
    camera.position.set(target.x+Math.sin(yaw)*flat,target.y+Math.sin(pitch)*range,target.z+Math.cos(yaw)*flat);
    camera.position.y=Math.max(car.position.y+.35,camera.position.y);
    if(cover>.5)camera.position.y=Math.min(camera.position.y,car.position.y+3.3);
    direction.subVectors(camera.position,target);
    ray.far=direction.length();ray.set(target,direction.normalize());hits.length=0;
    ray.intersectObjects(obstacles,false,hits);
    if(hits[0])camera.position.copy(target).addScaledVector(direction,Math.max(.7,hits[0].distance-.22));
    camera.fov=49;camera.lookAt(target);camera.updateProjectionMatrix();game.renderScene();
  }
  function request(){if(!closed && !frame)frame=requestAnimationFrame(render);}
  function select(lens){
    for(const button of dialog.querySelectorAll("[data-lens]"))
      button.setAttribute("aria-pressed",String(button.dataset.lens===lens));
  }
  function close(){
    if(closed)return;
    closed=true;cancelAnimationFrame(frame);
    window.removeEventListener("keydown",keys,true);
    window.removeEventListener("resize",request);
    host.classList.remove("taking-photo");
    for(const guide of guides)guide.visible=true;
    dialog.close();dialog.remove();
    camera.position.copy(previous.position);camera.quaternion.copy(previous.rotation);
    camera.fov=previous.fov;camera.updateProjectionMatrix();
    if(game.paused && game.world===world)game.renderScene();
    done();host.querySelector('[data-action="photo-mode"]')?.focus({preventScroll:true});
  }
  function keys(e){
    if(e.code==="Escape"){e.preventDefault();e.stopImmediatePropagation();if(!e.repeat)close();return;}
    if(e.target===zoom || !["ArrowLeft","ArrowRight","ArrowUp","ArrowDown"].includes(e.code))return;
    e.preventDefault();e.stopPropagation();select("");
    yaw+=e.code==="ArrowLeft"?-.11:e.code==="ArrowRight"?.11:0;
    pitch=MathUtils.clamp(pitch+(e.code==="ArrowUp"?.065:e.code==="ArrowDown"?-.065:0),-.13,1.03);request();
  }
  pan.addEventListener("pointerdown",e=>{
    if(drag || e.button!==0)return;
    pan.setPointerCapture(e.pointerId);drag={id:e.pointerId,x:e.clientX,y:e.clientY};
  });
  pan.addEventListener("pointermove",e=>{
    if(drag?.id!==e.pointerId)return;
    yaw-=(e.clientX-drag.x)*.009;pitch=MathUtils.clamp(pitch+(e.clientY-drag.y)*.007,-.13,1.03);
    drag.x=e.clientX;drag.y=e.clientY;select("");request();
  });
  pan.addEventListener("lostpointercapture",()=>{drag=null;});
  for(const button of dialog.querySelectorAll("[data-lens]"))button.addEventListener("click",()=>{
    const lens=button.dataset.lens;
    yaw=car.rotation.y+({rear:.64,side:Math.PI/2,front:Math.PI+.56}[lens]);pitch=lens==="side"?.14:.20;
    select(lens);request();
  });
  zoom.addEventListener("input",request);
  dialog.querySelector(".photo-back").addEventListener("click",close);
  dialog.addEventListener("cancel",e=>{e.preventDefault();close();});
  dialog.querySelector(".photo-save").addEventListener("click",()=>{
    if(game.displayLost){status.textContent="Waiting for the display to return.";return;}
    try{
      cancelAnimationFrame(frame);render();
      const a=document.createElement("a");a.download="apex-alibi-"+world.map.id+"-"+new Date().toISOString().replace(/[:.]/g,"-")+".jpg";
      a.href=renderer.domElement.toDataURL("image/jpeg",.94);
      dialog.append(a);a.click();a.remove();status.textContent="Photo ready in downloads.";
    }catch{status.textContent="This browser could not save the photo.";}
  });
  window.addEventListener("keydown",keys,true);
  window.addEventListener("resize",request);
  host.append(dialog);dialog.showModal();host.classList.add("taking-photo");
  for(const guide of guides)guide.visible=false;
  render();
  return {close};
}
