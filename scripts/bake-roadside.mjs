// Survey the finished district once at authoring time. The game downloads
// compact planting coordinates and never scans buildings or triangles at launch.
import {writeFile} from "node:fs/promises";
import {chromium} from "playwright";
import {maps} from "../src/data.js";
import {finishParcels} from "./parcel-access.mjs";
import {createServer} from "vite";

async function survey({id, compact}) {
  const T = await import("/node_modules/three/build/three.module.js");
  const {World} = await import("/src/world.js");
  const {maps, districtSize} = await import("/src/data.js");
  const {inLoadingBay} = await import("/src/freight.js");
  const {coastBank, quayEdge} = await import("/src/coastal-water.js");
  const world = new World(new T.Scene(), maps.find(map => map.id === id), compact, "cruise", {plants:[], lots:[]});
  const edge = districtSize / 2, cell = 4, count = 2 * edge / cell;
  const occupied = new Uint8Array(count * count);
  const ix = v => Math.max(0, Math.min(count - 1, Math.floor((v + edge) / cell)));
  const rect = new T.Box3(), tile = new T.Box3(), face = new T.Triangle();
  function reserve(box, triangle) {
    for (let z = ix(box.min.z); z <= ix(box.max.z); z++) {
      for (let x = ix(box.min.x); x <= ix(box.max.x); x++) {
        const index = z * count + x;
        if (occupied[index]) continue;
        if (triangle) {
          tile.min.set(x * cell - edge, .35, z * cell - edge);
          tile.max.set(tile.min.x + cell, 72, tile.min.z + cell);
          if (!tile.intersectsTriangle(triangle)) continue;
        }
        occupied[index] = 1;
      }
    }
  }
  const matrix = new T.Matrix4(), instance = new T.Matrix4();
  world.group.updateMatrixWorld(true);
  world.group.traverse(object => {
    if (!object.isMesh || object.userData.planting || object.material?.transparent ||
        object.material?.isShaderMaterial || object.material?.side === T.BackSide) return;
    const g = object.geometry, verts = g.attributes.position;
    if (!verts) return;
    if (!g.boundingBox) g.computeBoundingBox();
    for (let part = 0; part < (object.isInstancedMesh ? object.count : 1); part++) {
      matrix.copy(object.matrixWorld);
      if (object.isInstancedMesh) {object.getMatrixAt(part, instance); matrix.multiply(instance);}
      rect.copy(g.boundingBox).applyMatrix4(matrix);
      if (rect.max.y < .35 || rect.min.y > 72 || rect.min.x > edge || rect.min.z > edge || rect.max.x < -edge || rect.max.z < -edge) continue;
      if (rect.max.x - rect.min.x < 44 && rect.max.z - rect.min.z < 44) {reserve(rect); continue;}
      const vertex = (idx, out) => out.fromBufferAttribute(verts, g.index ? g.index.getX(idx) : idx).applyMatrix4(matrix);
      for (let i = 0; i < (g.index?.count ?? verts.count); i += 3) {
        vertex(i, face.a); vertex(i + 1, face.b); vertex(i + 2, face.c);
        rect.setFromPoints([face.a, face.b, face.c]);
        if (rect.max.y >= .35 && rect.min.y <= 72) reserve(rect, face);
      }
    }
  });

  let state = 873119 + id.charCodeAt(0) * 4153;
  const random = () => (state = (Math.imul(state, 1664525) + 1013904223) >>> 0) / 4294967296;
  const plans = [], point = new T.Vector3();
  const parcels = [];
  const widths = [1.02, .90, .36, 1.02, 1.37, 1.06];
  function fits(x,z,radius) {
    if (Math.max(Math.abs(x), Math.abs(z)) + radius > edge - 4) return false;
    if (id === "coast" && (z - radius < coastBank(x, -1) + 4 || z + radius > coastBank(x, 1) - 4)) return false;
    if (id === "dock" && z - radius < quayEdge(x) + 3) return false;
    point.set(x, 0, z);
    if (!world.clearForRoadside(point, radius + 4) || world.nearCrossStreet(point, radius + 2)) return false;
    for (let iz = ix(z - radius); iz <= ix(z + radius); iz++)
      for (let j = ix(x - radius); j <= ix(x + radius); j++)
        if (occupied[iz * count + j]) return false;
    return true;
  }
  function plant(rawX, rawZ, species, metres) {
    const x = Math.round(rawX), z = Math.round(rawZ), height = Math.round(metres * 10);
    const radius = metres * widths[species] * .57 + .6;
    if (!fits(x,z,radius)) return;
    plans.push([x, z, species, height, Math.floor(random() * 255)]);
    rect.min.set(x-radius*.68, 0, z-radius*.68); rect.max.set(x+radius*.68, metres, z+radius*.68);
    reserve(rect);
  }
  const mainType = {neon:0,coast:1,dock:2,mesa:3}[id];
  const mainSize = {neon:8,coast:10,dock:11,mesa:5.3}[id];
  // Three irregular depths along the driven route give blind bends a foreground,
  // a middle distance and an opening onto the existing skyline.
  const sides = [-1, 1], path = world.samples;
  // Reserve a few complete roadside lots before planting around their edges.
  // A circular clearance also covers the corners when the prefab is rotated.
  const parcelRadius = {neon:9,coast:10,dock:12,mesa:9}[id];
  const regional = id !== "neon";
  let nextLot = 34;
  for (let i=0; i<path.length; i++) {
    if (world.sampleDistances[i] < nextLot) continue;
    const p=path[i], tangent=path[(i+1)%path.length].clone().sub(p).normalize();
    const sign=random()<.5?-1:1;
    let added=false;
    for (const side of [sign,-sign]) {
      for (const offset of [24,35,46]) {
        const x=Math.round(p.x+tangent.z*side*offset), z=Math.round(p.z-tangent.x*side*offset);
        if (!fits(x,z,parcelRadius)) continue;
        const degrees=Math.round((Math.atan2(tangent.x,tangent.z)+(side<0?Math.PI:0))*180/Math.PI);
        parcels.push([x,z,degrees,parcels.length%3]);
        rect.min.set(x-parcelRadius,0,z-parcelRadius);rect.max.set(x+parcelRadius,12,z+parcelRadius);reserve(rect);
        // Small clusters read as settlements at speed, with open views
        // between them. Port frontage is denser than the desert outposts.
        const cluster = regional && parcels.length%4 !== 0;
        const block = id==="mesa" ? 184 : id==="dock" ? 92 : 119;
        nextLot=world.sampleDistances[i]+(regional ? (cluster ? 25 : block)+(compact?16:0) : (compact?190:155))+random()*(cluster?18:55);
        added=true; break;
      }
      if (added) break;
    }
    if (!added) nextLot=world.sampleDistances[i]+12;
  }
  // Place the second row of the district beside its actual driven roads.
  // Reserve each whole footprint before planting nearby trees and brush.
  const blocks=[];
  if (regional) {
    const visited=[{points:path,closed:true},...world.shortcutRoads.map(road=>({points:road.points,closed:false}))];
    for (const {points,closed} of visited) {
      let carry=47, index=0;
      for (let i=0; i<(closed ? points.length : points.length-1); i++) {
        const a=points[i], b=points[(i+1)%points.length];
        const dx=b.x-a.x, dz=b.z-a.z, len=Math.hypot(dx,dz);
        if (len<.01) continue;
        for (;carry<len;index++) {
          const station=i*world.controlRoute.length/points.length;
          const dense=id==="coast" ? (station>4 && station<10 || station>13 && station<22 || station>28) :
            id==="dock" ? station<17 || station>24 : station>4 && station<10 || station>15 && station<34;
          const interval=id==="mesa" ? (dense?50:106) : dense ? 31 : 70;
          const along=carry;carry+=(interval+(compact?15:0))*(.83+random()*.46);
          const variant=Math.floor(random()*4), levels=1+Math.floor(random()*3);
          const w=Math.round((id==="mesa"?29:id==="dock"?21:15)+random()*(id==="mesa"?28:id==="dock"?17:12));
          const d=Math.round((id==="mesa"?15:id==="dock"?13:9)+random()*9);
          const radius=Math.ceil(Math.hypot(w*.5+3,d*.5+3))+2;
          const sign=index%2 ? 1 : -1;
          let placed=false;
          for(const side of [sign,-sign]) {
            for(const setback of [radius+25,radius+53,radius+81]) {
              const xx=Math.round(a.x+(dx*along+dz*side*setback)/len);
              const zz=Math.round(a.z+(dz*along-dx*side*setback)/len);
              if(!fits(xx,zz,radius) || id==="dock" && inLoadingBay(xx,zz,radius))continue;
              const yaw = Math.round((Math.atan2(dx,dz)+(side<0 ? Math.PI : 0))*180/Math.PI);
              blocks.push([xx,zz,yaw,variant,w,d,levels]);
              rect.min.set(xx-radius,0,zz-radius);rect.max.set(xx+radius,40,zz+radius);reserve(rect);
              placed=true;break;
            }
            if(placed)break;
          }
        }
        carry-=len;
      }
    }
  }
  let next = 0;
  for (let i=0; i<path.length; i++) {
    if (world.sampleDistances[i] < next) continue;
    next += (compact ? 19 : 13) + random()*10;
    const a=path[i], b=path[(i+1)%path.length], dx=b.x-a.x, dz=b.z-a.z, len=Math.hypot(dx,dz);
    for (const side of sides) {
      for (const depth of [21, 46, 88]) {
        const d = side * (depth + random()*(depth*.55)), step = (random()-.5)*16;
        const x=a.x+(dx*step-dz*d)/len, z=a.z+(dz*step+dx*d)/len;
        const species = random() < (id==="mesa"?.44:.20) ? (random()<.55?4:5) : mainType;
        const size = species<4 ? mainSize*(.66+.70*random()) : (species===4?1.7:1.15)*(.75+random());
        plant(x,z,species,size);
      }
    }
  }
  if (regional) {
    // Follow the shortcut itself as well. A branch can run several hundred
    // metres from the circuit, outside the main roadside survey.
    const verges=[{points:path, closed:true}, ...world.shortcutRoads.map(road=>({points:road.points,closed:false}))];
    for(const {points,closed} of verges) {
      let carry=0;
      for(let i=0;i<(closed?points.length:points.length-1);i++) {
        const a=points[i], b=points[(i+1)%points.length];
        const dx=b.x-a.x,dz=b.z-a.z,len=Math.hypot(dx,dz);
        if(len<.001)continue;
        for(;carry<len;carry+=(compact?14:9)+random()*9) {
          const side=random()<.5 ? -1 : 1;
          const offset=(closed ? 17 : 14)+random()*7;
          const x=a.x+(dx*carry+side*dz*offset)/len, z=a.z+(dz*carry-side*dx*offset)/len;
          const plants=id==="dock" ? 2 : 3;
          for(let k=0;k<plants;k++) {
            const size=(id==="mesa"?1.0:.83)*(.7+random()*.87);
            plant(x+(random()-.5)*8,z+(random()-.5)*8,random()<.44?4:5,size);
          }
          if(!closed && random()<.46) {
            const setback=side*(14+random()*15);
            plant(x+dz*setback/len,z-dx*setback/len,mainType,mainSize*(.67+.48*random()));
          }
        }
        carry-=len;
      }
    }
  }
  // Break up the larger vacant parcels with groves, reed beds and low scrub.
  const spacing = compact ? 34 : 27;
  const margin = compact ? 133 : 180;
  const xs = path.map(p => p.x), zs = path.map(p => p.z);
  const west=Math.min(...xs)-margin, east=Math.max(...xs)+margin;
  const north=Math.min(...zs)-margin, south=Math.max(...zs)+margin;
  for (let row=north;row<south;row+=spacing) for (let col=west;col<east;col+=spacing) {
    const x=col+(random()-.5)*spacing, z=row+(random()-.5)*spacing;
    const dist=world.distanceToRoad(point.set(x,0,z));
    if(dist<22 || dist>(compact?133:180) || random() < (id==="dock"?.37:.17)) continue;
    const kind=random()<.42?mainType:random()<.58?4:5;
    const cluster=kind<4?2:4;
    for(let i=0;i<cluster;i++){
      const s=kind<4?mainSize*(.65+.65*random()):(kind===4?1.7:1.05)*(.70+random());
      plant(x+(random()-.5)*14,z+(random()-.5)*14,kind,s);
    }
  }
  world.dispose();
  return {plans,parcels,blocks};
}

