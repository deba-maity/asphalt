import * as THREE from "three";
import { districtTexture, surfaces } from "./district-images.js";

const rowStarts=[-534,-427,-317,-214];

// Leave drive-through aisles between blocks. Reserve the actual loading plots
// for freight throughout construction so trees and other yard props stay clear.
export function inLoadingBay(x,z,margin=0) {
  return z>=-211-margin && z<=-174+margin &&
    rowStarts.some(start=>x>=start-8-margin && x<=start+60+margin);
}

export function freightEquipment(world) {
  const print=districtTexture(surfaces.freight,"#777b7c");
  print.colorSpace=THREE.SRGBColorSpace;print.anisotropy=world.lowPower?2:4;
  const geometry=world.trackGeometry(new THREE.BoxGeometry(1,1,1));
  const uv=geometry.attributes.uv;
  for(let i=0;i<uv.count;i++) {
    const face=Math.floor(i/4);
    const u=uv.getX(i), v=uv.getY(i);
    // The short ends have locking rods. The roof uses a section of the
    // corrugated sheet without repeating the serial plate or door fittings.
    if(face<2)uv.setXY(i,.504+u*.492,.005+v*.989);
    else if(face<4)uv.setXY(i,.016+u*.44,.24+v*.32);
    else uv.setXY(i,.003+u*.493,.005+v*.989);
  }
  const materials=[0xdb8c77,0x8bb7c3,0xdac18c].map(color=>
    world.material({map:print,color,roughness:.78,metalness:.18}));
  return {geometry,materials};
}

export function stageQuayside(world,kit) {
  const {geometry,materials}=world.freight;
  const paint=world.material({color:0xd7bb78,roughness:.91});
  const steel=world.material({color:0x545652,metalness:.47,roughness:.74});
  for(const [block,start] of rowStarts.entries()){
    const yard=kit.assembly(world.group,"Quayside marshalling bays");
    yard.group.position.set(start,0,-210);
    for(let col=0;col<5;col++){
      for(let row=0;row<3;row++){
        const x=col*12.9,z=row*12.3+3.3,point={x:start+x,z:-210+z};
        if(!world.clearForRoadside(point,7.3) || world.nearCrossStreet(point,7.3))continue;
        yard.box(paint,[x,-.315,z-2.24],[12.35,.014,.10]);
        yard.box(paint,[x-6.12,-.315,z],[.1,.014,4.58]);
        if((block*5+col*3+row)%7<2)continue;
        const tiers=1+((block+col*3+row)%3);
        for(let tier=0;tier<tiers;tier++){
          const material=materials[(col+row+tier*2+block)%materials.length];
          yard.add(geometry,material,[x,-.35+1.29+tier*2.61,z],[12.05,2.58,2.44]);
        }
      }
    }
    // Embedded crane rails and wear strips lie outside the race barriers.
    for(const offset of [-4.95,-4.55]){
      const p={x:start+25,z:-210+offset};
      if(world.clearForRoadside(p,2)&&!world.nearCrossStreet(p,2))
        yard.box(steel,[25,-.32,offset],[72,.022,.13]);
    }
    yard.finish();
  }
}
