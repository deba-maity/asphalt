// Keep the surveyed trees and shop footprints, and reserve the approach to each door.
import {districtCourse} from "../src/course-shape.js";
import {roadProjection} from "../src/road-projection.js";

export function finishParcels(map,layout) {
  if(map.id==="neon")return layout;
  const road=roadProjection(districtCourse(map).samples,52);
  const lanes=[];
  for(const lot of layout.lots){
    const [x,z,degrees]=lot;
    const a=degrees*Math.PI/180,c=Math.cos(a),s=Math.sin(a);
    const p=road({x,z});
    const toward=(x-p.x)*c-(z-p.z)*s;
    // A forecourt faces one street. An unrelated bend alongside the wall is not an entrance.
    if (toward<.90*p.distance || p.distance<19 || p.distance>48)continue;
    const reach=Math.round((p.distance-10.8)*10)/10;
    lot[4]=reach;
    lanes.push({x,z,c,s,reach});
  }
  layout.plants=layout.plants.filter(([px,pz,kind,size])=>{
    const crown=size*.10*[.51,.55,.16,.50,.74,.65][kind];
    return !lanes.some(({x,z,c,s,reach})=>{
      const dx=px-x,dz=pz-z;
      if(Math.abs(dx)>reach+crown+8 || Math.abs(dz)>reach+crown+8)return false;
      const toward=-dx*c+dz*s,along=dx*s+dz*c;
      return toward>=3.7-crown && toward<=reach+crown && Math.abs(along)<(toward<8.5?6:2.7)+crown;
    });
  });
  return layout;
}
