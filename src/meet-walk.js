export function meetWalkControls(canvas,signal,available,tap){
  const keys=new Set(),stick={x:0,z:0},input={x:0,z:0,run:false,lookX:0,lookY:0};
  const bindings=new Set(["KeyW","KeyA","KeyS","KeyD","ArrowUp","ArrowDown","ArrowLeft","ArrowRight","ShiftLeft","ShiftRight"]);
  const options={capture:true,signal};
  let pointer=null,orbit=null,lookX=0,lookY=0;
  const clear=()=>{keys.clear();stick.x=stick.z=lookX=lookY=0;pointer=orbit=null;};
  window.addEventListener("keydown",event=>{
    if(!available() || !bindings.has(event.code))return;
    keys.add(event.code);event.preventDefault();event.stopImmediatePropagation();
  },options);
  window.addEventListener("keyup",event=>keys.delete(event.code),options);
  window.addEventListener("blur",clear,{signal});
  document.addEventListener("visibilitychange",()=>{if(document.hidden)clear();},{signal});
  canvas.addEventListener("pointerdown",event=>{
    if(!available())return;
    const point={id:event.pointerId,x:event.clientX,y:event.clientY};
    if(event.button===2 || (event.pointerType==="touch" && pointer && !orbit)){
      orbit=point;
      if(pointer && event.pointerType==="touch"){pointer.usedForLook=true;stick.x=stick.z=0;}
    }else if(event.button===0 && !pointer)pointer=point;
    else return;
    canvas.setPointerCapture(event.pointerId);
  },{signal});
  canvas.addEventListener("contextmenu",e=>{if(available())e.preventDefault();},{signal});
  canvas.addEventListener("pointermove",event=>{
    if(event.pointerId===orbit?.id){
      lookX+=(event.clientX-orbit.x)*.0053;lookY+=(event.clientY-orbit.y)*.0043;
      orbit.x=event.clientX;orbit.y=event.clientY;return;
    }
    if(event.pointerId!==pointer?.id || pointer.usedForLook)return;
    stick.x=Math.max(-1,Math.min(1,(event.clientX-pointer.x)/54));
    stick.z=Math.max(-1,Math.min(1,(event.clientY-pointer.y)/54));
  },{signal});
  canvas.addEventListener("pointerup",e=>{
    if(pointer?.id===e.pointerId && !pointer.usedForLook && Math.hypot(e.clientX-pointer.x,e.clientY-pointer.y)<8){
      const r=canvas.getBoundingClientRect(),scale=Math.min(r.width/canvas.width,r.height/canvas.height);
      const w=canvas.width*scale,h=canvas.height*scale,x=(e.clientX-r.left-(r.width-w)/2)/w,y=(e.clientY-r.top-(r.height-h)/2)/h;
      if(x>=0 && x<=1 && y>=0 && y<=1)tap?.(x*2-1,1-y*2);
    }
  },{signal});
  for(const name of ["pointerup","pointercancel","lostpointercapture"])canvas.addEventListener(name,event=>{
    if(event.pointerId===pointer?.id){pointer=null;stick.x=stick.z=0;}
    if(event.pointerId===orbit?.id)orbit=null;
  },{signal});
  return ()=>{
    input.x=Number(keys.has("KeyD")||keys.has("ArrowRight"))-Number(keys.has("KeyA")||keys.has("ArrowLeft"))+stick.x;
    input.z=Number(keys.has("KeyS")||keys.has("ArrowDown"))-Number(keys.has("KeyW")||keys.has("ArrowUp"))+stick.z;
    input.run=keys.has("ShiftLeft")||keys.has("ShiftRight");
    input.lookX=lookX;input.lookY=lookY;lookX=lookY=0;
    return input;
  };
}
