import * as THREE from "three";
import { mergeGeometries } from "three/addons/utils/BufferGeometryUtils.js";
import {lightProbe} from "./light-probe.js";

export const QUALITY = {
  battery: {
    label: "Battery saver",
    fps: 30,
    scale: 0.78,
    min: 0.55,
    distance: 210,
    pixels: 600000,
    height: 600,
  },
  balanced: {
    label: "Balanced",
    fps: 60,
    scale: 0.9,
    min: 0.62,
    distance: 290,
    pixels: 1152000,
    height: 900,
  },
  quality: {
    label: "High fidelity",
    fps: 60,
    scale: 1.15,
    min: 0.75,
    distance: 380,
    pixels: 2073600,
    height: 1080,
  },
};

// A small, prefiltered studio probe gives paint and glass reflections without
// rendering the world again every frame.
export async function createEnvironment(renderer) {
  try {
    return await lightProbe(new URL("./garage/workshop-light.hdr",import.meta.url).href);
  } catch {
    // A partial offline cache can still light the vehicle with a neutral room.
    const {RoomEnvironment}=await import("three/addons/environments/RoomEnvironment.js");
    const pmrem=new THREE.PMREMGenerator(renderer),room=new RoomEnvironment();
    const target=pmrem.fromScene(room,.06,.1,80);
    room.dispose();pmrem.dispose();return target.texture;
  }
}

// Merge rigid pieces inside each animated parent. Wheels, steering pivots,
// flames and light materials retain their independent animation.
export function consolidateVehicle(root) {
  consolidateRigidPieces(root, true);
}

export function consolidateRigidPieces(root, vehicleShadows = false) {
  const parents = [];
  root.traverse((o) => {
    if (o.isGroup) parents.push(o);
  });
  for (const parent of parents) {
    const batches = new Map();
    for (const child of parent.children) {
      if (!child.isMesh || !child.visible || child.material.transparent)
        continue;
      const key = [child.material.uuid, Object.keys(child.geometry.attributes).sort().join(","), Boolean(child.geometry.index),
        vehicleShadows || child.castShadow, vehicleShadows || child.receiveShadow, child.renderOrder, child.layers.mask].join("/");
      if (!batches.has(key)) batches.set(key, []);
      batches.get(key).push(child);
    }
    for (const pieces of batches.values()) {
      if (pieces.length < 2) continue;
      const clones = pieces.map((piece) => {
        piece.updateMatrix();
        return piece.geometry.clone().applyMatrix4(piece.matrix);
      });
      const geometry = mergeGeometries(clones);
      clones.forEach((g) => g.dispose());
      if (!geometry) continue;
      geometry.userData.disposeWithActor = true;
      const mesh = new THREE.Mesh(geometry, pieces[0].material);
      mesh.castShadow = vehicleShadows || pieces[0].castShadow;
      mesh.receiveShadow = vehicleShadows || pieces[0].receiveShadow;
      mesh.renderOrder = pieces[0].renderOrder;
      mesh.layers.mask = pieces[0].layers.mask;
      parent.add(mesh);
      pieces.forEach((piece) => {
        piece.removeFromParent();
        if (piece.geometry.userData.disposeWithActor) piece.geometry.dispose();
      });
    }
  }
}

// Spatial batches preserve frustum culling. One city-wide instance bounds
// would otherwise send distant windows and street furniture to the GPU.
export function batchWorld(world) {
  const excluded = new Set([
    ...world.markers,
    ...world.traffic.map((t) => t.mesh),
    ...world.destructibles,
    ...world.crossings.map(crossing => crossing.group),
  ]);
  const batches = new Map();
  world.group.updateMatrixWorld(true);
  const visit = (object) => {
    if (excluded.has(object)) return;
    if (
      object.isMesh &&
      !object.isInstancedMesh &&
      object.visible &&
      !Array.isArray(object.material) &&
      !object.material.transparent &&
      object.geometry === world.batchBox
    ) {
      const p = new THREE.Vector3().setFromMatrixPosition(object.matrixWorld);
      const key = `${object.geometry.uuid}:${object.material.uuid}:${Math.floor(p.x / 100)}:${Math.floor(p.z / 100)}`;
      if (!batches.has(key)) batches.set(key, []);
      batches.get(key).push(object);
    }
    [...object.children].forEach(visit);
  };
  visit(world.group);
  for (const pieces of batches.values()) {
    if (pieces.length < 3) continue;
    const instance = new THREE.InstancedMesh(
      pieces[0].geometry,
      pieces[0].material,
      pieces.length,
    );
    pieces.forEach((piece, i) => {
      instance.setMatrixAt(i, piece.matrixWorld);
      piece.removeFromParent();
    });
    instance.computeBoundingSphere();
    instance.name = "static-spatial-batch";
    instance.matrixAutoUpdate = false;
    world.group.add(instance);
  }
  world.group.traverse((o) => {
    if (!o.isMesh || excluded.has(o)) return;
    let parent = o.parent;
    while (parent && parent !== world.group) {
      if (excluded.has(parent)) return;
      parent = parent.parent;
    }
    o.updateMatrix();
    o.matrixAutoUpdate = false;
  });
}
