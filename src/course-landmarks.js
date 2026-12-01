import * as THREE from "three";
import { coastBank } from "./coastal-water.js";
import { districtGround } from "./roadside-landscape.js";
import { courseSpan, spanGeometry } from "./course-structures.js";

// Build these at surveyed stations on the racing line. Local Z follows travel,
// so bridge legs and crane rails stay outside the same 21 m driving envelope.
function atStation(world, kit, station, name) {
  const index = Math.round(station * world.samples.length / world.controlRoute.length);
  const p = world.samples[index], ahead = world.samples[(index + 1) % world.samples.length];
  const piece = kit.assembly(world.group, name);
  piece.group.position.copy(p);
  piece.group.rotation.y = Math.atan2(ahead.x - p.x, ahead.z - p.z);
  return piece;
}

function expressway(world, kit) {
  const iron = world.material({color:0x324452,roughness:.58,metalness:.56});
  const lamp = world.basic({color:0x82efff,toneMapped:false});
  const amber = world.basic({color:0xffaa53,toneMapped:false});
  const canopy = atStation(world,kit, .62, "Meridian expressway light gallery");
  for (let i = 0; i < 8; i++) {
    const z = i * 13.5, side = i % 2 ? -1 : 1;
    canopy.bar(iron,[side * 16.6,0,z],[side * 14.8,9.6,z + 1.1],.45);
    canopy.bar(iron,[side * 14.8,9.6,z + 1.1],[-side * 4.5,12.2,z + 3.5],.42);
    canopy.bar(i % 4 === 0 ? amber : lamp,[side * 14.4,9.16,z + 1.1],[-side * 4.4,11.75,z + 3.5],.13);
  }
  canopy.finish();
}

function causeway(world, kit) {
  const concrete = world.material({color:0xd1d5c8,roughness:.76});
  const cable = world.material({color:0x8da3a6,metalness:.55,roughness:.5});
  const deck = courseSpan(world.samples,world.controlRoute.length,25,28);
  const footing = new THREE.Mesh(world.trackGeometry(spanGeometry(deck,-11.9,11.9,-1.4,.021)),concrete);
  footing.name = "North Bay tidal causeway";
  world.group.add(footing);
  for (const station of [26.26,27.12]) {
    const tower = atStation(world,kit,station,"North Bay cable-stayed pylon");
    for (const side of [-1,1]) {
      tower.box(concrete,[side * 14.6,1,0],[3.1,5.8,5]);
      tower.bar(concrete,[side * 14.6,2.6,0],[side * 4,32.8,0],1.05);
      tower.bar(concrete,[side * 4,32.8,0],[side * 1.5,46,0],.72);
      for (const end of [-1,1]) for (let line=0;line<6;line++) {
        tower.bar(cable,[side * (2.5 + line * .48),42 - line * 2,0],
          [side * 12.6,.65,end * (68 - line * 9)],.095);
      }
    }
    tower.box(concrete,[0,29.7,0],[12.4,1.1,2.5]);
    tower.finish();
  }

  const chalk=world.material({color:0xc0b393,roughness:1});
  const tideMark=world.material({color:0x77706a,roughness:.82});
  const turf=world.material({color:0x768558,roughness:1});
  const cliff=kit.cylinder(.78,1,11), shelf=kit.cylinder(.93,1,11);
  for (const [x,side,height,width] of [[878,1,19,15],[804,1,28,21],[751,1,13,16],[606,-1,18,16],[670,-1,30,20],[731,-1,11,12]]) {
    const island=kit.assembly(world.group,"Cape chalk stack");
    const z=coastBank(x,side)+side*(width+13);
    island.group.position.set(x,-.25,z);
    island.group.rotation.y=x*.023;
    island.add(shelf,tideMark,[0,1.4,0],[width,3.4,width*.75]);
    island.add(cliff,chalk,[0,height*.50+2,0],[width*.91,height,width*.69],[0,0,.065]);
    island.add(shelf,turf,[-height*.03,height+2,0],[width*.70,1.6,width*.54],[0,0,.065]);
    island.finish();
  }
}

