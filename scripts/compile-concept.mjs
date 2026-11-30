// Adapt the attributed concept car to Nightshift's metre scale and -Z forward rig.
// node scripts/compile-concept.mjs path/to/CarConcept.glb
import { mkdir, readFile } from "node:fs/promises";
import { createHash } from "node:crypto";
import { fileURLToPath } from "node:url";
import { bakePrimitive } from "./mesh-bake.mjs";
import { Document, NodeIO } from "@gltf-transform/core";
import { MeshoptSimplifier } from "meshoptimizer";
import { Matrix3, Matrix4, Vector3 } from "three";

const input = process.argv[2];
if (!input) throw new Error("Pass the source CarConcept.glb path.");
const io = new NodeIO();
const bytes = await readFile(input);
const source = await io.readBinary(bytes);
const bufferFolder = new URL("../src/models/", import.meta.url);
await mkdir(bufferFolder, { recursive: true });
await MeshoptSimplifier.ready;

const palette = {
  paint:   [[.45, .10, .07], .26, .64],
  trim:    [[.026, .031, .037], .48, .28],
  graphite:[[.063, .073, .084], .27, .65],
  rubber:  [[.020, .021, .023], .83, .02],
  alloy:   [[.35, .39, .42], .28, .77],
  glass:   [[.032, .060, .076], .15, .45],
  shadow:  [[.020, .025, .028], .72, .08],
  accent:  [[.10, .045, .041], .56, .09],
  headlamp:[[.73, .89, 1], .22, .20],
  taillamp:[[.48, .011, .018], .24, .21],
  caliper: [[.37, .056, .029], .43, .34],
};

function materialName(name) {
  if (name.startsWith("Paint 1")) return "paint";
  if (name.startsWith("Paint 2")) return "graphite";
  if (name === "Mirror") return "alloy";
  if (name === "Headlight") return "headlamp";
  if (name === "Brakelight" || name === "Signallight") return "taillamp";
  if (name === "Glass") return "glass";
  if (name.startsWith("Tire")) return "rubber";
  if (name === "Brake") return "caliper";
  if (["Disc", "Rim1", "Hardware"].includes(name)) return "alloy";
  if (name.startsWith("Interior 3")) return "accent";
  if (name.startsWith("Interior") || name === "Mechanical") return "shadow";
  return "trim";
}

const nodes = source.getRoot().listNodes();
const axles = new Map();
const rotate = new Matrix4().makeRotationY(Math.PI);
for (const node of nodes) {
  const match = /^Wheel(Front|Rear)(L|R)$/.exec(node.getName());
  if (!match) continue;
  const position = new Vector3(...node.getWorldTranslation()).applyMatrix4(rotate);
  // The showroom source is parked at thirty degrees of steering lock. Remove
  // that pose from the front assemblies so tyres spin on their physical axles.
  const axis=new Vector3(1,0,0).transformDirection(new Matrix4().fromArray(node.getWorldMatrix())).transformDirection(rotate);
  if(axis.x<0) axis.negate();
  const straighten=new Matrix4().makeRotationY(Math.atan2(axis.z,axis.x));
  axles.set(node, { name: "Wheel_" + match[1][0] + match[2], position, straighten });
}

