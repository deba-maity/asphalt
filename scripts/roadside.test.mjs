import assert from "node:assert/strict";
import test from "node:test";
import {readFileSync} from "node:fs";
import {maps} from "../src/data.js";
import {districtCourse,planShortcutRoads} from "../src/course-shape.js";
import {roadProjection,nearestPointOnPath} from "../src/road-projection.js";
import {distanceToFlyover,flyoverLayouts,flyoverHalfWidth} from "../src/flyover.js";
import {coastBank,quayEdge} from "../src/coastal-water.js";

const widestSide = [.984*.518,.838*.649,.305*.509,.947*.524,1.401*.521,1.065*.607];
for (const map of maps) test(map.name+" plant crowns leave the road, bridges and water clear",()=>{
  const {samples,controlRoute} = districtCourse(map);
  const project = roadProjection(samples,20);
  const shortcuts = planShortcutRoads(controlRoute,map.shortcuts,.052,project);
  const bridges = flyoverLayouts(map.id,samples,controlRoute.length);
  for (const layout of ["compact","full"]) {
    const file = new URL("../src/landscape/layouts/"+map.id+"-"+layout+".json",import.meta.url);
    const {plants:plots,lots,blocks=[]} = JSON.parse(readFileSync(file,"utf8"));
    const sectors = new Set();
    const radius={neon:9,coast:10,dock:12,mesa:9}[map.id];
    assert(lots.length>=10);
    for (const [x,z] of lots){
      const root={x,z};
      assert(project(root).distance > 10.5+radius);
      assert(shortcuts.every(road=>nearestPointOnPath(root,road.points,false).distance>8.2+radius));
      assert(bridges.every(bridge=>distanceToFlyover(root,bridge)>flyoverHalfWidth+radius));
    }
    if (map.id !== "neon") assert(blocks.length>=45,layout+" regional buildings or rock formations");
    for (const [x,z,,,w,d] of blocks) {
      const footprint=Math.ceil(Math.hypot(w*.5+3,d*.5+3))+2;
      const root={x,z}, where=map.id+" "+layout+" block at "+x+","+z;
      assert(project(root).distance>10.5+footprint,where+" / main road");
      assert(shortcuts.every(road=>nearestPointOnPath(root,road.points,false).distance>8.2+footprint),where+" / branch");
      assert(bridges.every(bridge=>distanceToFlyover(root,bridge)>flyoverHalfWidth+footprint),where+" / flyover");
    }
    for (const [x,z,kind,height] of plots) {
      const radius = (widestSide[kind]+.01)*height/10, root={x,z};
      const main=project(root);
      const where=map.id+" "+layout+" at "+x+","+z;
      assert(main.distance > 10.5+radius+2,where+" / main shoulder");
      assert(shortcuts.every(road=>nearestPointOnPath(root,road.points,false).distance>8.2+radius+2),where+" / shortcut");
      assert(bridges.every(bridge=>distanceToFlyover(root,bridge)>flyoverHalfWidth+radius),where+" / bridge");
      for(const edge of [x-radius,x,x+radius]) {
        if(map.id==="coast") assert(z-radius>coastBank(edge,-1) && z+radius<coastBank(edge,1),where+" / beach");
        if(map.id==="dock") assert(z-radius>quayEdge(edge),where+" / quay");
      }
      if(main.distance<105) sectors.add(Math.floor(12*main.index/samples.length));
    }
    assert.equal(sectors.size,12,layout+" has planting along every twelfth of the circuit");
  }
});
