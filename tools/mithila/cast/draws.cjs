// Inspect the native WebGL draw stream of this local browser build.
// Collect sparse frame samples, keeping raw shader source out of the report.
module.exports=async page=>page.addInitScript(()=>{
 const GL=WebGL2RenderingContext.prototype, identifiers=new WeakMap(),programs=new WeakMap();
 const labels=[
  ['focus',/distance_m/],['skin',/pad_shadow/],['face',/eye_radius_scale|corneal_centre/],
  ['brocade',/needlework/],['hair',/undertone|combed/],['metal',/set_stones/],
  ['beads',/seed_relief/],['bands',/mobile_trim|trim/],['ground',/rama_feet/],
  ['crowd',/instance_custom|house_clock/],['panorama',/upper_sky/],
  ['room',/courtyard_map|light_direction|facade/],['print',/paint_vertices|vertex_dye/]
 ];
 const register=GL.shaderSource;
 GL.shaderSource=function(shader,code){
    const stage=this.getShaderParameter(shader,this.SHADER_TYPE)===this.VERTEX_SHADER?'v':'f';
    const tag=labels.find(([,rx])=>rx.test(code));
    identifiers.set(shader,[stage,code.length,tag?tag[0]:'',code.includes('#define MODE_RENDER_DEPTH')]);
    return register.call(this,shader,code);
 };
 let id=0, current=0,region=[0,0],on=false,frame=null,next=0;
 const report={programs:{},frames:[]};
 const attach=GL.attachShader;
 GL.attachShader=function(program,shader){
   if(!programs.has(program))programs.set(program,++id);
   const key=programs.get(program);
   (report.programs[key]??=[]).push(identifiers.get(shader));
   return attach.call(this,program,shader);
 };
 const use=GL.useProgram;
 GL.useProgram=function(program){
   current=programs.get(program)||0;
   return use.call(this,program);
 };
 const view=GL.viewport;
 GL.viewport=function(x,y,w,h){
   region=[w,h];
   return view.call(this,x,y,w,h);
 };
 const calls=['drawArrays','drawElements','drawArraysInstanced','drawElementsInstanced','drawRangeElements'];
 for(const kind of calls){
   const draw=GL[kind];
   if(!draw)continue;
   const k=kind.startsWith('drawArrays')?2:kind==='drawRangeElements'?3:1;
   const copies=kind.endsWith('Instanced');
   GL[kind]=function(...args){
     if(on)frame.commands.push([current,region[0],region[1],args[0],args[k],copies?args[args.length-1]:1]);
     return draw.apply(this,args);
   };
 }
 function begin(stamp){
   if(on&&frame.commands.length>24)report.frames.push(frame);
   on=false;
   const s=window.ramayanaInputState;
   if(stamp>=next&&s?.scene&&report.frames.length<450){
     next=stamp+348;
     on=true;
     frame={t:Math.round(stamp),place:s.scene,line:s.line,part:s.part,commands:[]};
   }
   requestAnimationFrame(begin);
 }
 requestAnimationFrame(begin);
 window.mithilaDrawReport=()=>report;
});