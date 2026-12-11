// The dressed cast uses a custom shoulder and neck below the original head.
// Cut the photographic mesh to the existing garment seam. Match positions
// and skin weights there so neck movement cannot open a crack between rigs.
export function fitNeckline(doc,primitive,wardrobe,buffer){
  const source=primitive.getAttribute("POSITION"),live=wardrobe.getAttribute("POSITION");
  const height=live.getMin([])[2];
  if(source.getMin([])[2]>=height-.005)return;
  const liveUV=wardrobe.getAttribute("TEXCOORD_0");
  const liveIndices=wardrobe.getIndices().getArray(),edges=[];
  for(let i=0;i<liveIndices.length;i+=3){
    const row=liveIndices.subarray(i,i+3);
    const seam=[...row].filter(k=>Math.abs(live.getElement(k,[])[2]-height)<.003);
    if(seam.length===2 && seam[0]!==seam[1]){
      const [a,b]=seam;
      edges.push({a,b,start:live.getElement(a,[]),end:live.getElement(b,[]),uvA:liveUV.getElement(a,[]),uvB:liveUV.getElement(b,[])});
    }
  }
  if(!edges.length)throw Error("Dressed head has no fitted neck edge");
  const interpolate=(a,b,t)=>a.map((v,i)=>v+(b[i]-v)*t);
  function bestEdge(p,uv){
    let score=Infinity,best;
    for(const e of edges){
      const dx=e.end[0]-e.start[0],dy=e.end[1]-e.start[1];
      const t=Math.max(0,Math.min(1,((p[0]-e.start[0])*dx+(p[1]-e.start[1])*dy)/(dx*dx+dy*dy||1)));
      const q=interpolate(e.start,e.end,t),coord=interpolate(e.uvA,e.uvB,t);
      const d=(p[0]-q[0])**2+(p[1]-q[1])**2+25*((uv[0]-coord[0])**2+(uv[1]-coord[1])**2);
      if(d<score){score=d;best={...e,t,p:q};}
    }
    return best;
  }
  const refs=[],indices=[],known=new Map();
  const z=k=>source.getElement(k,[])[2];
  function vertex(a,b=a){
    if(a>b)[a,b]=[b,a];
    const key=a+"/"+b;
    if(known.has(key))return known.get(key);
    const index=refs.length,t=a===b?0:(height-z(a))/(z(b)-z(a));
    const uv=primitive.getAttribute("TEXCOORD_0");
    const p=interpolate(source.getElement(a,[]),source.getElement(b,[]),t);
    const atEdge=Math.abs(p[2]-height)<.003;
    const seam=atEdge?bestEdge(p,interpolate(uv.getElement(a,[]),uv.getElement(b,[]),t)):null;
    refs.push({a,b,t,seam});known.set(key,index);return index;
  }
  const input=primitive.getIndices().getArray();
  for(let i=0;i<input.length;i+=3){
    const face=input.subarray(i,i+3),poly=[];
    for(let n=0;n<3;n++){
      const a=face[n],b=face[(n+1)%3],inside=z(a)>=height;
      if(inside)poly.push(vertex(a));
      if(inside!==(z(b)>=height))poly.push(vertex(a,b));
    }
    for(let j=1;j<poly.length-1;j++)indices.push(poly[0],poly[j],poly[j+1]);
  }
  function skin({a,b,t,seam}){
    const p=seam?wardrobe:primitive;
    if(seam)({a,b,t}=seam);
    const weights=new Map(),joints=p.getAttribute("JOINTS_0"),blend=p.getAttribute("WEIGHTS_0");
    for(const [id,fraction] of [[a,1-t],[b,t]]){
      const js=joints.getElement(id,[]),ws=blend.getElement(id,[]);
      for(let n=0;n<4;n++)weights.set(js[n],(weights.get(js[n])||0)+ws[n]*fraction);
    }
    const strongest=[...weights].sort((a,b)=>b[1]-a[1]).slice(0,4);
    while(strongest.length<4)strongest.push([0,0]);
    const total=strongest.reduce((sum,row)=>sum+row[1],0)||1;
    return [strongest.map(row=>row[0]),strongest.map(row=>row[1]/total)];
  }
  const fitted=refs.map(skin);
  function replace(owner,name,attribute,isDelta){
    const ArrayType=attribute.getArray().constructor;
    const out=new ArrayType(refs.length*attribute.getElementSize());
    const result=doc.createAccessor(attribute.getName()).setType(attribute.getType()).setArray(out)
      .setNormalized(attribute.getNormalized()).setBuffer(buffer).setSparse(isDelta);
    for(const [i,r] of refs.entries()){
      let value;
      if(!isDelta && name==="JOINTS_0")value=fitted[i][0];
      else if(!isDelta && name==="WEIGHTS_0")value=fitted[i][1];
      else if(!isDelta && name==="POSITION" && r.seam)value=r.seam.p;
      else value=interpolate(attribute.getElement(r.a,[]),attribute.getElement(r.b,[]),r.t);
      if(name==="NORMAL" && !isDelta){const length=Math.hypot(...value)||1;value=value.map(x=>x/length);}
      result.setElement(i,value);
    }
    owner.setAttribute(name,result);attribute.dispose();
  }
  for(const name of primitive.listSemantics())replace(primitive,name,primitive.getAttribute(name),false);
  for(const target of primitive.listTargets())for(const name of target.listSemantics())replace(target,name,target.getAttribute(name),true);
  const old=primitive.getIndices();
  primitive.setIndices(doc.createAccessor().setType("SCALAR").setArray(new Uint16Array(indices)).setBuffer(buffer));
  old.dispose();
}