const parts = new Map();
const point = new Vector3(), normal = new Vector3();
const xyz = [], nxyz = [];
for (const node of nodes) {
  const mesh = node.getMesh();
  if (!mesh) continue;
  // The original plate and wheel texture carry demonstration logos. Remove
  // the plate and emblem, use unbranded alloys, and omit hidden cockpit parts.
  const name = node.getName() || node.getParentNode()?.getName() || "";
  if (/License|Emblem|BodyHoodInterior|BodyHoodUnder|InteriorPedal|Floormat|WipersBase|InteriorDoor|InteriorSteering(?!Wheel)/.test(name)) continue;
  let mount = node;
  while (mount && !axles.has(mount)) mount = mount.getParentNode();
  const axle = axles.get(mount);
  const matrix = rotate.clone().multiply(new Matrix4().fromArray(node.getWorldMatrix()));
  const normalMatrix = new Matrix3().getNormalMatrix(matrix);
  for (const primitive of mesh.listPrimitives()) {
    const pos = primitive.getAttribute("POSITION"), nor = primitive.getAttribute("NORMAL");
    const index = primitive.getIndices();
    const material = materialName(primitive.getMaterial()?.getName() || "");
    const group = axle ? axle.name + (/BrakePad/.test(name) ? "_Brake" : "") : "Chassis";
    const key = group + "/" + material;
    if (!parts.has(key)) parts.set(key, { group, material, positions: [], normals: [], indices: [], vertices: new Map() });
    const part = parts.get(key), remap = [];
    for (let i = 0; i < pos.getCount(); i++) {
      point.fromArray(pos.getElement(i, xyz)).applyMatrix4(matrix);
      if (axle) point.sub(axle.position).applyMatrix4(axle.straighten);
      normal.fromArray(nor.getElement(i, nxyz)).applyNormalMatrix(normalMatrix);
      if(axle) normal.transformDirection(axle.straighten);
      const coords = [...point.toArray(), ...normal.toArray()];
      const id = coords.map(v => Math.round(v * 1e5)).join(",");
      if (!part.vertices.has(id)) {
        part.vertices.set(id, part.positions.length / 3);
        part.positions.push(point.x, point.y, point.z);
        part.normals.push(normal.x, normal.y, normal.z);
      }
      remap.push(part.vertices.get(id));
    }
    for (const i of index.getArray()) part.indices.push(remap[i]);
  }
}

const result = new Document(), buffer = result.createBuffer();
const scene = result.createScene("Apex GT");
const materials = new Map();
for (const [name, [color, roughness, metallic]] of Object.entries(palette)) {
  const m = result.createMaterial("NS_" + name).setBaseColorFactor([...color, 1]).setRoughnessFactor(roughness).setMetallicFactor(metallic);
  if (name === "headlamp" || name === "taillamp") m.setEmissiveFactor(color);
  if (name === "glass") m.setAlphaMode("BLEND").setBaseColorFactor([.060,.096,.113,.65]);
  materials.set(name,m);
}
for (const [level, ratio, error] of [["Showroom", .108, .008], ["Street", .015, .065]]) {
  const rig = result.createNode(level);
  scene.addChild(rig);
  const groups = new Map();
  for (const {name,position} of axles.values()) {
    const pivot = result.createNode(level + "_" + name).setTranslation(position.toArray());
    const brake = result.createNode(level + "_" + name + "_Brake"), spin = result.createNode(level + "_" + name + "_Spin");
    pivot.addChild(brake).addChild(spin); rig.addChild(pivot);
    groups.set(name, spin); groups.set(name + "_Brake", brake);
  }
  const body = result.createNode(level + "_Chassis");
  groups.set("Chassis", body); rig.addChild(body);
  let triangles = 0;
  for (const part of parts.values()) {
    const prim = bakePrimitive(result,buffer,part,materials.get(part.material),ratio,error);
    if (!prim) continue;
    const parent = groups.get(part.group);
    let mesh = parent.getMesh();
    if (!mesh) { mesh=result.createMesh(part.group); parent.setMesh(mesh); }
    mesh.addPrimitive(prim); triangles += prim.getIndices().getCount()/3;
  }
  console.log(level, triangles, "triangles");
}
result.getRoot().getAsset().copyright = "Car Concept by Eric Chadwick, Darmstadt Graphics Group GmbH, based on Unity Fan's public-domain car. Adapted for Nightshift. CC BY 4.0.";
await io.write(fileURLToPath(new URL("apex.glb", bufferFolder)), result);
console.log("Source SHA-256", createHash("sha256").update(bytes).digest("hex"));
