import * as THREE from "three";

const minX=-8.2,maxX=7.4,minZ=-7.05,maxZ=6.8,step=.4;
const width=Math.floor((maxX-minX)/step)+1,height=Math.floor((maxZ-minZ)/step)+1;
const directions=[[1,0],[-1,0],[0,1],[0,-1],[1,1],[-1,1],[1,-1],[-1,-1]];

// Round safe corners while leaving enough room for the actor's shoulders.
export function walkingRoute(corners,clear,maxRadius=.32){
  const curve=new THREE.CurvePath();
  let last=corners[0];
  for(let i=1;i<corners.length-1;i++){
    const c=corners[i],before=corners[i-1],after=corners[i+1];
    const radius=Math.min(maxRadius,c.distanceTo(before)*.29,c.distanceTo(after)*.29);
    const left=c.clone().lerp(before,radius/Math.max(.001,c.distanceTo(before)));
    const right=c.clone().lerp(after,radius/Math.max(.001,c.distanceTo(after)));
    const bend=new THREE.QuadraticBezierCurve3(left,c,right);
    const sample=bend.getPoints(5);
    if(sample.every((p,j)=>!j || clear(sample[j-1],p))){
      curve.add(new THREE.LineCurve3(last,left));curve.add(bend);last=right;
    }else{curve.add(new THREE.LineCurve3(last,c));last=c;}
  }
  curve.add(new THREE.LineCurve3(last,corners.at(-1)));
  return curve;
}

// Both the controllable walker and the boarding performance use the same floor.
export function meetFloor(blocks){
  function open(x,z){return x>=minX && x<=maxX && z>=minZ && z<=maxZ &&
    blocks.every(b=>x<b[0]||x>b[1]||z<b[2]||z>b[3]);}
  const clear=(a,b,free)=>{
    const n=Math.max(1,Math.ceil(a.distanceTo(b)/.13));
    for(let j=1;j<=n;j++){
      const x=a.x+(b.x-a.x)*j/n,z=a.z+(b.z-a.z)*j/n;
      if(!open(x,z) || free && !free(x,z))return false;
    }
    return true;
  };
  const point=(x,z)=>new THREE.Vector3(x,0,z);
  const cells=Array.from({length:width*height},(_,id)=>point(minX+(id%width)*step,minZ+Math.floor(id/width)*step));
  const grid=id=>cells[id];
  function nearby(p,free){
    let best=-1,distance=Infinity;
    const cx=Math.round((p.x-minX)/step),cz=Math.round((p.z-minZ)/step);
    for(let x=cx-2;x<=cx+2;x++)for(let z=cz-2;z<=cz+2;z++){
      if(x<0||x>=width||z<0||z>=height)continue;
      const id=z*width+x,q=grid(id),d=q.distanceToSquared(p);
      if(d<distance && open(q.x,q.z) && clear(p,q,free)){distance=d;best=id;}
    }
    return best;
  }
  function route(from,to,free){
    const a=point(from.x,from.z),b=point(to.x,to.z);
    if(!open(b.x,b.z) || free && !free(b.x,b.z))return null;
    if(!open(a.x,a.z)){
      // A conversation can leave the walk mark in the clearance margin
      // around the bar or a stool. Walk the few centimetres back into the
      // aisle before ordinary pathfinding instead of losing the whole walk.
      const exits=[];
      for(const [left,right,back,front] of blocks){
        if(a.x<left || a.x>right || a.z<back || a.z>front)continue;
        exits.push(point(left-.01,a.z),point(right+.01,a.z),point(a.x,back-.01),point(a.x,front+.01));
      }
      exits.sort((p,q)=>p.distanceToSquared(a)-q.distanceToSquared(a));
      for(const exit of exits){
        if(exit.distanceTo(a)>.42 || !open(exit.x,exit.z) || free && !free(exit.x,exit.z))continue;
        const onward=route(exit,b,free);
        if(!onward)continue;
        const path=new THREE.CurvePath();
        path.add(new THREE.LineCurve3(a,exit));
        for(const segment of onward.curves)path.add(segment);
        return path;
      }
      return null;
    }
    let corners=[a,b];
    if(!clear(a,b,free)){
      const start=nearby(a,free),end=nearby(b,free);if(start<0||end<0)return null;
      const queue=[start],parents=new Map([[start,-1]]);
      for(let n=0;n<queue.length && !parents.has(end);n++){
        const here=queue[n],cur=grid(here),ix=here%width,iz=Math.floor(here/width);
        for(const [dx,dz] of directions){
          const x=ix+dx,z=iz+dz,id=z*width+x;
          if(x<0||z<0||x>=width||z>=height||parents.has(id))continue;
          const next=grid(id);if(!clear(cur,next,free))continue;
          parents.set(id,here);queue.push(id);
        }
      }
      if(!parents.has(end))return null;
      const ordered=[b];for(let id=end;id!==-1;id=parents.get(id))ordered.push(grid(id));ordered.push(a);ordered.reverse();
      corners=[a];let n=0;
      while(n<ordered.length-1){let j=ordered.length-1;while(j>n+1&&!clear(ordered[n],ordered[j],free))j--;corners.push(ordered[j]);n=j;}
    }
    return walkingRoute(corners,(x,y)=>clear(x,y,free));
  }
  return {open,route};
}
