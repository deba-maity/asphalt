// The live range keeps its native keyboard/accessibility semantics. Touch
// capture lets one thumb steer while a different pointer owns brake or nitro.
export function bindThumbSteering(input,game){
  let pointer=null;
  function set(raw){
    const value=Math.max(-1,Math.min(1,raw));
    game.touch.steerAxis=Math.abs(value)<.07?0:Math.sign(value)*(Math.abs(value)-.07)/.93;
    input.value=String(Math.round(value*100));
    input.setAttribute("aria-valuetext",Math.abs(value)<.07?"Straight":Math.round(Math.abs(value)*100)+"% "+(value<0?"left":"right"));
  }
  function read(e){
    const rect=input.getBoundingClientRect(),inset=18;
    set(2*(e.clientX-rect.left-inset)/Math.max(1,rect.width-2*inset)-1);
  }
  function release(){
    const previous=pointer;pointer=null;set(0);
    if(previous!=null && input.hasPointerCapture(previous))input.releasePointerCapture(previous);
  }
  input.addEventListener("pointerdown",e=>{
    if(pointer!=null || !game.running || game.paused)return;
    e.preventDefault();pointer=e.pointerId;input.setPointerCapture(pointer);game.touch.active=true;read(e);
  });
  input.addEventListener("pointermove",e=>{if(e.pointerId===pointer){e.preventDefault();read(e);}});
  for(const event of ["pointerup","pointercancel","lostpointercapture"])
    input.addEventListener(event,e=>{if(e.pointerId===pointer)release();});
  input.addEventListener("input",()=>{if(game.running && !game.paused)set(Number(input.value)/100);});
  input.addEventListener("keyup",release);input.addEventListener("blur",release);
  return release;
}
