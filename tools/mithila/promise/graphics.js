function graphicsSources(bytes){
  const [lines,programs,profiles]=JSON.parse(new TextDecoder().decode(bytes));
  function source(ranges){
    const text=[];
    for(let i=0;i<ranges.length;i+=2){
      const first=ranges[i],end=first+ranges[i+1];
      if(!(first>=0&&first<end&&end<=lines.length))throw Error('Invalid shader range.');
      for(let j=first;j<end;j++)text.push(lines[j]);
    }
    return text.join('');
  }
  const all=programs.map(([v,f,id])=>({id,read:()=>[source(v),source(f)]}));
  if(profiles)all.forPlace=place=>(profiles[place]||profiles.field).map(i=>all[i]);
  return all;
}

// Optional WebGL warm-up. Godot still supplies its own complete shader
// sources. Only an identical pair in this exact context can reuse work.
// Never replace a program with transform feedback or custom bindings.
function prepareGraphics(canvas,used=new Set()) {
  const gl=canvas.getContext('webgl2',{alpha:false,antialias:false,preserveDrawingBuffer:true});
  if(!gl)return null;
  const ext=gl.getExtension('KHR_parallel_shader_compile');
  const entries=new Set(),vertex=new Map(),fragment=new Map();
  const compiled=new WeakMap();
  let hits=0,closed=false;
  function drop(row){
    if(row.program)gl.deleteProgram(row.program);
    if(!row.vTaken)gl.deleteShader(row.vs);
    if(!row.fTaken)gl.deleteShader(row.fs);
    entries.delete(row);
  }
  function release(){
    closed=true;
    for(const row of entries)drop(row);
    vertex.clear();
    fragment.clear();
    return hits;
  }
  function start(v,f,id){
    const vs=gl.createShader(gl.VERTEX_SHADER),fs=gl.createShader(gl.FRAGMENT_SHADER);
    const program=gl.createProgram();
    if(!vs||!fs||!program){
      gl.deleteShader(vs);gl.deleteShader(fs);gl.deleteProgram(program);
      throw Error('Could not allocate a shader.');
    }
    const row={vs,fs,v,f,id,program};
    entries.add(row);
    gl.shaderSource(vs,v);
    gl.compileShader(vs);
    gl.shaderSource(fs,f);
    gl.compileShader(fs);
    gl.attachShader(program,vs);
    gl.attachShader(program,fs);
    gl.linkProgram(program);
    return row;
  }
  async function warm(sources,report){
    sources=sources.filter(s=>!s.id||!used.has(s.id));
    // Older Android WebViews have no completion query. Even there, give
    // the browser an input/paint opportunity after each blocking link.
    const limit=ext?Math.max(1,Math.min(4,(navigator.hardwareConcurrency||4)-1)):1;
    const waiting=new Set();
    let cursor=0,last=performance.now();
    while(!closed&&(cursor<sources.length||waiting.size)){
      if(gl.isContextLost()||performance.now()-last>90000)throw Error('Graphics preparation interrupted.');
      const until=performance.now()+6;
      while(cursor<sources.length&&waiting.size<limit&&performance.now()<until){
        const source=sources[cursor++];
        const [v,f]=source.read();
        waiting.add(start(v,f,source.id));
      }
      for(const row of waiting){
        if(ext&&!gl.getProgramParameter(row.program,ext.COMPLETION_STATUS_KHR))continue;
        last=performance.now();
        waiting.delete(row);
        if(!gl.getProgramParameter(row.program,gl.LINK_STATUS)||
           vertex.has(row.v)||fragment.has(row.f)){
          drop(row);
          continue;
        }
        vertex.set(row.v,row);
        fragment.set(row.f,row);
        compiled.set(row.vs,row);
        compiled.set(row.fs,row);
        row.v=row.f=null;
      }
      report(cursor-waiting.size,sources.length);
      if(cursor<sources.length||waiting.size)await new Promise(resolve=>setTimeout(resolve,ext?10:0));
    }
  }
  function take(context,type,source){
    if(closed||context!==gl)return null;
    const part=type===gl.VERTEX_SHADER?vertex:fragment;
    const row=part.get(source);
    if(!row)return null;
    part.delete(source);
    if(part===vertex){row.vTaken=true;return row.vs}
    row.fTaken=true;
    return row.fs;
  }
  function getProgram(context,program){
    if(closed||context!==gl||program.ramayanaFeedback)return null;
    const pair=gl.getAttachedShaders(program);
    if(pair?.length!==2)return null;
    const row=compiled.get(pair[0]);
    if(!row||!row.program||row!==compiled.get(pair[1]))return null;
    const ready=row.program;
    if(row.id)used.add(row.id);
    row.program=null;
    entries.delete(row);
    hits++;
    return ready;
  }
  return {warm,take,isCompiled:shader=>compiled.has(shader),getProgram,release};
}