function harbor(world, kit) {
  const paint = world.material({color:0xde803e,roughness:.72,metalness:.28});
  const steel = world.material({color:0x364650,roughness:.65,metalness:.52});
  const glazing = world.material({color:0x406779,metalness:.45});
  for (const [index, station] of [21.75,22.18,22.65].entries()) {
    const crane = atStation(world,kit,station,"Quayside ship-to-shore gantry");
    for (const side of [-1,1]) {
      for (const z of [-6,6]) {
        crane.box(steel,[side*18,1,z],[2.8,2,3.3]);
        crane.bar(paint,[side*18,2,z],[side*15,22,z],.72);
      }
      crane.bar(paint,[side*18,3,-6],[side*15,20,6],.33);
      crane.bar(paint,[side*15,20,-6],[side*18,3,6],.33);
      crane.box(paint,[side*15,22,0],[2,1.8,15]);
    }
    for (const z of [-4.3,4.3]) {
      crane.box(paint,[13,23,z],[63,1.35,1.15]);
      crane.bar(steel,[15,39,z],[43,23.9,z],.2);
      crane.bar(paint,[15,23,z],[15,39,z],.43);
      crane.bar(steel,[15,38,z],[-15,23.9,z],.2);
    }
    crane.box(paint,[24,21.6,0],[6.1,3.3,6]);
    crane.box(glazing,[23.95,20.7,-3.03],[4.8,1.4,.11]);
    const hook = 29 + index * 1.6;
    for (const z of [-2.2,2.2]) crane.bar(steel,[hook,22,z],[hook,13.6,z],.09);
    crane.box(steel,[hook,13.3,0],[2.7,.6,6.3]);
    crane.finish();
  }

  const shell=world.material({color:0xb8bab4,roughness:.71,metalness:.37});
  const drums=kit.assembly(world.group,"Terminal Four storage tanks");
  drums.group.position.set(190,0,495);
  const roof=kit.cylinder(.15,1,24);
  for (const [x,z,r,h] of [[0,0,11,18],[31,3,12,20],[60,-2,10,17],[15,32,13,23]]) {
    drums.add(kit.pipe,shell,[x,h/2,z],[r,h,r]);
    drums.add(roof,steel,[x,h+.9,z],[r,1.8,r]);
    for (const y of [h*.25,h*.72,h-.5]) drums.add(kit.pipe,paint,[x,y,z],[r+.07,.36,r+.07]);
    for (const dx of [-.47,.47]) drums.bar(steel,[x+dx,.7,z-r-.15],[x+dx,h+.7,z-r-.15],.09);
    for (let y=1;y<h;y+=1.1) drums.box(steel,[x,y,z-r-.14],[1.03,.085,.14]);
  }
  drums.finish();
}

function redRock(world, kit) {
  const arch = atStation(world,kit,37.45,"Red Needle sandstone arch");
  const positions=[], uvs=[], colors=[], indices=[];
  const rows=40, sides=16, tint=new THREE.Color();
  // A continuous eroded rock rib. Bedding follows world height around the
  // opening so the crown and buttresses read as one sandstone formation.
  for (let i=0;i<=rows;i++) {
    const t=Math.PI*i/rows, lift=Math.sin(t), across=-Math.cos(t);
    const cx=25*across + 2.8*lift*lift, cy=-1.7 + 24*lift;
    const cz=2.5*Math.sin(1.8*t)-1.1*Math.sin(4*t);
    for (let j=0;j<=sides;j++) {
      const a=2*Math.PI*j/sides, ca=Math.cos(a), sa=Math.sin(a);
      const y=cy + lift*ca*(7-3.7*lift);
      const rough=1+.095*Math.sin(t*7+a*3)+.057*Math.sin(t*13-a*4)+.055*Math.sin(y*1.6);
      const r=(7.3-3.65*lift)*ca*rough;
      positions.push(cx+across*r,cy+lift*r,cz+(7.8-3.1*lift)*sa*rough);
      uvs.push(i/rows*6,j/sides*2);
      const vein=.88+.084*Math.sin(y*.86+.55*Math.sin(t*4))+.042*Math.sin(2.7*y+.5*sa);
      tint.setHex(0xce8c69).multiplyScalar(vein);
      colors.push(tint.r,tint.g,tint.b);
      if(i===rows || j===sides) continue;
      const v=i*(sides+1)+j, next=v+sides+1;
      indices.push(v,v+1,next,next,v+1,next+1);
    }
  }
  const geometry=world.trackGeometry(new THREE.BufferGeometry());
  geometry.setAttribute("position",new THREE.Float32BufferAttribute(positions,3));
  geometry.setAttribute("uv",new THREE.Float32BufferAttribute(uvs,2));
  geometry.setAttribute("color",new THREE.Float32BufferAttribute(colors,3));
  geometry.setIndex(indices); geometry.computeVertexNormals();
  const grain=districtGround("mesa");
  const material=world.material({vertexColors:true,map:grain,bumpMap:grain,bumpScale:.16,roughness:.98,side:THREE.DoubleSide});
  arch.group.add(new THREE.Mesh(geometry,material));

  // Long opposing shelves make the switchbacks read as a canyon from the
  // previous bend. Reserve their entire footprint against the other road levels.
  const ridge=world.rockForms[1], origin=new THREE.Vector3();
  for (const start of [15,18,21,24]) {
    const cliffs=kit.assembly(world.group,"Copper Ridge canyon walls");
    const anchor=world.controlRoute[start];
    cliffs.group.position.copy(anchor);
    for (let i=0;i<7;i++) {
      const station=(start+i*.40)*world.samples.length/world.controlRoute.length;
      const at=Math.floor(station), p=world.samples[at];
      const ahead=world.samples[at+1].clone().sub(p).normalize();
      const sign=(start+i)%3===0 ? -1 : 1;
      const width=27+(i*11+start)%23, depth=17+(i*7)%12, height=24+(start*5+i*9)%29;
      const side=new THREE.Vector3(ahead.z,0,-ahead.x);
      origin.copy(p).addScaledVector(side,sign*(48+width*.27));
      if (!world.clearForRoadside(origin,Math.hypot(width,depth)*.56+2)) continue;
      cliffs.add(ridge,world.rockFace,[origin.x-anchor.x,height*.5-1,origin.z-anchor.z],
        [width,height,depth],[0,Math.atan2(ahead.x,ahead.z)+1.47,0]);
    }
    cliffs.finish();
  }
}

export function addCourseLandmarks(world, kit) {
  const build = {neon:expressway,coast:causeway,dock:harbor,mesa:redRock};
  build[world.map.id](world,kit);
}
