import { flyoverSurface } from "./flyover.js";
import * as THREE from "three";
import { createStreetCar } from "./street-cars.js";

export function crossingTraffic(world, layout, phase) {
  const {mid,yaw}=layout, group=new THREE.Group();
  group.name="Cross-street traffic";world.group.add(group);
  const riders=["coupe","bus"].map((commuter,i)=>{
    const root=new THREE.Group(), data={spec:{commuter},wheels:[]};
    const paint=world.material({vertexColors:true,roughness:.47,metalness:.32});
    createStreetCar(root,data,paint,i?0x9fb7b5:0x748792);
    root.userData.axles=data.wheels;
    const front=data.wheels.find(w=>w.front),rear=data.wheels.find(w=>!w.front);
    root.userData.frontZ=front.pivot.position.z;root.userData.rearZ=rear.pivot.position.z;
    return root;
  });
  group.add(...riders);
  const cs = Math.cos(yaw),
    sn = Math.sin(yaw);
  return {
    group,
    update(time, focus, view) {
      group.visible =
        !focus || Math.hypot(focus.x - mid.x, focus.z - mid.z) < view + 46;
      if (!group.visible) return;
      for (let i = 0; i < riders.length; i++) {
        const direction = i === 0 ? 1 : -1;
        const station =
          (((time * (i === 0 ? 10.0 : 7.4) + phase + i * 65) % 210) - 105) *
          direction;
        const vehicle = riders[i];
        // Waiting vehicles re-enter from the far ends of the approaches.
        vehicle.visible = Math.abs(station) < 80;
        if (!vehicle.visible) continue;
        // Sample each axle. A long bus straddling a crest has a different pitch
        // from a short sedan at the same station.
        const {frontZ,rearZ,axles}=vehicle.userData;
        const wheelbase=rearZ-frontZ;
        const back=flyoverSurface(station-direction*rearZ),front=flyoverSurface(station-direction*frontZ);
        const height=back+(front-back)*rearZ/wheelbase;
        const pitch=Math.atan2(front-back,wheelbase);
        for(const wheel of axles) wheel.spin.rotation.x=-(time*(i?7.4:10.0)/wheel.radius)%(2*Math.PI);
        const lane = -direction * 2.23;
        vehicle.position.set(
          mid.x + lane * cs + station * sn,
          height,
          mid.z - lane * sn + station * cs,
        );
        vehicle.rotation.set(
          pitch,
          yaw + (direction > 0 ? Math.PI : 0),
          0,
          "YXZ",
        );
      }
    },
  };
}
