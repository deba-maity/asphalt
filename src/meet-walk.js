// Movement stays optional. Releasing the controls lets the driver finish the approach.
export function meetWalkControls(canvas,signal,available){
  const keys=new Set(),stick={x:0,z:0},input={x:0,z:0,run:false};
  const bindings=new Set(["KeyW","KeyA","KeyS","KeyD","ArrowUp","ArrowDown","ArrowLeft","ArrowRight","ShiftLeft","ShiftRight"]);
  const options={capture:true,signal};
  let pointer=null;
  const clear=()=>{keys.clear();stick.x=stick.z=0;pointer=null;};
  window.addEventListener("keydown",event=>{
    if(!available() || !bindings.has(event.code))return;
    keys.add(event.code);event.preventDefault();event.stopImmediatePropagation();
  },options);
  window.addEventListener("keyup",event=>keys.delete(event.code),options);
  window.addEventListener("blur",clear,{signal});
  canvas.addEventListener("pointerdown",event=>{
    if(!available() || event.button!==0)return;
    pointer={id:event.pointerId,x:event.clientX,y:event.clientY};canvas.setPointerCapture(event.pointerId);
  },{signal});
  canvas.addEventListener("pointermove",event=>{
    if(event.pointerId!==pointer?.id)return;
    stick.x=Math.max(-1,Math.min(1,(event.clientX-pointer.x)/54));
    stick.z=Math.max(-1,Math.min(1,(event.clientY-pointer.y)/54));
  },{signal});
  for(const name of ["pointerup","pointercancel","lostpointercapture"])canvas.addEventListener(name,clear,{signal});
  return ()=>{
    input.x=Number(keys.has("KeyD")||keys.has("ArrowRight"))-Number(keys.has("KeyA")||keys.has("ArrowLeft"))+stick.x;
    input.z=Number(keys.has("KeyS")||keys.has("ArrowDown"))-Number(keys.has("KeyW")||keys.has("ArrowUp"))+stick.z;
    input.run=keys.has("ShiftLeft")||keys.has("ShiftRight");
    return input;
  };
}
