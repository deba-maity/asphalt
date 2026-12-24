// Estimates of live WebGL storage requested through the page. These exclude
// driver padding, shader binaries, staging copies and the browser compositor.
// Enable separately from ordinary frame timing because this observes binds.
module.exports=page=>page.addInitScript(()=>{
  const gl=WebGL2RenderingContext.prototype;
  const buffers=new WeakMap(),textures=new WeakMap(),surfaces=new WeakMap();
  const bindings=new Map();
  const totals={buffers:0,textures:0,surfaces:0,peak:0};
  let unit=gl.TEXTURE0,renderbuffer=null;
  function assign(table,type,key,size){
    if(!key||!Number.isFinite(size))return;
    totals[type]+=size-(table.get(key)||0);
    table.set(key,size);
    totals.peak=Math.max(totals.peak,totals.buffers+totals.textures+totals.surfaces);
  }
  function observe(name,fn){
    const prior=gl[name];
    if(!prior)return;
    gl[name]=function(...args){
      const result=prior.apply(this,args);
      fn(...args);
      return result;
    };
  }
  const bpp=new Map();
  function bytes(n,formats){
    for(const key of formats.split(' '))if(gl[key]!==undefined)bpp.set(gl[key],n);
  }
  bytes(1,'RED R8 R8UI R8I ALPHA LUMINANCE STENCIL_INDEX8');
  bytes(2,'RG RG8 RG8UI RG8I R16F R16UI R16I RGBA4 RGB565 RGB5_A1 DEPTH_COMPONENT16');
  bytes(3,'RGB RGB8 SRGB8');
  bytes(4,'RGBA RGBA8 SRGB8_ALPHA8 DEPTH_COMPONENT24 DEPTH_COMPONENT32F DEPTH24_STENCIL8 RG16F R32F R32UI R32I');
  bytes(6,'RGB16F');
  bytes(8,'RGBA16F RG32F DEPTH32F_STENCIL8');
  bytes(12,'RGB32F');
  bytes(16,'RGBA32F RGBA32UI RGBA32I');
  const formatSize=format=>bpp.get(format)||4;
  const texture=target=>bindings.get(unit+'-'+target);
  function allocate(target,mips,format,w,h,d=1){
    const isFace=target>=gl.TEXTURE_CUBE_MAP_POSITIVE_X&&target<=gl.TEXTURE_CUBE_MAP_NEGATIVE_Z;
    if(isFace)target=gl.TEXTURE_CUBE_MAP;
    let size=0;
    for(let i=0;i<mips;i++){
      size+=w*h*d*formatSize(format)*(target===gl.TEXTURE_CUBE_MAP?6:1);
      w=Math.max(w>>1,1);h=Math.max(h>>1,1);
      if(target===gl.TEXTURE_3D)d=Math.max(d>>1,1);
    }
    assign(textures,'textures',texture(target),size);
  }
  observe('activeTexture',n=>unit=n);
  observe('bindTexture',(target,value)=>bindings.set(unit+'-'+target,value));
  observe('deleteTexture',obj=>assign(textures,'textures',obj,0));
  observe('texStorage2D',allocate);
  observe('texStorage3D',allocate);
  observe('texImage2D',(target,level,format,w,h,...rest)=>{
    if(level!==0)return;
    if(rest.length===1)allocate(target,1,format,rest[0]?.width,rest[0]?.height);
    else allocate(target,1,format,w,h);
  });
  observe('texImage3D',(target,level,format,w,h,d)=>{if(!level)allocate(target,1,format,w,h,d)});
  observe('bindBuffer',(target,obj)=>bindings.set(target,obj));
  observe('bufferData',(target,payload,usage,offset=0,count=0)=>{
    const size=typeof payload==='number'?payload:count?count*payload.BYTES_PER_ELEMENT:
      payload?.byteLength-offset*(payload?.BYTES_PER_ELEMENT||1);
    assign(buffers,'buffers',bindings.get(target),size);
  });
  observe('deleteBuffer',obj=>assign(buffers,'buffers',obj,0));
  observe('bindRenderbuffer',(target,obj)=>renderbuffer=obj);
  observe('renderbufferStorage',(target,format,w,h)=>assign(surfaces,'surfaces',renderbuffer,w*h*formatSize(format)));
  observe('renderbufferStorageMultisample',(target,samples,format,w,h)=>assign(surfaces,'surfaces',renderbuffer,w*h*formatSize(format)*Math.max(1,samples)));
  observe('deleteRenderbuffer',obj=>assign(surfaces,'surfaces',obj,0));
  window.ramayanaAllocations=()=>({...totals});
});