const server=await createServer({configFile:false,optimizeDeps:{entries:["index.html"]},logLevel:"error",server:{host:"127.0.0.1",port:0,hmr:false,watch:null}});
let browser;
try {
  await server.listen();
  browser=await chromium.launch({headless:true,args:["--disable-gpu"]});
  const page=await browser.newPage(), url=server.resolvedUrls.local[0]+"roadside-survey";
  await page.route(url,route=>route.fulfill({contentType:"text/html",body:"<title>Roadside survey</title>"}));
  await page.goto(url);
  const districts=process.argv.slice(2);
  for(const id of (districts.length ? districts : ["neon","coast","dock","mesa"])){
    if (!["neon","coast","dock","mesa"].includes(id)) throw Error("Unknown district "+id);
    for(const compact of [false,true]){
      const {plans:plants,parcels:lots,blocks}=await page.evaluate(survey,{id,compact});
      if(plants.length<45)throw Error("Missing roadside coverage in "+id);
      const name = id+"-"+(compact ? "compact" : "full")+".json";
      await writeFile(new URL("../src/landscape/layouts/"+name,import.meta.url),JSON.stringify(finishParcels(maps.find(map=>map.id===id),{plants,lots,blocks}))+"\n");
      console.log(id,compact?"compact":"full",plants.length,"plants",lots.length,"lots",blocks.length,"regional blocks");
    }
  }
} finally {await browser?.close();await server.close();}
