import { flyoverLayouts, flyoverEnd, flyoverHalfWidth, distanceToFlyover, flyoverSurface } from "./flyover.js";
import { followingSpeed, hullReach, modelFootprint } from "./contact.js";
import * as THREE from "three";
import { districtTexture, districtFacades, regionalPhoto, skies, warmDistrict } from "./district-images.js";
import {districtLayout, loadDistrictLayout} from "./district-layout.js";
import { gravelAt } from "./race-format.js";
import {lightProbe} from "./light-probe.js";
import {panorama} from "./panorama.js";
import { shortcutMarkerIndex } from "./shortcut-guide.js";
import { districtCourse, planShortcutRoads, timingGateFraction } from "./course-shape.js";
import { courseSpan, trimSpan, offsetStation, spanGeometry, bridgeRuns, bridgeRailOffset, rampSpan, clearRailRuns, shortcutArrowPlacements } from "./course-structures.js";
import { nearestPointOnPath, roadProjection, roadHalfWidth, setRoadGrade } from "./road-projection.js";
import { addCourseLandmarks } from "./course-landmarks.js";
import { courseCorners } from "./corner-notes.js";
import { districtSize, gatesPerSegment } from "./data.js";
import {addRegionalBlocks} from "./regional-neighborhood.js";
import { furnishRoadside } from "./district-pockets.js";
import { freightEquipment, inLoadingBay } from "./freight.js";
import { districtGround, groundCover, plantDistrict } from "./roadside-landscape.js";
import { batchWorld } from "./rendering.js";
import { aggregateTexture, avenueLamps, paverTexture, streetFrontage } from "./meridian-street.js";
import { parkedCar } from "./street-cars.js";
import { installStreetLighting } from "./street-lighting.js";
import { facadeMaterials } from "./city-facades.js";
import { architecturalModel, placeCityBlock } from "./meridian-blocks.js";
import { meridianSpire, arcTower, midtownRoof } from "./meridian-towers.js";
import { addNeighborhood } from "./meridian-neighborhood.js";
import { makeStreetLife } from "./street-life.js";
import { makeDistrictLandmark, makeSceneryKit, onWheelPlaza } from "./district-landmarks.js";
import { makeFinishMarshal } from "./finish-marshal.js";
import { surfaceFinish } from "./surface-finish.js";
import { addCoastWater, isOpenWater, quayEdge } from "./coastal-water.js";
import { paintTunnelBay } from "./tunnel-art.js";
import { crossingTraffic } from "./crossing-traffic.js";
import { sandstone, facadeBox, roadsideLamp } from "./regional-art.js";
import { moveStreetTraffic, trafficSpeedLimits, deflectVelocity } from "./route-motion.js";
import {
  createVehicle,
  animateVehicle,
  alignVehicleToSurface,
  applyStreetLighting,
} from "./vehicle.js";

// Shared immutable geometry. These are intentionally never disposed by World;
// World instances can be destroyed and rebuilt as the player changes maps.
const box = new THREE.BoxGeometry(1, 1, 1);
const poleGeo = new THREE.CylinderGeometry(0.5, 0.55, 1, 8);
const lowCylinderGeo = new THREE.CylinderGeometry(1, 1, 1, 10);
const discGeo = new THREE.CylinderGeometry(1, 1, 0.06, 16);
const sphereGeo = new THREE.SphereGeometry(1, 10, 8);
const coneGeo = new THREE.ConeGeometry(1, 1, 8);
const routeArrowGeo = new THREE.BufferGeometry();
routeArrowGeo.setAttribute(
  "position",
  new THREE.Float32BufferAttribute(
    [-.86, 0, -.66, 0, 0, .18, .86, 0, -.66, .86, 0, -.17, 0, 0, .72, -.86, 0, -.17],
    3,
  ),
);
routeArrowGeo.setIndex([0, 1, 5, 5, 1, 4, 1, 2, 4, 4, 2, 3]);
routeArrowGeo.computeVertexNormals();
const turnChevron = new THREE.ShapeGeometry(new THREE.Shape([
  [-.7, .46], [-.04, .46], [.7, 0], [-.04, -.46], [-.7, -.46], [.04, 0],
].map(([x, y]) => new THREE.Vector2(x, y))));

const seeded = (n) => {
  let v = Math.abs(Math.floor(n * 9973)) + 1;
  return () => ((v = (v * 16807) % 2147483647) - 1) / 2147483646;
};

const clamp = THREE.MathUtils.clamp;
const TAU = Math.PI * 2;
export { roadHalfWidth };
const shortcutHalfWidth = 8.2;
const shoulderAllowance = 3;

function mesh(
  parent,
  geometry,
  material,
  position,
  scale = [1, 1, 1],
  rotation = [0, 0, 0],
  shadows = false,
) {
  const m = new THREE.Mesh(geometry, material);

  m.position.set(...position);
  m.scale.set(...scale);
  m.rotation.set(...rotation);

  m.castShadow = shadows;
  m.receiveShadow = shadows;

  m.userData.worldOwned = true;

  parent.add(m);

  return m;
}

function tangentAt(points, i, closed = true) {
  const n = points.length;

  const prev = points[closed ? (i - 1 + n) % n : Math.max(0, i - 1)];
  const next = points[closed ? (i + 1) % n : Math.min(n - 1, i + 1)];

  const t = new THREE.Vector3(next.x - prev.x, 0, next.z - prev.z);

  if (t.lengthSq() < 0.00001) {
    t.set(0, 0, 1);
  }

  return t.normalize();
}

function sampleClosedRoute(route, subdivisions = 10) {
  const result = [];

  for (let i = 0; i < route.length; i++) {
    const a = route[i];
    const b = route[(i + 1) % route.length];

    for (let s = 0; s < subdivisions; s++) {
      result.push(a.clone().lerp(b, s / subdivisions));
    }
  }

  return result;
}

function sampleSmoothClosedRoute(route, count) {
  const curve = new THREE.CatmullRomCurve3(route, true, "centripetal", 0.42);
  const points = curve.getSpacedPoints(count);
  points.pop();

  return points.map((point) => new THREE.Vector3(point.x, 0, point.z));
}

function createRibbonGeometry(points, halfWidth, y, metresPerTile = 16, closed = true) {
  const positions = [], uvs = [], indices = [];
  const count = points.length, last = closed ? count : count - 1;
  const distances = [0];
  for (let i = 1; i <= last; i++) {
    distances.push(distances[i-1] + points[i-1].distanceTo(points[i % count]));
  }
  const length = distances[last];
  const tiles = closed ? Math.max(1, Math.round(length / metresPerTile)) : length / metresPerTile;
  for (let row = 0; row <= last; row++) {
    const i = row % count, point = points[i], tangent = tangentAt(points, i, closed);
    const dx = -tangent.z * halfWidth, dz = tangent.x * halfWidth;
    const height = typeof y === "function" ? y(i,count) : Array.isArray(y) ? y[i] : y;
    positions.push(point.x + dx, height, point.z + dz, point.x - dx, height, point.z - dz);
    const v = distances[row] / (length || 1) * tiles;
    uvs.push(0,v,1,v);
    if (row < last) {
      const k = row * 2;
      indices.push(k, k+2, k+1, k+1, k+2, k+3);
    }
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute("position", new THREE.Float32BufferAttribute(positions, 3));
  geometry.setAttribute("uv", new THREE.Float32BufferAttribute(uvs, 2));
  geometry.setIndex(indices);
  geometry.computeVertexNormals();
  return geometry;
}

function makeCanvasTexture(draw, width = 256, height = 256) {
  const canvas = document.createElement("canvas");

  canvas.width = width;
  canvas.height = height;

  const ctx = canvas.getContext("2d");

  draw(ctx, width, height);

  const texture = new THREE.CanvasTexture(canvas);

  texture.colorSpace = THREE.SRGBColorSpace;

  texture.wrapS = THREE.RepeatWrapping;
  texture.wrapT = THREE.RepeatWrapping;

  return texture;
}

function isMobileOrLowPower() {
  const coarse =
    typeof matchMedia === "function" && matchMedia("(pointer: coarse)").matches;

  const touch =
    typeof navigator !== "undefined" && navigator.maxTouchPoints > 0;

  const cores =
    typeof navigator !== "undefined" ? navigator.hardwareConcurrency || 8 : 8;

  const memory =
    typeof navigator !== "undefined" ? navigator.deviceMemory || 8 : 8;

  return Boolean(coarse || touch || cores <= 4 || memory <= 4);
}

function localPoint(center, yaw, lx, ly, lz) {
  const c = Math.cos(yaw);
  const s = Math.sin(yaw);

  return new THREE.Vector3(
    center.x + lx * c + lz * s,
    ly,
    center.z - lx * s + lz * c,
  );
}

export class World {
  static async create(scene, map, compact = isMobileOrLowPower(), mode = "cruise") {
    const layout = await loadDistrictLayout(map.id,compact);
    return new World(scene,map,compact,mode,layout);
  }

  constructor(scene, map, compact = isMobileOrLowPower(), mode = "cruise", layout = districtLayout(map.id,compact), textureProfile=compact?"battery":"quality", deferBuild=false) {
    if (!layout) throw Error("Load the roadside layout with World.create before building " + map.id);
    this.scene = scene;
    this.map = map;
    this.mode = mode;
    this.openTraffic = mode === "escape" || mode === "cruise";

    this.group = new THREE.Group();
    this.group.matrixAutoUpdate=false;
    this.group.name = `World:${map.id}`;

    scene.add(this.group);

    this.textureProfile=textureProfile;
    warmDistrict(map.id,textureProfile);
    const course = districtCourse(map);
    this.controlRoute = course.controlRoute;
    this.route = course.route;
    this.samples = course.samples;
    this.projectMainRoad = roadProjection(this.samples, roadHalfWidth + shoulderAllowance + 1);
    // The timing stripe sits on the opening straight, clear of the corner at route[0].
    const finishStation = (map.startFraction ?? timingGateFraction) * this.samples.length / this.route.length;
    const first = Math.floor(finishStation);
    this.finishSamples = Math.ceil(finishStation);
    this.finishLine = this.samples[first].clone().lerp(this.samples[first + 1], finishStation - first);
    this.finishForward = this.samples[first + 1].clone().sub(this.samples[first]).normalize();
    this.finishYaw = Math.atan2(this.finishForward.x, this.finishForward.z);
    this.gateLines = this.route.map((point, gate) => {
      if (!gate) return {point: this.finishLine, forward: this.finishForward};
      const i = gate * this.samples.length / this.route.length;
      return {point, forward: tangentAt(this.samples, i, true)};
    });
    this.timingLines = new Map([[0, this.gateLines[0]]]);
    this.sampleDistances = [0];
    for (let i = 0; i < this.samples.length; i++) {
      const next = this.samples[(i + 1) % this.samples.length];
      this.sampleDistances.push(this.sampleDistances[i] + this.samples[i].distanceTo(next));
    }
    this.courseLength = this.sampleDistances.at(-1);
    this.gravelSegments = map.id === "mesa" ? this.samples.map((_, i) => gravelAt(this.sampleDistances[i] / this.courseLength)) : null;
    this.corners = courseCorners(this.samples, this.sampleDistances, this.controlRoute.length);
    this.timingOffset = this.sampleDistances[first] + this.samples[first].distanceTo(this.finishLine);
    this.roadSurfaceY = 0.052;
    this.shortcutRoads = planShortcutRoads(this.controlRoute, map.shortcuts || [], this.roadSurfaceY, this.projectMainRoad);
    for (const road of this.shortcutRoads) {
      road.gateLines = road.points.map((point, i) => ({point, forward: tangentAt(road.points, i, false)}));
    }
    this.flyovers = flyoverLayouts(map.id, this.samples, this.controlRoute.length);
    this.destructibles = [];

    this.boundaryRadius =
      Math.max(...this.controlRoute.map((p) => Math.hypot(p.x, p.z))) + 110;

    this.markers = [];
    this.traffic = [];
    this.crossings = [];
    this.tunnelSpans = [];
    this.materials = [];
    this.materialCache = new Map();
    this.batchBox = box;
    this.textures = [];
    this.cityLights = [];
    this.geometries = [];

    this.instancedBatches = new Map();

    this.cityBuildings = [];
    this.streetEmitters = [];
    this.landmarkAnchors = [];
    const park = map.environment?.park;
    if (park) {
      const centre = this.findCityParcel(new THREE.Vector3(park.x, 0, park.z), park.radius);
      if (centre) this.cityPark = {x: centre.x, z: centre.z, radius: park.radius};
    }

    this.citySeed = map.id.length * 131 + 314;

    this.lowPower = compact;

    this.quality = this.lowPower
      ? {
          buildingCap: map.environment?.maxBuildingsMobile ?? 42,
          landmarkCap: 6,
          streetStride: 2,
          skylineCount: 30,
          pointLights: 0,
        }
      : {
          buildingCap: Math.min(map.environment?.maxBuildingsDesktop ?? 60, 60),
          landmarkCap: 7,
          streetStride: 1,
          skylineCount: 36,
          pointLights: 0,
        };

    this.building = this.buildStages(layout);
    if (!deferBuild) for (const _ of this.building) { /* Complete before returning to a synchronous caller. */ }
  }

  async finishBuild(cancelled) {
    let start=performance.now();
    for (const _ of this.building) {
      if (performance.now()-start<3.5) continue;
      await new Promise(resolve=>requestAnimationFrame(()=>setTimeout(resolve,0)));
      if (cancelled()) return false;
      start=performance.now();
    }
    return true;
  }

  trackGeometry(geometry) {
    this.geometries.push(geometry);
    return geometry;
  }

  material(options) {
    // Texture.toJSON encodes its pixels before a JSON replacer can inspect it.
    // Look up materials by texture identity without reading back the canvas.
    const keyOptions = {};
    for (const [name, value] of Object.entries(options)) {
      keyOptions[name] = value?.isTexture ? value.uuid : value;
    }
    const cacheKey = JSON.stringify(keyOptions);
    if (this.materialCache.has(cacheKey))
      return this.materialCache.get(cacheKey);
    const material = new THREE.MeshStandardMaterial(options);

    this.materials.push(material);
    this.materialCache.set(cacheKey, material);

    if (options.map) {
      this.textures.push(options.map);
    }

    return material;
  }

  physical(options) {
    const { transmission, clearcoat, clearcoatRoughness, ...standard } =
      options;
    return this.material(standard);
  }

  basic(options) {
    const material = new THREE.MeshBasicMaterial(options);

    this.materials.push(material);

    if (options.map) {
      this.textures.push(options.map);
    }

    return material;
  }

  *buildStages(layout) {
    const isNeon = this.map.id === "neon";

    this.scene.background = new THREE.Color(isNeon ? 0x020711 : this.map.sky);

    this.scene.fog = new THREE.FogExp2(
      isNeon ? 0x142438 : this.map.fog,
      isNeon ? 0.0038 : 0.0035,
    );

    this.guidanceFocus = new THREE.Vector2(1e6, 1e6);
    this.buildRoadMaterials(isNeon);
    yield;
    this.buildGround(isNeon);
    this.buildSky();
    yield;

    if (isNeon) {
      yield* this.buildNightCity();
    } else {
      this.buildRegionalWorld();
    }

    yield* this.buildRoute();
    yield;
    this.buildCheckpoints();
    yield;
    this.buildRegionalDetails();
    yield;
    if (isNeon) {
      streetFrontage(this,seeded(873),box);
      this.flushCityInstances();
    }
    this.buildAtmosphere();
    yield;
    if (this.openTraffic) this.buildTraffic();
    batchWorld(this);
    yield;
    if (isNeon) addNeighborhood(this);
    yield;
    const scenery = makeSceneryKit(this);
    addCourseLandmarks(this, scenery);
    this.landmark = makeDistrictLandmark(this, scenery);
    this.finishMarshal = makeFinishMarshal(this, scenery);
    this.addDistrictShadows();
    yield;
    addRegionalBlocks(this,layout.blocks);
    yield;
    const planterShrubs = furnishRoadside(this, layout.lots);
    yield;
    plantDistrict(this, [...layout.plants,...planterShrubs]);
    yield;
    this.streetLife = makeStreetLife(this,layout.lots);
    if (isNeon) installStreetLighting(this);
    for (const car of this.traffic) applyStreetLighting(car.mesh, this.streetLighting);
    this.createVisibilityCells();
  }

  addDistrictShadows() {
    const file = this.map.id + (this.lowPower ? "-compact" : "");
    const material = this.basic({
      color: 0x17212b,
      transparent: true,
      opacity: this.map.id === "neon" ? .24 : .43,
      depthWrite: false,
      toneMapped: false,
    });
    const shade = new THREE.Mesh(
      this.trackGeometry(new THREE.PlaneGeometry(districtSize, districtSize)),
      material,
    );
    shade.name = "District ground shadows";
    shade.visible = false;
    shade.rotation.x = -Math.PI / 2;
    shade.position.y = this.roadSurfaceY + .018;
    // Compound landmark silhouettes cross sidewalks and the main road, while
    // the real depth buffer keeps the shading underneath every flyover deck.
    shade.renderOrder = -1;
    this.group.add(shade);
    const strength = { value: 0 };
    const texture = new THREE.TextureLoader().load(
      new URL(`./shadows/${file}.webp`, import.meta.url).href,
      () => {
        if (this.disposed) return;
        shade.visible = true;
        strength.value = this.map.id === "neon" ? .25 : .45;
      },
    );
    material.alphaMap = texture;
    this.streetLighting = { texture, strength };
    this.textures.push(texture);
  }

  buildRoadMaterials(isNeon) {
    this.asphaltTexture = aggregateTexture();
    this.asphaltTexture.repeat.set(5.8,4.4);
    this.asphaltTexture.anisotropy = 4;

    this.roadMat = this.physical({
      color: {neon:0xc7ced0,coast:0xd8d1c7,dock:0xb7bdc1,mesa:0xd8c5b2}[this.map.id],
      roughness: isNeon ? (this.lowPower ? 0.58 : 0.5) : 0.72,
      metalness: 0.13,
      clearcoat: isNeon ? 0.42 : 0.2,
      clearcoatRoughness: 0.34,
      map: this.asphaltTexture,
      envMapIntensity: isNeon ? .36 : .16,
      bumpMap: this.asphaltTexture,
      bumpScale: isNeon ? .016 : .035,
    });

    this.roadEdgeMat = this.material({
      color: {neon:0x20272d,coast:0x777a73,dock:0x49474a,mesa:0xb19b7b}[this.map.id],
      roughness: 0.83,
      metalness: 0.1,
    });

    const sidewalkTexture = this.map.id === "mesa" ? districtGround("mesa") :
      this.map.id==="dock" ? districtGround("dock") : paverTexture();
    sidewalkTexture.repeat.set(this.map.id==="mesa"?2.5:6.0,this.map.id==="mesa"?1.4:4.0);

    this.sidewalkMat = this.material({
      color: 0xffffff,
      roughness: 0.91,
      metalness: 0.03,
      map: sidewalkTexture,
    });

    this.curbMat = this.material({
      color: 0x444a4f,
      roughness: 0.76,
      metalness: 0.12,
    });

    this.drainMat = this.material({
      color: 0x1b2024,
      roughness: 0.7,
      metalness: 0.5,
    });

    this.lineMat = this.basic({
      color: isNeon ? 0xf2f4f4 : 0xf3e5c8,
    });

    this.edgeLineMat = this.basic({
      color: isNeon ? 0x7eddf7 : 0xffdb98,
      transparent: true,
      opacity: 0.46,
    });

    this.rumbleMat = this.basic({
      color: isNeon ? 0x5ce8ff : 0xe7b45b,
      transparent: true,
      opacity: 0.62,
    });

    this.neonSpillMat = this.basic({
      color: isNeon ? 0x45dfff : 0xffdb98,
      transparent: true,
      opacity: isNeon ? 0.16 : 0.08,
      depthWrite: false,
    });
  }

  buildGround(isNeon) {
    const groundTexture = isNeon ? paverTexture() : districtGround(this.map.id);
    groundTexture.repeat.setScalar(districtSize / (isNeon ? 4.85 : 10.37));

    const ground = mesh(
      this.group,
      this.trackGeometry(new THREE.PlaneGeometry(districtSize, districtSize)),
      this.material({
        map: groundTexture,
        color:isNeon ? 0x8e908d : 0xffffff,
        roughness: 0.96,
        metalness: 0.02,
      }),
      [0, isNeon ? -.095 : -.35, 0],
      [1, 1, 1],
      [-Math.PI / 2, 0, 0],
      false,
    );

    ground.receiveShadow = true;
    this.groundMat = ground.material;
    if (!isNeon) groundCover(this, this.groundMat, groundTexture.repeat.x);
  }

  buildSky() {
    const urban=this.map.id==="neon";
    const texture=districtTexture(skies[this.map.id],this.map.sky);
    const probeName=urban?"meridian":this.map.id;
    const url=new URL(`./horizons/${probeName}-light.hdr`,import.meta.url).href;
    this.lightingReady=lightProbe(url).catch(async error=>{
      if(urban || this.disposed)throw error;
      const image=new Image();image.src=skies[this.map.id];
      await image.decode();
      const reduced=document.createElement("canvas");reduced.width=256;reduced.height=128;
      reduced.getContext("2d").drawImage(image,0,0,256,128);
      const light=new THREE.CanvasTexture(reduced);
      light.colorSpace=THREE.SRGBColorSpace;light.mapping=THREE.EquirectangularReflectionMapping;
      return light;
    }).then(light=>{
      if(this.disposed){light.dispose();return;}
      this.textures.push(light);
      this.skyReflection=light;this.scene.environment=light;
      this.scene.environmentIntensity=urban?.98:.72;
    }).catch(()=>{});
    // The panorama and baked roughness levels come from the same location.
    texture.colorSpace = THREE.SRGBColorSpace;
    this.skyPlate=texture;
    const sky=panorama(texture);
    this.group.add(sky);
    this.materials.push(sky.material);this.trackGeometry(sky.geometry);
    this.textures.push(texture);
  }

  *buildRoute() {
    const points = this.samples;

    const g = this.group;

    const surface = this.trackGeometry(createRibbonGeometry(points, roadHalfWidth, .05, 16));
    const texture = districtGround("gravel");
    texture.repeat.set(2,2);
    const aggregate = {neon:0xb7aaa1, coast:0xe1d1b6, dock:0xb8ae9e, mesa:0xd4c5af};
    this.gravelMat = this.material({color:aggregate[this.map.id],map:texture,roughness:1,side:THREE.DoubleSide});
    if (this.gravelSegments) {
      let first = 0;
      for (let i = 1; i <= points.length; i++) {
        if (i === points.length || this.gravelSegments[first] !== this.gravelSegments[i]) {
          surface.addGroup(first * 6, (i - first) * 6, Number(this.gravelSegments[first]));
          first = i;
        }
      }
    }
    const road = new THREE.Mesh(surface, this.gravelSegments ? [this.roadMat,this.gravelMat] : this.roadMat);

    road.name = "Main road pavement";
    road.receiveShadow = true;

    road.userData.worldOwned = true;

    g.add(road);

    const edge = new THREE.Mesh(
      this.trackGeometry(createRibbonGeometry(points, 11.75, -0.015, 16)),
      this.roadEdgeMat,
    );

    edge.receiveShadow = true;

    edge.userData.worldOwned = true;

    g.add(edge);

    const sidewalk = new THREE.Mesh(
      this.trackGeometry(createRibbonGeometry(points, 13.35, -0.05, 18)),
      this.sidewalkMat,
    );

    sidewalk.receiveShadow = true;

    sidewalk.userData.worldOwned = true;

    g.add(sidewalk);
    this.gridPavement=[road,edge,sidewalk];

    if (this.map.id === "mesa" || this.map.id === "coast") this.addRoadVerge(points);
    this.addRoadMarkings(points);

    this.addRouteGuidanceArrows(points);
    yield;

    this.addRoadSurfaceDetails();

    this.addSidewalkDetails();
    yield;

    if (this.map.id === "neon") {
      this.buildSelectedIntersections();

      this.buildUnderpass(9 / gatesPerSegment, 10 / gatesPerSegment);

      this.buildBridgeRails(13 / gatesPerSegment, 14 / gatesPerSegment);
    }

    for (const layout of this.flyovers) this.buildFlyover(layout);
    this.buildMapSetPieces();
    yield;

    this.buildShortcutRoads();
    yield;

    this.addCourseDressing();

    this.addRoadBarrierSystems();
    yield;

    this.addDestructibleRoadTowers();
  }

  addRoadVerge(points) {
    const desert = this.map.id === "mesa";
    const color = desert ? 0xd1a17a : 0xb4ac93;
    const positions = [], uvs = [], colors = [], indices = [];
    const texture = districtGround(desert ? "gravel" : "sand");
    texture.repeat.set(1,1);
    const material = this.material({map:texture, color, vertexColors:true, roughness:1, side:THREE.DoubleSide});
    for (const side of [-1,1]) {
      const offset = positions.length/3;
      for (let i=0; i<points.length; i++) {
        const center=points[i], tangent=tangentAt(points,i);
        const distance=this.sampleDistances[i];
        const lip=13.2;
        const fan=lip+1.3+1.8*(1+Math.sin(distance*.041+side))+.95*Math.sin(distance*.16);
        for(const [width,height,tint] of [[lip,-.12,.84],[fan,-.33,1]]) {
          const x=center.x+side*tangent.z*width,z=center.z-side*tangent.x*width;
          positions.push(x,height,z);
          uvs.push(x*.20,z*.20);
          colors.push(tint,tint,tint);
        }
        const a=offset+2*i,b=offset+2*((i+1)%points.length);
        // Bays expose the water under the bridge deck.
        if (!desert && isOpenWater(center.x,center.z)) continue;
        indices.push(a,b,a+1,b,b+1,a+1);
      }
    }
    const g=this.trackGeometry(new THREE.BufferGeometry());
    g.setAttribute("position",new THREE.Float32BufferAttribute(positions,3));
    g.setAttribute("uv",new THREE.Float32BufferAttribute(uvs,2));
    g.setAttribute("color",new THREE.Float32BufferAttribute(colors,3));
    g.setIndex(indices);
    g.computeVertexNormals();
    const verge=new THREE.Mesh(g,material);
    verge.name="Graded roadside shoulder";verge.receiveShadow=true;
    this.group.add(verge);
  }

  buildShortcutRoads() {
    if (!this.shortcutRoads.length) return;

    const deckMat = this.material({
      color: 0x1e252d,
      roughness: 0.52,
      metalness: 0.22,
    });

    const railMat = this.material({
      color: 0x404950,
      roughness: 0.64,
      metalness: 0.46,
    });

    const glowMat = this.basic({
      color: this.map.accent,
      transparent: true,
      opacity: 0.66,
    });

    const branchArrows = [];
    const arrowTransform = new THREE.Object3D();

    for (const shortcut of this.shortcutRoads) {
      const { points, elevated, heightProfile } = shortcut;
      shortcut.halfWidth = shortcutHalfWidth;
      // At a level fork, the main road's continuous paint must win the depth test.
      // The branch lifts onto its own visible deck as soon as the ramp rises.
      const asphaltHeight = heightProfile.map(h => h - .025 * (1 - THREE.MathUtils.smoothstep(h, this.roadSurfaceY, this.roadSurfaceY + .25)));
      const edgeHeight = asphaltHeight.map(h => h + .006);
      const road = new THREE.Mesh(
        this.trackGeometry(
          createRibbonGeometry(points, shortcutHalfWidth, asphaltHeight, 15, false),
        ),
        this.gravelMat,
      );
      road.name = "Shortcut pavement";
      road.receiveShadow = true;
      road.userData.worldOwned = true;
      this.group.add(road);

      for (const arrow of shortcutArrowPlacements(shortcut, this.lowPower ? 20 : 14)) {
        // Keep the first gold arrow off the green centre line in a shared junction.
        if (arrow.y < this.roadSurfaceY + .5 && this.projectMainRoad(arrow).distance < 3.25) continue;
        arrowTransform.rotation.set(arrow.pitch, arrow.yaw, 0, "YXZ");
        arrowTransform.position.set(arrow.x, arrow.y + .15, arrow.z);
        arrowTransform.scale.set(1.55, 1, 1.85);
        arrowTransform.updateMatrix();
        branchArrows.push(arrowTransform.matrix.clone());
      }
      const entrance = points[2], heading = tangentAt(points, 2, false);
      const entryYaw = Math.atan2(heading.x, heading.z);
      let sign;
      for (const setback of [14, 20, 28, 36]) {
        for (const side of [1, -1]) {
          const candidate = localPoint(entrance, entryYaw, side * setback, heightProfile[2] + 3, 0);
          if (this.clearForRoadside(candidate, 4.5) && !this.nearCrossStreet(candidate, 4.5)) { sign = candidate; break; }
        }
        if (sign) break;
      }
      if (sign) {
        mesh(this.group, box, railMat, [sign.x, (sign.y - 1) / 2, sign.z], [.22, sign.y - 1, .22], [0,entryYaw,0]);
        this.addPanel(sign, entryYaw + Math.PI, shortcut.label, "LOOSE GRAVEL", 8, 2);
      }

      const edges = [
        this.createContinuousLine(
          points,
          -7.65,
          0.05,
          edgeHeight,
          false,
        ),
        this.createContinuousLine(
          points,
          7.65,
          0.05,
          edgeHeight,
          false,
        ),
      ];
      edges.forEach((edge) => {
        edge.name = "Shortcut edge line";
        edge.material = glowMat;
        edge.userData.worldOwned = true;
        this.group.add(edge);
      });

      for (let i = 3; !elevated && i < points.length - 3; i += 5) {
        const p = points[i];
        const t = tangentAt(points, i);
        const yaw = Math.atan2(t.x, t.z);
        const side = new THREE.Vector3(-t.z, 0, t.x);

        for (const sign of [-1, 1]) {
          const rail = p.clone().addScaledVector(side, sign * 8.6);
          const h = heightProfile[i];
          if (this.projectMainRoad(rail).distance <= roadHalfWidth + .8) continue;
          mesh(
            this.group,
            box,
            railMat,
            [rail.x, h + 0.72, rail.z],
            [0.28, 1.24, 1.3],
            [0, yaw, 0],
          );
        }
      }

      if (elevated) {
        const span = rampSpan(shortcut);
        const deckEdge = shortcutHalfWidth + .65;
        this.addCourseSlab("Shortcut deck", span, -deckEdge, deckEdge, -.72, -.045, deckMat);
        for (const side of [-1, 1]) {
          const offset = side * (deckEdge - .12);
          const runs = clearRailRuns(span, offset, edge => this.clearForRail(edge, shortcut));
          for (const run of runs) {
            this.addCourseSlab("Shortcut parapet", run, offset - .12, offset + .12, 0, .88, railMat);
          }
        }
        const length = span.at(-1).length;
        for (let distance = 32; distance < length - 16; distance += 32) {
          const [station] = trimSpan(span, distance, distance);
          const underside = station.point.y - .72;
          if (underside < 1.3) continue;
          const yaw = Math.atan2(-station.normal.z, station.normal.x);
          // A full-width cap on one or both columns supports the span.
          // Leave every part of a lower driving lane and its shoulder free.
          const feet = [-5.75, 5.75].map(x => offsetStation(station, x, 0))
            .filter(foot => this.projectMainRoad(foot).distance > roadHalfWidth + 2.1 &&
              this.shortcutRoads.every(other => other === shortcut ||
                nearestPointOnPath(foot, other.points, false).distance > shortcutHalfWidth + 2.1));
          if (!feet.length) continue;
          const capHeight = .46;
          // A column can clear the lower road while its wider beam still overhangs it.
          const capClear = [-7.25, -5, -2.5, 0, 2.5, 5, 7.25].every(offset =>
            this.clearForRail(offsetStation(station, offset, -.72 - capHeight), shortcut));
          if (!capClear) continue;
          mesh(this.group, box, railMat, [station.point.x, underside - capHeight / 2, station.point.z],
            [14.45, capHeight, 1.05], [0,yaw,0]);
          for (const foot of feet) {
            mesh(this.group, box, deckMat, [foot.x,(underside - capHeight)/2,foot.z],
              [1.02,underside - capHeight,1.15], [0,yaw,0]);
          }
        }
      }
    }
    this.installInstance("shortcutArrows", routeArrowGeo,
      this.guidanceMaterial(0xffc870, .96),
      branchArrows);
  }

  createSignTexture(title, subtitle, accent = this.map.accent) {
    return makeCanvasTexture(
      (ctx, w, h) => {
        const gradient = ctx.createLinearGradient(0, 0, w, h);
        gradient.addColorStop(0, "#07101a");
        gradient.addColorStop(0.56, "#111522");
        gradient.addColorStop(1, "#261338");
        ctx.fillStyle = gradient;
        ctx.fillRect(0, 0, w, h);

        ctx.globalAlpha = 0.26;
        ctx.fillStyle = accent;
        for (let i = -2; i < 6; i++) {
          ctx.fillRect(i * 118, h * 0.72, 82, 8);
        }
        ctx.globalAlpha = 1;

        ctx.strokeStyle = accent;
        ctx.lineWidth = 7;
        ctx.strokeRect(9, 9, w - 18, h - 18);

        ctx.fillStyle = "#f7fbff";
        ctx.font = "700 54px Arial";
        ctx.fillText(title.toUpperCase(), 28, 74);

        ctx.fillStyle = accent;
        ctx.font = "700 21px Arial";
        ctx.fillText(subtitle.toUpperCase(), 31, 111);
      },
      512,
      128,
    );
  }

  addPanel(position, yaw, title, subtitle, width = 13.5, height = 3.4) {
    const texture = this.createSignTexture(title, subtitle);
    const material = this.basic({
      map: texture,
      side: THREE.FrontSide,
      toneMapped: false,
    });

    const panel = mesh(
      this.group,
      this.trackGeometry(new THREE.PlaneGeometry(width, height)),
      material,
      [position.x, position.y, position.z],
      [1, 1, 1],
      [0, yaw, 0],
    );

    panel.name = `Road sign: ${title}`;
    panel.userData.worldOwned = true;
    const back = panel.clone();
    back.position.add(
      new THREE.Vector3(-Math.sin(yaw) * 0.03, 0, -Math.cos(yaw) * 0.03),
    );
    back.rotation.y += Math.PI;
    this.group.add(back);
    return panel;
  }

  addCourseDressing() {
    const accent = this.basic({
      color: this.map.accent,
      transparent: true,
      opacity: this.map.id === "neon" ? 0.9 : 0.72,
    });

    const dark = this.material({
      color: 0x10151c,
      roughness: 0.62,
      metalness: 0.62,
    });

    const warning = this.basic({ color: 0xffcc68, side: THREE.DoubleSide, toneMapped: false });
    const matrix = new THREE.Matrix4(), q = new THREE.Quaternion();
    const up = new THREE.Vector3(0, 1, 0);
    const chevrons = [], boards = [], supports = [];

    const start = this.finishLine;
    const startYaw = this.finishYaw;
    if (this.mode === "escape") {
      const post=localPoint(start,startYaw,13.7,1.9,1.0);
      mesh(this.group,box,dark,[post.x,post.y,post.z],[.35,3.8,.35],[0,startYaw,0]);
      this.addPanel(localPoint(start,startYaw,13.7,3.28,.78),startYaw,"HELICOPTER PICKUP",this.map.getaway.pickup,4.9,1.35);
    } else {
      for (const side of [-1, 1]) {
        const post = localPoint(start, startYaw, side * 10.8, 3.6, -1.6);
        mesh(
          this.group,
          box,
          dark,
          [post.x, post.y, post.z],
          [0.32, 7.2, 0.32],
          [0, startYaw, 0],
        );
      }

      mesh(
        this.group,
        box,
        accent,
        [start.x, 7.1, start.z],
        [22.0, 0.22, 0.42],
        [0, startYaw, 0],
      );

      this.addPanel(
        localPoint(start, startYaw, 0, 5.7, -1.9),
        startYaw,
        "START / FINISH",
        this.map.name,
        11.6,
        2.45,
      );
    }

    const billboardCount = this.lowPower ? 2 : 4;
    for (let i = 0; i < billboardCount; i++) {
      const index =
        (2 + i * Math.floor(this.route.length / billboardCount)) %
        this.route.length;
      const side = i % 2 ? -1 : 1;
      const yaw = this.segmentAngle(index);
      const label = i % 3 === 0 ? "NITRO" : i % 3 === 1 ? "APEX" : "TOUCHDRIVE";
      const pos = localPoint(this.route[index], yaw, side * 22.5, 5.2, 0);
      if (this.nearCrossStreet(pos, 5.2) || !this.clearForRoadside(pos, 5.2)) continue;

      mesh(
        this.group,
        box,
        dark,
        [pos.x, 2.3, pos.z],
        [0.24, 4.6, 0.24],
        [0, yaw, 0],
      );
      this.addPanel(pos, yaw, label, "LET’S RACE BABY SERIES", 10.2, 2.75);
    }

    const stride = this.samples.length / this.route.length;
    for (let i = 1; i < this.route.length; i++) {
      const index = i * stride, reach = Math.floor(stride / 2);
      const before = tangentAt(this.samples, index - reach);
      const after = tangentAt(this.samples, index + reach);
      const turn = before.x * after.z - before.z * after.x;
      if (Math.abs(turn) < .18) continue;
      const direction = tangentAt(this.samples, index);
      const yaw = Math.atan2(direction.x, direction.z);
      const outside = turn > 0 ? 1 : -1;
      for (const along of [-4.5, 0, 4.5]) {
        const base = localPoint(this.samples[index], yaw, outside * 13.1, 0, along);
        if (!this.clearForRoadside(base, 1.35)) continue;
        matrix.compose(base.clone().setY(.73), q.identity(), new THREE.Vector3(.14, 1.46, .14));
        supports.push(matrix.clone());
        matrix.compose(base.clone().setY(1.65), q.setFromAxisAngle(up, yaw), new THREE.Vector3(1.85, 1.22, .12));
        boards.push(matrix.clone());
        const face = localPoint(base, yaw, 0, 1.65, -.075);
        const arrowYaw = outside > 0 ? yaw + Math.PI : yaw;
        matrix.compose(face, q.setFromAxisAngle(up, arrowYaw), new THREE.Vector3(1, 1, 1));
        chevrons.push(matrix.clone());
      }
    }
    this.installInstance("courseChevronSupports", box, dark, supports);
    this.installInstance("courseChevronBoards", box, dark, boards);
    this.installInstance("courseChevrons", turnChevron, warning, chevrons);
  }

  clearForRoadside(position, margin = 0) {
    if (this.projectMainRoad(position).distance <= roadHalfWidth + margin) return false;
    return this.shortcutRoads.every(road =>
      nearestPointOnPath(position, road.points, false).distance > shortcutHalfWidth + margin);
  }

  clearForRail(edge, owner) {
    const obstructs = (distance, half, height) =>
      distance <= half + .65 && edge.y < height + 4.3 && edge.y + 1.3 > height;
    if (obstructs(this.projectMainRoad(edge).distance, roadHalfWidth, this.roadSurfaceY)) return false;
    return this.shortcutRoads.every(road => {
      if (road === owner) return true;
      const hit = nearestPointOnPath(edge, road.points, false);
      const h = THREE.MathUtils.lerp(road.heightProfile[hit.index], road.heightProfile[hit.index + 1], hit.fraction);
      return !obstructs(hit.distance, shortcutHalfWidth, h);
    });
  }

  installRoadside(key, geometry, material, matrices) {
    const point = new THREE.Vector3();
    const clear = matrices.filter(matrix => {
      for (const x of [-.5, .5]) {
        for (const z of [-.5, 0, .5]) {
          point.set(x, 0, z).applyMatrix4(matrix);
          if (!this.clearForRoadside(point, .15)) return false;
        }
      }
      return true;
    });
    this.installInstance(key, geometry, material, clear);
  }

  addRoadBarrierSystems() {
    const concrete = this.material({
      color: 0x86817b,
      roughness: 0.94,
      metalness: 0.02,
    });

    const steel = this.material({
      color: 0x68747c,
      roughness: 0.46,
      metalness: 0.78,
    });

    const white = this.basic({
      color: 0xf2f7f7,
      transparent: true,
      opacity: 0.9,
    });

    const green = this.material({
      color: 0x182b22,
      roughness: 0.98,
      metalness: 0,
    });

    const q = new THREE.Quaternion();
    const matrix = new THREE.Matrix4();
    const kRails = [];
    const guardRails = [];
    const posts = [];
    const delineators = [];
    const medians = [];

    for (let i = 0; i < this.route.length; i++) {
      const p = this.route[i];
      const prev = tangentAt(this.route, i - 1);
      const next = tangentAt(this.route, i);
      const turn = prev.x * next.z - prev.z * next.x;
      const station = i * this.samples.length / this.route.length;
      const tangent = tangentAt(this.samples, station);
      const yaw = Math.atan2(tangent.x, tangent.z);
      const side = new THREE.Vector3(-tangent.z, 0, tangent.x);

      if (Math.abs(turn) > 0.12) {
        const outside = turn > 0 ? -1 : 1;
        const base = p.clone().addScaledVector(side, outside * 13.35);

        matrix.compose(
          base.clone().setY(this.roadSurfaceY + 0.58),
          q.setFromAxisAngle(new THREE.Vector3(0, 1, 0), yaw),
          new THREE.Vector3(0.24, 0.42, 5.8),
        );
        guardRails.push(matrix.clone());

        for (let j = -1; j <= 1; j++) {
          matrix.compose(
            p
              .clone()
              .addScaledVector(side, outside * 13.65)
              .addScaledVector(tangent, j * 2.2)
              .setY(this.roadSurfaceY + 0.52),
            q.identity(),
            new THREE.Vector3(0.13, 1.04, 0.13),
          );
          posts.push(matrix.clone());
        }
      }

      if (i % 5 === 2) {
        for (const sign of [-1, 1]) {
          matrix.compose(
            p
              .clone()
              .addScaledVector(side, sign * 12.15)
              .setY(this.roadSurfaceY + 0.42),
            q.setFromAxisAngle(new THREE.Vector3(0, 1, 0), yaw),
            new THREE.Vector3(0.36, 0.84, 3.6),
          );
          kRails.push(matrix.clone());
        }
      }

      if (i % 4 === 0) {
        matrix.compose(
          p
            .clone()
            .addScaledVector(side, 15.2)
            .setY(this.roadSurfaceY + 0.12),
          q.setFromAxisAngle(new THREE.Vector3(0, 1, 0), yaw),
          new THREE.Vector3(0.7, 0.24, 5.2),
        );
        medians.push(matrix.clone());

        for (const sign of [-1, 1]) {
          matrix.compose(
            p
              .clone()
              .addScaledVector(side, sign * 12.3)
              .setY(this.roadSurfaceY + 0.76),
            q.identity(),
            new THREE.Vector3(0.1, 1.35, 0.1),
          );
          delineators.push(matrix.clone());
        }
      }
    }

    this.installRoadside("jerseyBarriers", box, concrete, kRails);
    this.installRoadside("guardRailBeams", box, steel, guardRails);
    this.installRoadside("guardRailPosts", poleGeo, steel, posts);
    this.installRoadside("delineatorPosts", poleGeo, white, delineators);
    this.installRoadside("medianIslands", box, green, medians);
  }

  addDestructibleRoadTowers() {
    const concreteMat = this.material({
      color: 0x8b8580,
      roughness: 0.92,
      metalness: 0.02,
    });

    const plasticMat = this.material({
      color: 0xd87135,
      roughness: 0.62,
      metalness: 0.05,
    });

    const metalMat = this.material({
      color: 0x5c666d,
      roughness: 0.45,
      metalness: 0.72,
    });

    const stripeMat = this.basic({
      color: this.map.id === "mesa" ? 0xffd05a : 0xf3f7ff,
      transparent: true,
      opacity: 0.9,
    });

    const count = Math.min(this.lowPower ? 5 : 9, this.route.length - 3);

    for (let n = 0; n < count; n++) {
      const i = 2 + ((n * 3) % (this.route.length - 3));
      const p = this.route[i];
      const t = tangentAt(this.route, i);
      const side = new THREE.Vector3(-t.z, 0, t.x);
      const roadside = n % 2 ? -21.5 : 21.5;
      const pos = p.clone().addScaledVector(side, roadside);
      const yaw = Math.atan2(t.x, t.z);
      const style = n % 3;
      if (!this.clearForRoadside(pos, 3.2)) continue;

      const barrier = new THREE.Group();
      barrier.position.set(pos.x, this.roadSurfaceY, pos.z);
      barrier.rotation.y = yaw;
      barrier.userData.worldOwned = true;
      barrier.userData.destructible = true;
      barrier.userData.radius = style === 0 ? 3.2 : 2.7;
      barrier.userData.alive = true;

      if (style === 0) {
        mesh(barrier, box, concreteMat, [0, 0.42, 0], [5.8, 0.84, 0.78]);
        mesh(barrier, box, concreteMat, [0, 0.95, 0], [4.8, 0.34, 0.46]);
        mesh(
          barrier,
          box,
          stripeMat,
          [-1.55, 1.16, -0.27],
          [1.25, 0.12, 0.06],
          [0, 0, 0.42],
        );
        mesh(
          barrier,
          box,
          stripeMat,
          [1.55, 1.16, -0.27],
          [1.25, 0.12, 0.06],
          [0, 0, -0.42],
        );
      } else if (style === 1) {
        mesh(barrier, box, metalMat, [0, 4.1, 0], [0.38, 8.2, 0.38]);
        mesh(barrier, box, metalMat, [0, 7.95, 0], [3.7, 0.14, 0.14]);
        mesh(
          barrier,
          box,
          metalMat,
          [-1.35, 5.95, 0],
          [0.12, 4.0, 0.12],
          [0, 0, 0.34],
        );
        mesh(
          barrier,
          box,
          metalMat,
          [1.35, 5.95, 0],
          [0.12, 4.0, 0.12],
          [0, 0, -0.34],
        );
        mesh(barrier, box, stripeMat, [0, 2.0, -0.24], [1.4, 0.2, 0.05]);
      } else {
        for (const x of [-1.6, 0, 1.6]) {
          mesh(
            barrier,
            lowCylinderGeo,
            plasticMat,
            [x, 0.72, 0],
            [0.52, 1.44, 0.52],
          );
          mesh(barrier, box, stripeMat, [x, 1.08, -0.48], [0.76, 0.12, 0.05]);
          mesh(barrier, box, stripeMat, [x, 0.46, -0.48], [0.76, 0.12, 0.05]);
        }
        mesh(barrier, box, metalMat, [0, 1.58, 0], [4.6, 0.12, 0.12]);
      }

      if (style === 1) {
        for (const x of [-2.1, 2.1]) {
          mesh(
            barrier,
            lowCylinderGeo,
            plasticMat,
            [x, 0.48, 0.45],
            [0.28, 0.96, 0.28],
          );
          mesh(barrier, box, stripeMat, [x, 0.9, 0.2], [0.5, 0.09, 0.05]);
        }
      }

      this.group.add(barrier);
      barrier.userData.topY = new THREE.Box3().setFromObject(barrier).max.y;
      barrier.userData.footprints = barrier.children
        .filter(piece => piece.isMesh && !piece.material.transparent && piece.material !== stripeMat)
        .map(piece => modelFootprint(piece, barrier));
      this.destructibles.push(barrier);
    }
  }

  destroyDestructible(target, force = 1) {
    if (!target?.userData?.alive) return false;

    target.userData.alive = false;
    target.visible = false;
    target.position.y = -20;

    for (const child of target.children) {
      child.visible = false;
    }

    void force;
    return true;
  }

  guidanceMaterial(color, opacity) {
    const material = this.basic({ color, opacity, transparent: true, depthWrite: false, toneMapped: false, side: THREE.DoubleSide });
    const focus = this.guidanceFocus;
    material.onBeforeCompile = shader => {
      shader.uniforms.driverPosition = { value: focus };
      shader.vertexShader = "uniform vec2 driverPosition; varying float guideVisibility;\n" + shader.vertexShader;
      shader.vertexShader = shader.vertexShader.replace("#include <project_vertex>", `
        #include <project_vertex>
        vec4 marker = vec4(0.0, 0.0, 0.0, 1.0);
        #ifdef USE_INSTANCING
          marker = instanceMatrix * marker;
        #endif
        float separation = distance((modelMatrix * marker).xz, driverPosition);
        guideVisibility = smoothstep(3.3, 7.0, separation);
      `);
      shader.fragmentShader = "varying float guideVisibility;\n" + shader.fragmentShader;
      shader.fragmentShader = shader.fragmentShader.replace("#include <color_fragment>", "#include <color_fragment>\n diffuseColor.a *= guideVisibility;");
    };
    return material;
  }

  addRouteGuidanceArrows(points) {
    const matrices = [];
    const q = new THREE.Quaternion();
    const matrix = new THREE.Matrix4();
    const yAxis = new THREE.Vector3(0, 1, 0);
    const interval = this.lowPower ? 20 : 14;
    let travelled = interval;
    const material = this.guidanceMaterial(0x63ffd4, .88);

    for (let i = 0; i < points.length; i++) {
      travelled += points[i].distanceTo(points[(i + points.length - 1) % points.length]);
      if (travelled < interval) continue;
      travelled %= interval;
      const p = points[i];
      const t = tangentAt(points, i);
      const yaw = Math.atan2(t.x, t.z);

      matrix.compose(
        new THREE.Vector3(p.x, this.roadSurfaceY + 0.13, p.z),
        q.setFromAxisAngle(yAxis, yaw),
        new THREE.Vector3(1.25, 1, 1.45),
      );
      matrices.push(matrix.clone());
    }

    this.installInstance(
      "routeGuidanceArrows",
      routeArrowGeo,
      material,
      matrices,
    );
  }

  addRoadMarkings(points) {
    const coast = this.map.id === "coast", dock = this.map.id === "dock", mesa = this.map.id === "mesa";
    const amber = coast || dock ? this.basic({color:coast ? 0xe6ac52 : 0xe7b44e}) : this.lineMat;
    const lanes = coast ? [[-4.1,true],[-.16,false],[.16,false],[4.1,true]]
      : dock ? [[-4.5,true],[4.5,true]] : mesa ? [[0,true]] : [[-3.5,true],[0,false],[3.5,true]];
    const cadence = dock ? [3,6] : mesa ? [4,10] : [6,10];
    for (const [offset, dashed] of lanes) {
      const stripe = this.createDashedRibbon(points,offset,dock ? .11 : .075,this.roadSurfaceY+.006,dashed ? cadence : null);
      stripe.material = dock || (coast && !dashed) ? amber : this.lineMat;
      stripe.userData.worldOwned = true;
      this.group.add(stripe);
    }

    const edgeHeight = this.roadSurfaceY + .007;
    const edgeLeft = this.createDashedRibbon(points, -9.85, .046, edgeHeight, null);
    const edgeRight = this.createDashedRibbon(points, 9.85, .046, edgeHeight, null);

    edgeLeft.material = this.edgeLineMat;

    edgeRight.material = this.edgeLineMat;

    edgeLeft.userData.worldOwned = true;

    edgeRight.userData.worldOwned = true;

    this.group.add(edgeLeft, edgeRight);
    if (this.map.id === "neon") this.addApexPaint(points);
  }

  addApexPaint(points) {
    const vertices = [], colors = [];
    const pale = new THREE.Color(0xc2d5d3), teal = new THREE.Color(0x358b91);
    for (let i = 0; i < points.length; i++) {
      const a = points[i], b = points[(i + 1) % points.length];
      const before = a.clone().sub(points[(i + points.length - 1) % points.length]);
      const after = b.clone().sub(a);
      const length = after.length();
      const turn = Math.atan2(before.x * after.z - before.z * after.x, before.dot(after));
      if (Math.abs(turn) < .025 || (before.length() + length) / (2 * Math.abs(turn)) > 58) continue;
      const side = tangent => new THREE.Vector3(-tangent.z, 0, tangent.x).multiplyScalar(Math.sign(turn));
      const near = side(tangentAt(points, i)), far = side(tangentAt(points, (i + 1) % points.length));
      // Split each painted section by metres, so the alternating blocks keep a
      // constant length through a corner even when the centreline samples vary.
      let start = this.sampleDistances[i];
      const end = start + length;
      while (start < end - .0001) {
        const block = Math.floor((start + .00001) / 3.6);
        const next = Math.min(end, (block + 1) * 3.6);
        const u = (start - this.sampleDistances[i]) / length, v = (next - this.sampleDistances[i]) / length;
        const entry = a.clone().lerp(b, u), exit = a.clone().lerp(b, v);
        const n0 = near.clone().lerp(far, u).normalize(), n1 = near.clone().lerp(far, v).normalize();
        const edge = entry.clone().lerp(exit, .5).addScaledVector(n0, 9.4);
        if (this.shortcutRoads.every(road => nearestPointOnPath(edge, road.points, false).distance > shortcutHalfWidth + 3)) {
          const color = block % 2 ? teal : pale;
          for (const [base, normal, offset] of [[entry,n0,8.95],[exit,n1,8.95],[exit,n1,9.78],
            [entry,n0,8.95],[exit,n1,9.78],[entry,n0,9.78]]) {
            vertices.push(base.x + normal.x * offset, this.roadSurfaceY + .012, base.z + normal.z * offset);
            colors.push(color.r,color.g,color.b);
          }
        }
        start = next;
      }
    }
    const geometry = this.trackGeometry(new THREE.BufferGeometry());
    geometry.setAttribute("position", new THREE.Float32BufferAttribute(vertices,3));
    geometry.setAttribute("color", new THREE.Float32BufferAttribute(colors,3));
    const paint = new THREE.Mesh(geometry, this.basic({vertexColors:true, side:THREE.DoubleSide, toneMapped:false}));
    paint.name = "Meridian apex paint";
    this.group.add(paint);
  }

  createContinuousLine(points, laneOffset, width, y, closed = true) {
    const verts = [];
    const inds = [];

    for (let i = 0; i < points.length; i++) {
      const p = points[i];

      const t = tangentAt(points, i, closed);

      const s = new THREE.Vector3(-t.z, 0, t.x);

      const a = p.clone().addScaledVector(s, laneOffset + width);

      const b = p.clone().addScaledVector(s, laneOffset - width);

      const py =
        typeof y === "function"
          ? y(i, points.length)
          : Array.isArray(y)
            ? y[i]
            : y;

      verts.push(a.x, py, a.z, b.x, py, b.z);
    }

    for (let i = 0; i < (closed ? points.length : points.length - 1); i++) {
      const k = i * 2;

      const next = ((i + 1) % points.length) * 2;
      inds.push(
        k,
        next,
        k + 1,

        k + 1,
        next,
        next + 1,
      );
    }

    const geometry = this.trackGeometry(new THREE.BufferGeometry());

    geometry.setAttribute(
      "position",
      new THREE.Float32BufferAttribute(verts, 3),
    );

    geometry.setIndex(inds);

    geometry.computeVertexNormals();

    return new THREE.Mesh(geometry, this.lineMat);
  }

  createDashedRibbon(points, laneOffset, width, y, cadence) {
    const verts = [], indices = [];
    const period = cadence ? cadence[0] + cadence[1] : 0;
    for (let i=0;i<points.length;i++) {
      if (this.gravelSegments?.[i]) continue;
      const next = (i+1)%points.length;
      const a=points[i], b=points[next], ta=tangentAt(points,i), tb=tangentAt(points,next);
      const start=this.sampleDistances[i], end=this.sampleDistances[i+1], length=end-start;
      function paint(from,to) {
        if (to<=from) return;
        const k=verts.length/3;
        for (const d of [from,to]) {
          const t=(d-start)/length;
          for (const offset of [laneOffset+width,laneOffset-width]) {
            verts.push(THREE.MathUtils.lerp(a.x-ta.z*offset,b.x-tb.z*offset,t),y,
              THREE.MathUtils.lerp(a.z+ta.x*offset,b.z+tb.x*offset,t));
          }
        }
        indices.push(k,k+2,k+1,k+1,k+2,k+3);
      }
      if (!cadence) paint(start,end);
      else {
        // Authoring points can be hundreds of metres apart on an expressway.
        // Keep the visual speed cues in road metres through curves and straights.
        for(let stripe=Math.floor(start/period)*period;stripe<end;stripe+=period)
          paint(Math.max(start,stripe),Math.min(end,stripe+cadence[0]));
      }
    }
    const geometry=this.trackGeometry(new THREE.BufferGeometry());
    geometry.setAttribute("position",new THREE.Float32BufferAttribute(verts,3));
    geometry.setIndex(indices);
    geometry.computeVertexNormals();
    return new THREE.Mesh(geometry,this.lineMat);
  }

  addRoadSurfaceDetails() {
    const r = seeded(1201);

    const manholeMatrices = [];
    const patchMatrices = [];
    const drainMatrices = [];

    const matrix = new THREE.Matrix4();

    const q = new THREE.Quaternion();
    const up = new THREE.Vector3(0, 1, 0);
    const surface = this.roadSurfaceY;
    const sampleIndex = i => Math.round(i * this.samples.length / this.route.length) % this.samples.length;

    for (let i = 1; i < this.route.length; i += 3) {
      if (this.gravelSegments?.[sampleIndex(i)]) continue;
      const p = this.samples[sampleIndex(i)];

      const t = tangentAt(this.samples, sampleIndex(i));

      const yaw = Math.atan2(t.x, t.z);

      q.setFromAxisAngle(up, yaw);

      matrix.compose(
        p
          .clone()
          .add(new THREE.Vector3((r() - 0.5) * 5, surface + .002, (r() - 0.5) * 3)),
        q,
        new THREE.Vector3(.42, .20, .42),
      );

      manholeMatrices.push(matrix.clone());

      if (i % 2 === 1) {
        matrix.compose(
          p.clone().addScaledVector(new THREE.Vector3(-t.z, 0, t.x), -3.5).setY(surface + .001),
          q,
          new THREE.Vector3(4.2, .008, .16),
        );

        patchMatrices.push(matrix.clone());
      }
    }

    for (let i = 0; i < this.route.length; i += this.quality.streetStride) {
      if (this.gravelSegments?.[sampleIndex(i)]) continue;
      const p = this.samples[sampleIndex(i)];

      const t = tangentAt(this.samples, sampleIndex(i));

      const side = new THREE.Vector3(-t.z, 0, t.x);

      for (const sign of [-1, 1]) {
        const pos = p.clone().addScaledVector(side, sign * 10.2);
        if (this.projectMainRoad(pos).distance < 9.7) continue;

        matrix.compose(
          pos.setY(surface + .002),
          q.setFromAxisAngle(up, Math.atan2(t.x, t.z)),
          new THREE.Vector3(.37, .014, 1.05),
        );

        drainMatrices.push(matrix.clone());
      }
    }

    this.installInstance("manholes", discGeo, this.drainMat, manholeMatrices);

    this.installInstance("roadPatches", box, this.roadEdgeMat, patchMatrices);

    this.installInstance("drains", box, this.drainMat, drainMatrices);

    for (const sign of [-1, 1]) {
      const strip = this.createContinuousLine(this.samples, sign * 10.8, .08, -.008);
      strip.material = this.drainMat;
      strip.userData.worldOwned = true;

      this.group.add(strip);
    }

    const rumbleSegments = this.map.id === "neon" ? [3, 6, 12] : [];

    for (const i of rumbleSegments) {
      const p = this.samples[sampleIndex(i)];

      const t = tangentAt(this.samples, sampleIndex(i));

      const side = new THREE.Vector3(-t.z, 0, t.x);

      const yaw = Math.atan2(t.x, t.z);

      for (let j = -2; j <= 2; j++) {
        const pos = p.clone().addScaledVector(t, j * 1.2);

        const left = pos.clone().addScaledVector(side, 9.65);

        const right = pos.clone().addScaledVector(side, -9.65);

        mesh(
          this.group,
          box,
          this.rumbleMat,
          [left.x, surface + .012, left.z],
          [.48, .028, .6],
          [0, yaw, 0],
        );

        mesh(
          this.group,
          box,
          this.rumbleMat,
          [right.x, surface + .012, right.z],
          [.48, .028, .6],
          [0, yaw, 0],
        );
      }
    }

    if (this.map.id === "neon") {
      const spillMatrices = [];

      for (let i = 0; i < this.route.length; i++) {
        const district = this.getDistrictForSegment(i);

        if ((district?.roadDetail ?? 0.7) < 0.75 && i % 2) {
          continue;
        }

        const p = this.samples[sampleIndex(i)];

        const t = tangentAt(this.samples, sampleIndex(i));

        const side = new THREE.Vector3(-t.z, 0, t.x);

        const yaw = Math.atan2(t.x, t.z);

        for (const sign of [-1, 1]) {
          if ((i + sign + 2) % 3 === 0 && district?.type !== "neonDistrict") {
            continue;
          }

          matrix.compose(
            p
              .clone()
              .addScaledVector(side, sign * (7.9 + r() * 0.6))
              .setY(surface + .01),
            q.setFromAxisAngle(up, yaw),
            new THREE.Vector3(3.4 + r() * 2.4, .006, .18),
          );

          spillMatrices.push(matrix.clone());
        }
      }

      this.installInstance(
        "roadNeonSpills",
        box,
        this.neonSpillMat,
        spillMatrices,
      );
    }
  }

  addSidewalkDetails() {
    const metal = this.material({
      color: 0x4a535a,
      roughness: 0.45,
      metalness: 0.84,
    });

    const dark = this.material({
      color: 0x1d252a,
      roughness: 0.76,
      metalness: 0.3,
    });

    const planter = this.material({
      color: 0x16271e,
      roughness: 0.96,
      metalness: 0.02,
    });

    const regional=this.map.id!=="neon";
    const dry=({x,z})=>this.map.id==="coast"?!isOpenWater(x,z):this.map.id!=="dock"||z>=quayEdge(x);

    const matrix = new THREE.Matrix4();

    const q = new THREE.Quaternion();

    const poles = [];
    const bollards = [];
    const planters = [];

    for (
      let i = 0;
      i < this.samples.length;
      i += 7 * this.quality.streetStride
    ) {
      if (this.gravelSegments?.[i]) continue;
      const p = this.samples[i];

      const t = tangentAt(this.samples, i);

      const side = new THREE.Vector3(-t.z, 0, t.x);

      const yaw = Math.atan2(t.x, t.z);

      for (const sign of [-1, 1]) {
        const pos = p.clone().addScaledVector(side, sign * 14.85);
        if (!dry(pos) || !this.clearForRoadside(pos, 3.0)) continue;

        matrix.compose(
          pos.clone().setY(-.35),
          q.setFromAxisAngle(new THREE.Vector3(0, 1, 0), sign>0?yaw:yaw+Math.PI),
          new THREE.Vector3(1,1,1),
        );

        if(regional)poles.push(matrix.clone());

        if (!regional && (i % 14 === 0 || !this.lowPower)) {
          const planterPos = p.clone().addScaledVector(side, sign * 17.0);

          matrix.compose(
            planterPos.clone().setY(0.36),
            q.identity(),
            new THREE.Vector3(1.7, 0.72, 0.7),
          );

          planters.push(matrix.clone());
        }

        if (i % 2 === 0) {
          const bpos = p.clone().addScaledVector(side, sign * 12.85);

          matrix.compose(
            bpos.clone().setY(0.52),
            q.identity(),
            new THREE.Vector3(0.13, 1.04, 0.13),
          );

          if(dry(bpos))bollards.push(matrix.clone());
        }
      }
    }

    if (this.map.id === "neon") avenueLamps(this,box,poleGeo,metal);
    else this.installInstance("lampPoles",this.trackGeometry(roadsideLamp()),this.material({vertexColors:true,roughness:.66,metalness:.28}),poles);

    this.installInstance("bollards", poleGeo, metal, bollards);

    this.installInstance("planters", box, planter, planters);

    if (this.quality.pointLights > 0) {
      const indices = [5, 19, 34, 49];

      for (const i of indices.slice(0, this.quality.pointLights)) {
        const p = this.samples[i % this.samples.length];

        const lightObj = new THREE.PointLight(0xffdca6, 3.5, 19, 2.2);

        lightObj.position.set(p.x, 7.8, p.z);

        lightObj.userData.worldOwned = true;

        this.group.add(lightObj);

        this.cityLights.push(lightObj);
      }
    }

    const utility = [];

    for (let i = 0; i < this.route.length; i += 3) {
      if (this.gravelSegments?.[i * this.samples.length / this.route.length]) continue;
      const p = this.route[i];

      const t = tangentAt(this.route, i);

      const side = new THREE.Vector3(-t.z, 0, t.x);

      const pos = p.clone().addScaledVector(side, i % 2 ? 16.8 : -16.8);
      if (!dry(pos) || !this.clearForRoadside(pos, .6)) continue;

      matrix.compose(
        pos.clone().setY(0.7),
        q.identity(),
        new THREE.Vector3(0.8, 1.4, 0.55),
      );

      utility.push(matrix.clone());
    }

    this.installInstance("utilityBoxes", box, dark, utility);

  }

  buildSelectedIntersections() {
    const env = this.map.environment;

    if (!env) return;

    const r = seeded(4102);

    for (const district of env.districts) {
      if (r() > district.sideStreetChance) {
        continue;
      }

      const indices = [district.from, district.to];

      for (const i of indices.slice(0, this.quality.pointLights)) {
        if (i >= this.route.length) {
          continue;
        }

        this.buildIntersection(this.route[i], this.segmentAngle(i));
      }
    }
  }

  buildIntersection(point, heading) {
    const side = new THREE.Vector3(Math.cos(heading), 0, -Math.sin(heading));

    const forward = new THREE.Vector3(
      -Math.sin(heading),
      0,
      -Math.cos(heading),
    );

    for (let row = -2; row <= 2; row++) {
      const center = point
        .clone()
        .addScaledVector(forward, row * 1.15)
        .addScaledVector(side, 9.85);

      mesh(
        this.group,
        box,
        this.lineMat,
        [center.x, 0.125, center.z],
        [7.2, 0.018, 0.25],
        [0, heading, 0],
      );
    }

    for (const sign of [-1, 1]) {
      const branchPos = point
        .clone()
        .addScaledVector(
          new THREE.Vector3(-Math.sin(heading), 0, -Math.cos(heading)),
          20 * sign,
        );

      const branchYaw = heading - (sign * Math.PI) / 2;

      const road = mesh(
        this.group,
        box,
        this.roadMat,
        [branchPos.x, 0.01, branchPos.z],
        [7.2, 0.035, 20],
        [0, branchYaw, 0],
      );

      road.receiveShadow = true;

      for (let j = -1; j <= 1; j += 2) {
        const stripePos = point
          .clone()
          .addScaledVector(
            new THREE.Vector3(-Math.sin(heading), 0, -Math.cos(heading)),
            sign * 13.7,
          )
          .addScaledVector(
            new THREE.Vector3(Math.cos(heading), 0, -Math.sin(heading)),
            j * 3.1,
          );

        mesh(
          this.group,
          box,
          this.lineMat,
          [stripePos.x, 0.12, stripePos.z],
          [0.22, 0.018, 4.8],
          [0, branchYaw, 0],
        );
      }
    }
  }

  buildMapSetPieces() {
    const plans = {
      neon: [
        ["bridge", 1, 2],

      ],
      coast: [
        ["bridge", 25, 28],

        ["underpass", 14, 15],
      ],
      dock: [

        ["underpass", 11, 12],
        ["bridge", 15, 16],
      ],
      mesa: [
        ["bridge", 3, 5],

        ["underpass", 13, 14],
      ],
    };

    const entries = plans[this.map.id] || [];

    for (const [type, ai, bi] of entries) {
      if (type === "underpass") this.buildUnderpass(ai, bi);
      else this.buildBridgeRails(ai, bi);
    }
  }

  buildFlyover(layout) {
    const {mid, yaw, span, stationIndex} = layout;
    const asphalt = this.material({color: 0x383f46, roughness: .88});
    const concrete = this.material({color: 0x777f81, roughness: .9});
    const steel = this.material({color: 0x435663, metalness: .40, roughness: .67});
    const cream = this.basic({color: 0xe3d1a4});
    const reflector = this.basic({color: 0xeab266});
    const dark = this.material({color: 0x151e24, roughness: .93});
    const slab = (name, path, l, r, low, high, mat) =>
      this.addCourseSlab(name, path, l, r, low, high, mat);
    const block = (across, up, along, size, mat) =>
      mesh(this.group, box, mat, localPoint(mid, yaw, across, up, along).toArray(), size, [0,yaw,0]);
    slab("Cross street pavement", span, -flyoverHalfWidth, flyoverHalfWidth, -.55, 0, asphalt);
    for (const side of [-1,1]) {
      const strip = (name, offset, half, bottom, top, mat, path = span) =>
        slab(name, path, side * offset - half, side * offset + half, bottom, top, mat);
      strip("Edge line", 4.35, .065, .009, .022, cream);
      strip("Concrete parapet", 4.79, .17, -.10, .78, concrete);
      strip("Parapet coping", 4.79, .22, .78, .88, steel);
      const raised = trimSpan(span, flyoverEnd - 55, flyoverEnd + 55);
      strip("Bridge beam", 3.30, .13, -1.20, -.54, steel, raised);
      strip("Bridge flange", 3.30, .32, -1.32, -1.20, steel, raised);
    }
    for (let z = -70; z < 72; z += 7) {
      const segment = trimSpan(span, z + flyoverEnd, z + flyoverEnd + 2.7);
      slab("Cross street lane marking", segment, -.065, .065, .009, .022, cream);
      for (const side of [-1,1])
        block(side * 4.975, flyoverSurface(z) + .48, z, [.055,.12,.35], reflector);
    }
    for (const direction of [-1,1]) {
      // Portal mouths conceal the recycling traffic at the ends of both approaches.
      const portal = direction * 77;
      for (const side of [-1,1]) block(side * 5.15, 2.26, portal, [.65,4.52,12.0], concrete);
      block(0, 4.66, portal, [10.96,.55,12], concrete);
      block(0, 2.24, direction * 82.85, [10.1,4.5,.22], dark);
      block(0, 4.29, direction * 72.5, [4.0,.09,.24], cream);
      for (const offset of [21, 41]) {
        let at = direction * offset;
        // Place the whole bent beyond every driveable shoulder on a curved course.
        while (Math.abs(at) < offset + 7 &&
            ![-3,0,3].every(x => this.clearForRoadside(localPoint(mid,yaw,x,0,at), 2.3))) at += direction;
        if (![-3,0,3].every(x => this.clearForRoadside(localPoint(mid,yaw,x,0,at), 2.3))) continue;
        const h = flyoverSurface(at) - 1.31;
        block(0, h - .29, at, [8.2,.58,1.1], concrete);
        for (const side of [-1,1]) {
          block(side * 2.95, (h - .58)/2, at, [1.04,h-.58,1.05], concrete);
          block(side * 2.95, .18, at, [1.5,.4,1.5], concrete);
        }
      }
    }
    if (!this.openTraffic) return;
    const crossing = crossingTraffic(this, layout, 79 + this.crossings.length * 31);
    crossing.stationIndex = stationIndex;
    crossing.update(0, null, 0);
    this.crossings.push(crossing);
  }

  addCourseSlab(name, span, left, right, bottom, top, material) {
    const geometry = this.trackGeometry(spanGeometry(span, left, right, bottom, top));
    const piece = new THREE.Mesh(geometry, material);
    piece.name = name;
    piece.receiveShadow = true;
    this.group.add(piece);
  }

  buildUnderpass(from, to) {
    const section = courseSpan(this.samples, this.controlRoute.length, from, to);
    const length = section[section.length - 1].length;
    const half = Math.min(38, length * .35);
    const covered = trimSpan(section, length / 2 - half, length / 2 + half);
    if (covered.length < 2) return;

    const start = covered[0].length, end = covered.at(-1).length;
    const lights = Math.max(1, Math.round((end - start) / 11));
    const bay = makeCanvasTexture(paintTunnelBay, 256, 256);
    bay.repeat.set(lights / (end - start), 1 / 10.8);
    const roof = this.material({color: 0x343d43, roughness: .84, metalness: .10});
    const lampColor = {neon: 0x99dffa, coast: 0xe5e8d5, dock: 0xffcb93, mesa: 0xffdfb5}[this.map.id];
    const wall = this.material({color: 0xb6c0c2, map: bay, roughness: .88, metalness: .06,
      emissive: lampColor, emissiveMap: bay, emissiveIntensity: .23});
    const lamps = this.basic({color: lampColor});
    const lining = this.material({color: 0x626e70, metalness: .12, roughness: .81});
    const reflector = this.basic({color: 0xe4ba6f});
    const spill = this.basic({
      map: makeCanvasTexture((ctx, w, h) => {
        const halo = ctx.createRadialGradient(w / 2, h / 2, 0, w / 2, h / 2, w / 2);
        halo.addColorStop(0, "rgba(255,255,255,.82)");
        halo.addColorStop(.46, "rgba(255,255,255,.39)");
        halo.addColorStop(1, "rgba(255,255,255,0)");
        ctx.fillStyle = halo;
        ctx.fillRect(0, 0, w, h);
      }, 64, 64),
      color: lampColor, transparent: true, depthWrite: false,
      blending: THREE.AdditiveBlending, opacity: .17
    });
    const pool = this.trackGeometry(new THREE.PlaneGeometry(1, 1).rotateX(-Math.PI / 2));
    const edge = roadHalfWidth + 1.25;
    this.addCourseSlab("Underpass wall", covered, -edge - 1, -edge, 0, 10.8, wall);
    this.addCourseSlab("Underpass wall", covered, edge, edge + 1, 0, 10.8, wall);
    this.addCourseSlab("Underpass roof", covered, -edge - 1, edge + 1, 10.8, 11.5, roof);
    const first = Math.round(from * this.samples.length / this.controlRoute.length) % this.samples.length;
    this.tunnelSpans.push({center: (this.sampleDistances[first] + (start + end) / 2) % this.courseLength, half});
    for (const side of [-1, 1]) {
      const a = side * (edge - .12), b = side * (edge + .04);
      this.addCourseSlab("Tunnel kick rail", covered, Math.min(a,b), Math.max(a,b), .36, 1.22, lining);
    }
    // The mouth has a cast-concrete frame and reflective edge markings.
    for (const portal of [covered[0], covered.at(-1)]) {
      const yaw = Math.atan2(-portal.normal.z, portal.normal.x);
      const lintel = offsetStation(portal, 0, 10.68);
      mesh(this.group, box, lining, lintel.toArray(), [edge*2+2.4, .92, 1.48], [0,yaw,0]);
      for (const side of [-1,1]) {
        const post = offsetStation(portal, side * (edge+.22), 5.19);
        mesh(this.group, box, lining, post.toArray(), [.95, 10.38, 1.48], [0,yaw,0]);
        for (let band=0; band<3; band++) {
          const tag = offsetStation(portal, side * (edge+.22), 1.18 + band*.52);
          mesh(this.group, box, reflector, tag.toArray(), [.98,.16,1.51], [0,yaw,0]);
        }
      }
    }
    for (let i = 0; i < lights; i++) {
      const at = start + (i + .5) * (end - start) / lights;
      const [station] = trimSpan(covered, at, at);
      const bulb = offsetStation(station, 0, 10.74);
      const yaw = Math.atan2(-station.normal.z, station.normal.x);
      mesh(this.group, box, lamps, bulb.toArray(), [6.8, .10, .32], [0, yaw, 0]);
      const floor = offsetStation(station, 0, this.roadSurfaceY + .085);
      mesh(this.group, pool, spill, floor.toArray(), [edge*1.9, 1, 15.5], [0,yaw,0]);
      for (const side of [-1,1]) {
        const tile = offsetStation(station, side * (edge-.15), 1.12);
        mesh(this.group, box, lamps, tile.toArray(), [.09,.11,1.6], [0,yaw,0]);
      }
    }
  }

  buildBridgeRails(from, to) {
    const section = courseSpan(this.samples, this.controlRoute.length, from, to);
    const mouths = (this.map.shortcuts ?? []).flatMap(({from, to}) => [this.controlRoute[from], this.controlRoute[to]]);
    const rail = this.material({color: 0x4f5a60, roughness: .42, metalness: .84});
    const accent = this.basic({color: 0x55dfff});
    const bridge = bridgeRuns(section, mouths);
    for (const sign of [-1, 1]) {
      const offset = sign * bridgeRailOffset;
      const runs = bridge.flatMap(part => clearRailRuns(part, offset, edge => this.clearForRail(edge)));
      for (const span of runs) {
        this.addCourseSlab("Bridge guardrail", span, offset - .12, offset + .12, .96, 1.16, rail);
        this.addCourseSlab("Bridge reflectors", span, offset - .07, offset + .07, 1.16, 1.21, accent);
        let nextSupport = 0;
        for (let i = 0; i < span.length; i++) {
          const station = span[i];
          if (station.length < nextSupport && i < span.length - 1) continue;
          const post = offsetStation(station, offset, .53);
          mesh(this.group, box, rail, post.toArray(), [.22, 1.06, .22]);
          nextSupport = station.length + 7.5;
        }
      }
    }
  }

  segmentAngle(i) {
    const a = this.route[i];

    const b = this.route[(i + 1) % this.route.length];

    return Math.atan2(b.x - a.x, b.z - a.z);
  }

  *buildNightCity() {
    const env = this.map.environment;

    if (!env) return;

    const fronts = facadeMaterials(this);
    this.cityMats = {
      facade: [fronts.curtain, fronts.masonry, fronts.bronze, fronts.blue],
      glass: fronts.curtain,
      darkGlass: fronts.blue,
      horizon: fronts.horizon,
      towerGlass:fronts.towerGlass, towerStone:fronts.towerStone,
      block:{office:fronts.curtain,brick:fronts.masonry,party:fronts.party,stone:fronts.bronze,room:fronts.rooms,
        shop:fronts.shops,detail:this.material({vertexColors:true,roughness:.68,metalness:.14})},

      roof: this.material({
        color: 0x474d53,
        roughness: 0.7,
        metalness: 0.38,
      }),

      concrete: this.material({
        color: 0x3c4245,
        roughness: 0.86,
        metalness: 0.08,
      }),

      trim: this.material({
        color: 0x556169,
        roughness: 0.52,
        metalness: 0.68,
      }),

      storefront: fronts.shops,

      roadDark: this.material({
        color: 0x171d21,
        roughness: 0.88,
        metalness: 0.08,
      }),

      plant: this.material({
        color: 0x16271e,
        roughness: 0.97,
        metalness: 0,
      }),

      warm: this.basic({
        color: 0xffc879,
      }),

      cold: this.basic({
        color: 0x9bdcff,
      }),

      neon: this.basic({
        color: 0x54dcff,
      }),

      warning: this.basic({
        color: 0xffc857,
      }),
    };

    this.prepareLandmarkAnchors();

    yield* this.generateCityBuildings();

    this.buildLandmarks();
    yield;

    this.buildCityStreetScenes();
    yield;

    this.buildCityPark();
    yield;

    this.addSkylineLayers();
  }

  prepareLandmarkAnchors() {
    this.landmarkAnchors = [];

    const landmarks = this.map.environment?.landmarks || [];

    const limit = Math.min(this.quality.landmarkCap, landmarks.length);

    for (let index = 0; index < limit; index++) {
      const landmark = landmarks[index];

      const anchor = this.pointOnSegment(
        landmark.segment,
        landmark.distance,
        0.52,
        landmark.side,
      );

      // Reserve the entire building, including the plaza or roof overhang.
      const radius = landmark.plotRadius * landmark.scale;
      const point = this.findCityParcel(anchor, radius);
      if (point) this.landmarkAnchors.push({...landmark, point, radius});
    }
  }

  pointOnSegment(segment, distance, fraction = 0.5, sideSign = 1) {
    const i = this.authorSegmentToRouteIndex(segment);

    const a = this.route[i];

    const b = this.route[(i + 1) % this.route.length];

    const p = a.clone().lerp(b, fraction);

    const t = b.clone().sub(a).normalize();

    const side = new THREE.Vector3(-t.z, 0, t.x);

    return p.addScaledVector(side, distance * sideSign);
  }

  authorSegmentToRouteIndex(segment) {
    const authorCount = this.controlRoute?.length || this.route.length;
    const normalized = ((segment % authorCount) + authorCount) % authorCount;

    return (
      Math.round((normalized / authorCount) * this.route.length) %
      this.route.length
    );
  }

  routeSegmentToAuthorIndex(index) {
    const authorCount = this.controlRoute?.length || this.route.length;

    return Math.floor(
      ((((index % this.route.length) + this.route.length) % this.route.length) /
        this.route.length) *
        authorCount,
    );
  }

  getDistrictForSegment(index) {
    const authorIndex = this.routeSegmentToAuthorIndex(index);

    return (
      this.map.environment?.districts.find(
        (d) => authorIndex >= d.from && authorIndex <= d.to,
      ) || this.map.environment?.districts[0]
    );
  }

  chooseBuildingFamily(district, r) {
    const families = district?.families || ["mixedUse", "commercial"];

    return families[Math.floor(r() * families.length)];
  }

  cityParcelClear(point, radius) {
    if (!this.clearForRoadside(point, radius + 2) || this.nearCrossStreet(point, radius + 2) ||
        onWheelPlaza(point.x, point.z, radius)) return false;
    const park = this.cityPark;
    if (park && Math.hypot(point.x - park.x, point.z - park.z) < radius + park.radius) return false;
    if (this.landmarkAnchors.some(site => site.point.distanceTo(point) < radius + site.radius + 2)) return false;
    return this.cityBuildings.every(b => b.center.distanceTo(point) >= radius + Math.hypot(b.w, b.d) / 2);
  }

  findCityParcel(anchor, radius) {
    if (this.cityParcelClear(anchor, radius)) return anchor;
    for (let distance = 8; distance <= 96; distance += 8) {
      for (let i = 0; i < 16; i++) {
        const angle = i * Math.PI / 8;
        const point = anchor.clone();
        point.x += distance * Math.cos(angle);
        point.z += distance * Math.sin(angle);
        if (this.cityParcelClear(point, radius)) return point;
      }
    }
    return null;
  }

  buildingPlacementAllowed(position, width, depth) {
    if (onWheelPlaza(position.x, position.z, Math.hypot(width, depth) * .5)) return false;
    if (this.nearCrossStreet(position, Math.hypot(width, depth) / 2)) return false;
    const roadClearance = this.distanceToRoad(position);
    const footprint = Math.max(width, depth);

    if (roadClearance < 32 + footprint * 0.48) {
      return false;
    }

    const park = this.cityPark;

    if (
      park &&
      Math.hypot(position.x - park.x, position.z - park.z) <
        park.radius + Math.max(width, depth) * 0.5 + 4
    ) {
      return false;
    }

    for (const landmark of this.landmarkAnchors) {
      if (
        position.distanceTo(landmark.point) <
        landmark.radius + Math.hypot(width, depth) / 2 + 2
      ) {
        return false;
      }
    }

    for (const other of this.cityBuildings) {
      const clearance = 2.2 + Math.max(width, depth, other.w, other.d) * 0.38;

      if (
        position.distanceTo(other.center) <
        clearance + Math.max(width, depth, other.w, other.d) * 0.28
      ) {
        return false;
      }
    }

    return true;
  }

  addBuildingPart(key, material, position, scale, yaw = 0, geometry = box) {
    const batchKey = `${key}:${material.uuid}:${geometry.uuid}`;

    let batch = this.instancedBatches.get(batchKey);

    if (!batch) {
      batch = {
        key: batchKey,
        geometry,
        material,
        matrices: [],
      };

      this.instancedBatches.set(batchKey, batch);
    }

    const matrix = new THREE.Matrix4();

    const q = new THREE.Quaternion().setFromEuler(new THREE.Euler(0, yaw, 0));

    matrix.compose(
      new THREE.Vector3(position.x, position.y, position.z),
      q,
      new THREE.Vector3(...scale),
    );

    batch.matrices.push(matrix);
  }

  *generateCityBuildings() {
    const env = this.map.environment;

    const r = seeded(this.citySeed);

    let id = 0;

    // Spread authored plots around the entire circuit before filling the cap.
    const visits=Array.from({length:this.route.length},(_,i)=>i);
    visits.sort((a,b)=>(a*.61803398875)%1-(b*.61803398875)%1);
    for (const segment of visits) {
      yield;
      if(this.cityBuildings.length>=this.quality.buildingCap) break;
      const district = this.getDistrictForSegment(segment);

      if (!district) {
        continue;
      }

      const anchorFractions = [0.24, 0.72];

      for (const sideSign of [-1, 1]) {
        for (const fraction of anchorFractions) {
          if (this.cityBuildings.length >= this.quality.buildingCap) {
            break;
          }

          if (r() > district.density) {
            continue;
          }

          const a = this.route[segment];

          const b = this.route[(segment + 1) % this.route.length];

          const p = a.clone().lerp(b, fraction);

          const t = b.clone().sub(a).normalize();

          const side = new THREE.Vector3(-t.z, 0, t.x);

          const depthOffset =
            40 + r() * (district.type === "downtown" ? 18 : 13);

          const center = p
            .addScaledVector(side, depthOffset * sideSign)
            .addScaledVector(t, (r() - 0.5) * 4.5);

          const yaw =
            Math.atan2(t.x, t.z) -
            sideSign * (Math.PI / 2) +
            (r() - 0.5) * 0.045;

          const family = this.chooseBuildingFamily(district, r);

          const [minH, maxH] = district.heights;

          let h = minH + r() * (maxH - minH);

          if (family === "commercial") {
            h = 13 + r() * 16;
          }

          if (family === "lowRiseStorefront") {
            h = 9 + r() * 11;
          }

          if (family === "parking") {
            h = 15 + r() * 19;
          }

          if (family === "warehouse") {
            h = 10 + r() * 12;
          }

          if (family === "officeSlab") {
            h = clamp(h, 26, 68);
          }

          if (family === "residential") {
            h = clamp(h, 22, maxH);
          }

          if (family === "glassTower" || family === "steppedTower") {
            h = Math.max(42, h);
          }

          const w =
            family === "commercial"
              ? 13 + r() * 8
              : family === "lowRiseStorefront"
                ? 18 + r() * 13
                : family === "warehouse"
                  ? 22 + r() * 16
                  : 16 + r() * 13;

          const d =
            family === "commercial"
              ? 10 + r() * 7
              : family === "warehouse"
                ? 17 + r() * 11
                : 13 + r() * 10;

          if (!this.buildingPlacementAllowed(center, w, d)) {
            continue;
          }

          const record = {
            id: id++, segment,
            center,
            yaw,
            w,
            d,
            h,
            family,
            district: district.type,
            seed: Math.floor(r() * 1000000),
            frontage: r() < district.storefrontChance,
          };

          this.cityBuildings.push(record);

          this.buildBuilding(record);
        }
      }

      if (
        this.cityBuildings.length < this.quality.buildingCap &&
        district.density > 0.72 &&
        r() > 0.24
      ) {
        const a = this.route[segment];

        const b = this.route[(segment + 1) % this.route.length];

        const p = a.clone().lerp(b, 0.52);

        const t = b.clone().sub(a).normalize();

        const sideSign = r() > 0.5 ? 1 : -1;

        const side = new THREE.Vector3(-t.z, 0, t.x);

        const center = p.addScaledVector(side, (58 + r() * 24) * sideSign);

        const yaw =
          Math.atan2(t.x, t.z) - sideSign * (Math.PI / 2) + 0.12 * (r() - 0.5);

        const family = this.chooseBuildingFamily(district, r);

        let h = 22 + r() * (district.type === "downtown" ? 55 : 42);

        if (family === "lowRiseStorefront" || family === "warehouse") {
          h = 10 + r() * 14;
        } else if (family === "officeSlab") {
          h = 28 + r() * 34;
        }

        const w =
          family === "warehouse"
            ? 24 + r() * 18
            : family === "lowRiseStorefront"
              ? 20 + r() * 12
              : 14 + r() * 14;

        const d = family === "warehouse" ? 18 + r() * 12 : 12 + r() * 14;

        if (this.buildingPlacementAllowed(center, w, d)) {
          const record = {
            id: id++, segment,
            center,
            yaw,
            w,
            d,
            h,
            family,
            district: district.type,
            seed: Math.floor(r() * 1000000),
            frontage: false,
          };

          this.cityBuildings.push(record);

          this.buildBuilding(record);
        }
      }
    }

    while (this.cityBuildings.length < Math.min(this.quality.buildingCap, 34)) {
      const segment = this.cityBuildings.length % this.route.length;

      const district = this.getDistrictForSegment(segment);

      const p = this.pointOnSegment(
        segment,
        61 + (this.cityBuildings.length % 3) * 7,
        0.5,
        this.cityBuildings.length % 2 ? 1 : -1,
      );

      const t = tangentAt(this.route, segment);

      const yaw =
        Math.atan2(t.x, t.z) -
        (this.cityBuildings.length % 2 ? 1 : -1) * (Math.PI / 2);

      const family =
        district?.families?.[
          this.cityBuildings.length % (district.families.length || 1)
        ] || "mixedUse";

      const record = {
        id: this.cityBuildings.length, segment,
        center: p,
        yaw,
        w: 18,
        d: 14,
        h: 30,
        family,
        district: district?.type || "boulevard",
        seed: 3000 + this.cityBuildings.length,
        frontage: false,
      };

      if (!this.buildingPlacementAllowed(p, record.w, record.d)) {
        break;
      }

      this.cityBuildings.push(record);

      this.buildBuilding(record);
    }

    for (const record of this.cityBuildings) {
      if (record.frontage && !record.architecture) {
        this.addFrontageModule(record);
      }
    }
  }

  buildBuilding(record) {
    const { family, center, yaw, w, d, h } = record;
    record.architecture=architecturalModel(record);
    if(record.architecture) {
      placeCityBlock(this,record.architecture,center,yaw,w,h,d);
      return;
    }

    const facadeIndex =
      (record.id * 7 + family.length) % this.cityMats.facade.length;

    const facade = this.cityMats.facade[facadeIndex];

    switch (family) {
      case "glassTower":
        this.buildGlassTower(record, facade);
        break;

      case "steppedTower":
        this.buildSteppedTower(record, facade);
        break;

      case "residential":
        this.buildResidential(record, facade);
        break;

      case "commercial":
        this.buildCommercial(record, facade);
        break;

      case "lowRiseStorefront":
        this.buildLowRiseStorefront(record, facade);
        break;

      case "officeSlab":
        this.buildOfficeSlab(record, facade);
        break;

      case "warehouse":
        this.buildWarehouse(record, facade);
        break;

      case "parking":
        this.buildParkingGarage(record, facade);
        break;

      case "hotel":
        this.buildHotel(record, facade);
        break;

      default:
        this.buildMixedUse(record, facade);
        break;
    }

    if (
      family !== "commercial" &&
      family !== "parking" &&
      family !== "lowRiseStorefront" &&
      family !== "warehouse"
    ) {
      this.addBuildingPart(
        "roofCap",
        this.cityMats.roof,
        localPoint(center, yaw, 0, h + 0.35, 0),
        [w * 0.84, 0.7, d * 0.82],
        yaw,
      );
    }

  }

  buildGlassTower(record, facade) {
    const { center, yaw, w, d, h } = record;

    this.addBuildingPart(
      "glassTowerBase",
      facade,
      localPoint(center, yaw, 0, h / 2, 0),
      [w, h, d],
      yaw,
    );

    this.addBuildingPart(
      "glassBand",
      this.cityMats.glass,
      localPoint(center, yaw, 0, h * 0.52, -d / 2 - 0.05),
      [w * 0.82, h * 0.76, 0.08],
      yaw,
    );

    for (const x of [-w * 0.35, 0, w * 0.35]) {
      this.addBuildingPart(
        "glassFin",
        this.cityMats.trim,
        localPoint(center, yaw, x, h * 0.52, -d / 2 - 0.13),
        [0.24, h * 0.78, 0.18],
        yaw,
      );
    }

    this.addBuildingPart(
      "glassCrown",
      this.cityMats.darkGlass,
      localPoint(center, yaw, 0, h - 1.0, 0),
      [w * 0.62, 2, d * 0.58],
      yaw,
    );
  }

  buildSteppedTower(record, facade) {
    const { center, yaw, w, d, h } = record;

    this.addBuildingPart(
      "stepLower",
      facade,
      localPoint(center, yaw, 0, h * 0.28, 0),
      [w, h * 0.55, d],
      yaw,
    );

    this.addBuildingPart(
      "stepMiddle",
      this.cityMats.facade[(record.id + 1) % 4],
      localPoint(center, yaw, 0, h * 0.64, 0),
      [w * 0.78, h * 0.3, d * 0.82],
      yaw,
    );

    this.addBuildingPart(
      "stepTop",
      this.cityMats.darkGlass,
      localPoint(center, yaw, 0, h * 0.86, 0),
      [w * 0.54, h * 0.2, d * 0.6],
      yaw,
    );

    for (let i = -1; i <= 1; i++) {
      this.addBuildingPart(
        "stepLedge",
        this.cityMats.trim,
        localPoint(center, yaw, i * w * 0.33, h * 0.57, 0),
        [0.16, 0.32, d * 0.9],
        yaw,
      );
    }
  }

  buildResidential(record, facade) {
    const { center, yaw, w, d, h } = record;

    this.addBuildingPart(
      "residential",
      facade,
      localPoint(center, yaw, 0, h / 2, 0),
      [w, h, d],
      yaw,
    );

    this.addBuildingPart(
      "residentialCore",
      this.cityMats.darkGlass,
      localPoint(center, yaw, 0, h * 0.53, -d / 2 - 0.035),
      [w * 0.3, h * 0.82, 0.07],
      yaw,
    );

    const balconyStep = this.lowPower ? 12 : 8;

    for (let y = 6; y < h - 5; y += balconyStep) {
      this.addBuildingPart(
        "balconyBand",
        this.cityMats.trim,
        localPoint(center, yaw, 0, y, -d / 2 - 0.25),
        [w * 0.73, 0.18, 1.0],
        yaw,
      );
    }
  }

  buildCommercial(record, facade) {
    const { center, yaw, w, d, h } = record;

    this.addBuildingPart(
      "commercialMass",
      facade,
      localPoint(center, yaw, 0, h / 2, 0),
      [w, h, d],
      yaw,
    );

    this.addBuildingPart(
      "commercialGlass",
      this.cityMats.storefront,
      localPoint(center, yaw, 0, Math.min(3.8, h * 0.32), -d / 2 - 0.055),
      [w * 0.88, Math.min(6.0, h * 0.42), 0.08],
      yaw,
    );

    this.addBuildingPart(
      "commercialCanopy",
      this.cityMats.trim,
      localPoint(center, yaw, 0, 3.4, -d / 2 - 0.8),
      [w * 0.82, 0.18, 1.4],
      yaw,
    );
  }

  buildLowRiseStorefront(record, facade) {
    const { center, yaw, w, d, h } = record;

    const floorH = Math.min(5.2, h * 0.46);

    this.addBuildingPart(
      "lowRiseBase",
      facade,
      localPoint(center, yaw, 0, h / 2, 0),
      [w, h, d],
      yaw,
    );

    this.addBuildingPart(
      "lowRiseStoreGlass",
      this.cityMats.storefront,
      localPoint(center, yaw, 0, floorH * 0.5, -d / 2 - 0.065),
      [w * 0.88, floorH, 0.09],
      yaw,
    );

    for (const x of [-0.32, 0, 0.32]) {
      this.addBuildingPart(
        "lowRisePilaster",
        this.cityMats.trim,
        localPoint(center, yaw, w * x, floorH * 0.52, -d / 2 - 0.16),
        [0.18, floorH * 1.06, 0.22],
        yaw,
      );
    }

    this.addBuildingPart(
      "lowRiseCanopy",
      this.cityMats.neon,
      localPoint(center, yaw, 0, floorH + 0.3, -d / 2 - 0.8),
      [w * 0.72, 0.14, 1.25],
      yaw,
    );

    this.addBuildingPart(
      "lowRiseRoofCap",
      this.cityMats.concrete,
      localPoint(center, yaw, 0, h + 0.28, 0),
      [w * 1.03, 0.56, d * 1.04],
      yaw,
    );
  }

  buildOfficeSlab(record, facade) {
    const { center, yaw, w, d, h } = record;

    this.addBuildingPart(
      "officeSlabCore",
      facade,
      localPoint(center, yaw, 0, h / 2, 0),
      [w * 1.12, h, d * 0.82],
      yaw,
    );

    this.addBuildingPart(
      "officeSlabGlass",
      this.cityMats.darkGlass,
      localPoint(center, yaw, 0, h * 0.5, -d * 0.42 - 0.08),
      [w * 0.92, h * 0.8, 0.08],
      yaw,
    );

    for (const x of [-0.43, -0.18, 0.18, 0.43]) {
      this.addBuildingPart(
        "officeVerticalFin",
        this.cityMats.trim,
        localPoint(center, yaw, w * x, h * 0.5, -d * 0.43 - 0.14),
        [0.16, h * 0.88, 0.18],
        yaw,
      );
    }

    this.addBuildingPart(
      "officeMechanicalRoof",
      this.cityMats.roof,
      localPoint(center, yaw, w * 0.18, h + 1.2, 0),
      [w * 0.38, 2.4, d * 0.38],
      yaw,
    );
  }

  buildWarehouse(record, facade) {
    const { center, yaw, w, d, h } = record;

    this.addBuildingPart(
      "warehouseMass",
      this.cityMats.concrete,
      localPoint(center, yaw, 0, h / 2, 0),
      [w, h, d],
      yaw,
    );

    this.addBuildingPart(
      "warehouseLoadingDoor",
      this.cityMats.darkGlass,
      localPoint(center, yaw, -w * 0.22, 2.3, -d / 2 - 0.08),
      [w * 0.22, 4.2, 0.12],
      yaw,
    );

    this.addBuildingPart(
      "warehouseServiceDoor",
      this.cityMats.storefront,
      localPoint(center, yaw, w * 0.22, 1.7, -d / 2 - 0.09),
      [w * 0.12, 3.0, 0.12],
      yaw,
    );

    for (const x of [-0.38, -0.12, 0.14, 0.38]) {
      this.addBuildingPart(
        "warehouseRib",
        this.cityMats.trim,
        localPoint(center, yaw, w * x, h * 0.5, -d / 2 - 0.12),
        [0.14, h * 0.92, 0.16],
        yaw,
      );
    }

    this.addBuildingPart(
      "warehouseRoofSaw",
      this.cityMats.roof,
      localPoint(center, yaw, 0, h + 0.55, 0),
      [w * 0.8, 1.1, d * 0.7],
      yaw + 0.08,
    );
  }

  buildParkingGarage(record, facade) {
    const { center, yaw, w, d, h } = record;

    this.addBuildingPart(
      "parkingCore",
      facade,
      localPoint(center, yaw, 0, h / 2, 0),
      [w, h, d],
      yaw,
    );

    for (let y = 4; y < h; y += 4.4) {
      this.addBuildingPart(
        "parkingSlab",
        this.cityMats.trim,
        localPoint(center, yaw, 0, y, -d / 2 - 0.06),
        [w * 0.88, 0.18, 0.22],
        yaw,
      );
    }

    this.addBuildingPart(
      "parkingGlassCore",
      this.cityMats.darkGlass,
      localPoint(center, yaw, w * 0.26, h * 0.52, -d / 2 - 0.1),
      [w * 0.18, h * 0.78, 0.14],
      yaw,
    );
  }

  buildHotel(record, facade) {
    const { center, yaw, w, d, h } = record;

    const podiumH = Math.min(9, h * 0.22);

    this.addBuildingPart(
      "hotelPodium",
      this.cityMats.facade[(record.id + 2) % 4],
      localPoint(center, yaw, 0, podiumH / 2, 0),
      [w * 1.08, podiumH, d * 1.08],
      yaw,
    );

    this.addBuildingPart(
      "hotelTower",
      facade,
      localPoint(center, yaw, 0, podiumH + (h - podiumH) / 2, 0),
      [w * 0.82, h - podiumH, d * 0.78],
      yaw,
    );

    this.addBuildingPart(
      "hotelEntrance",
      this.cityMats.storefront,
      localPoint(center, yaw, 0, 2.4, -d * 0.56),
      [w * 0.38, 3.6, 0.12],
      yaw,
    );

    this.addBuildingPart(
      "hotelCrown",
      this.cityMats.darkGlass,
      localPoint(center, yaw, 0, h - 2.0, -d * 0.1),
      [w * 0.54, 3.2, d * 0.45],
      yaw,
    );
  }

  buildMixedUse(record, facade) {
    const { center, yaw, w, d, h } = record;

    const podiumH = clamp(8 + h * 0.12, 8, 14);

    this.addBuildingPart(
      "mixedPodium",
      this.cityMats.facade[(record.id + 3) % 4],
      localPoint(center, yaw, 0, podiumH / 2, 0),
      [w * 1.12, podiumH, d * 1.08],
      yaw,
    );

    this.addBuildingPart(
      "mixedTower",
      facade,
      localPoint(center, yaw, 0, podiumH + (h - podiumH) / 2, d * 0.06),
      [w * 0.78, h - podiumH, d * 0.74],
      yaw,
    );

    this.addBuildingPart(
      "mixedStorefront",
      this.cityMats.storefront,
      localPoint(center, yaw, 0, 2.7, -d * 0.56),
      [w * 0.76, 4.0, 0.1],
      yaw,
    );

    this.addBuildingPart(
      "mixedCrown",
      this.cityMats.trim,
      localPoint(center, yaw, 0, h - 1.3, 0),
      [w * 0.55, 1.3, d * 0.5],
      yaw,
    );
  }

  addFrontageModule(record) {
    const { center, yaw, w, d } = record;

    const r = seeded(record.seed + 33);

    const front = -d / 2 - 0.7;

    const signMat = r() > 0.5 ? this.cityMats.neon : this.cityMats.warm;

    const entryW = clamp(w * 0.18, 2.2, 3.2);

    this.addBuildingPart(
      "shopEntry",
      this.cityMats.storefront,
      localPoint(center, yaw, (r() - 0.5) * w * 0.38, 1.35, front),
      [entryW, 2.4, 0.08],
      yaw,
    );

    this.addBuildingPart(
      "shopCanopy",
      signMat,
      localPoint(center, yaw, 0, 3.3, front - 0.22),
      [w * 0.55, 0.13, 0.8],
      yaw,
    );

    this.addBuildingPart(
      "shopUtility",
      this.cityMats.roof,
      localPoint(center, yaw, w * 0.34, 0.58, front + 0.25),
      [0.65, 1.1, 0.5],
      yaw,
    );

    if (r() > 0.35) {
      this.addBuildingPart(
        "shopPlanter",
        this.cityMats.plant,
        localPoint(center, yaw, -w * 0.35, 0.28, front + 0.1),
        [1.2, 0.55, 0.62],
        yaw,
      );
    }
  }

  flushCityInstances() {
    for (const batch of this.instancedBatches.values())
      this.installInstance(
        batch.key,
        batch.geometry,
        batch.material,
        batch.matrices,
      );
  }

  installInstance(key, geometry, material, matrices) {
    if (!matrices.length) return null;
    const cells = new Map();
    for (const matrix of matrices) {
      const e = matrix.elements;
      const cell = `${Math.floor(e[12] / 140)}:${Math.floor(e[14] / 140)}`;
      if (!cells.has(cell)) cells.set(cell, []);
      cells.get(cell).push(matrix);
    }
    let first = null;
    for (const [cell, transforms] of cells) {
      const object = new THREE.InstancedMesh(
        geometry,
        material,
        transforms.length,
      );
      transforms.forEach((matrix, i) => object.setMatrixAt(i, matrix));
      object.instanceMatrix.needsUpdate = true;
      object.computeBoundingSphere();
      object.castShadow = false;
      object.receiveShadow = false;
      object.userData.worldOwned = true;
      object.name = `instances:${key}:${cell}`;
      this.group.add(object);
      first ||= object;
    }
    return first;
  }

  buildLandmarks() {
    for (const landmark of this.landmarkAnchors) {
      switch (landmark.type) {
        case "spire":
          meridianSpire(this,landmark);
          break;

        case "arcTower":
          arcTower(this,landmark);
          break;

        case "transitHub":
          this.addTransitHub(landmark);
          break;

        case "neonPlaza":
          this.addNeonPlaza(landmark);
          break;

        case "interchange":
          this.addLandmarkInterchange(landmark);
          break;

        case "hotel":
          this.addLandmarkHotel(landmark);
          break;

        case "billboardDistrict":
          this.addBillboardDistrict(landmark);
          break;

        default:
          break;
      }
    }
  }

  addTransitHub(landmark) {
    const s = landmark.scale || 1;

    const p = landmark.point;

    const dark = this.material({
      color: 0x202a31,
      roughness: 0.48,
      metalness: 0.62,
    });

    const glass = this.physical({
      color: 0x0c2635,
      roughness: 0.16,
      metalness: 0.52,
      clearcoat: 0.74,
    });

    const glow = this.basic({
      color: 0x8cf1ff,
    });

    mesh(
      this.group,
      lowCylinderGeo,
      dark,
      [p.x, 3 * s, p.z],
      [15 * s, 6 * s, 15 * s],
    );

    mesh(
      this.group,
      new THREE.CylinderGeometry(13 * s, 13 * s, 5 * s, 20),
      glass,
      [p.x, 8 * s, p.z],
    );

    mesh(
      this.group,
      new THREE.TorusGeometry(14.5 * s, 0.28 * s, 6, 40),
      glow,
      [p.x, 11 * s, p.z],
      [1, 1, 1],
      [Math.PI / 2, 0, 0],
    );

    for (let i = 0; i < 6; i++) {
      const a = (i / 6) * TAU;

      mesh(
        this.group,
        poleGeo,
        dark,
        [p.x + Math.cos(a) * 11 * s, 5 * s, p.z + Math.sin(a) * 11 * s],
        [0.25 * s, 10 * s, 0.25 * s],
      );
    }
  }

  addNeonPlaza(landmark) {
    const s = landmark.scale || 1;

    const p = landmark.point;

    const floor = this.material({
      color: 0x121a20,
      roughness: 0.72,
      metalness: 0.32,
    });

    const glow = this.basic({
      color: 0xff3d93,
    });

    mesh(
      this.group,
      box,
      floor,
      [p.x, 0.18 * s, p.z],
      [34 * s, 0.36 * s, 28 * s],
    );

    mesh(
      this.group,
      lowCylinderGeo,
      glow,
      [p.x, 6 * s, p.z],
      [4.5 * s, 12 * s, 4.5 * s],
    );

    for (const side of [-1, 1]) {
      mesh(
        this.group,
        box,
        glow,
        [p.x + side * 13 * s, 7 * s, p.z],
        [0.4 * s, 14 * s, 7.5 * s],
      );
    }

    mesh(
      this.group,
      box,
      this.cityMats.neon,
      [p.x, 13.5 * s, p.z],
      [29 * s, 0.16 * s, 0.35 * s],
    );
  }

  addLandmarkInterchange(landmark) {
    const s = landmark.scale || 1;

    const p = landmark.point;

    const dark = this.material({
      color: 0x263039,
      roughness: 0.62,
      metalness: 0.66,
    });

    const glow = this.basic({
      color: 0x54dcff,
    });

    mesh(
      this.group,
      box,
      dark,
      [p.x, 8 * s, p.z],
      [48 * s, 0.65 * s, 8 * s],
      [0, landmark.side > 0 ? 0.2 : -0.2, 0],
    );

    for (let i = -2; i <= 2; i++) {
      mesh(
        this.group,
        box,
        dark,
        [p.x + i * 9 * s, 4 * s, p.z],
        [1.1 * s, 8 * s, 1.1 * s],
      );
    }

    mesh(
      this.group,
      box,
      glow,
      [p.x, 8.5 * s, p.z],
      [40 * s, 0.12 * s, 0.28 * s],
    );
  }

  addLandmarkHotel(landmark) {
    const s = landmark.scale || 1;

    const p = landmark.point;

    const facade = this.cityMats.facade[1];

    const glass = this.cityMats.darkGlass;

    const glow = this.basic({
      color: 0xffc879,
    });

    mesh(this.group, box, facade, [p.x, 19 * s, p.z], [28 * s, 38 * s, 22 * s]);

    mesh(this.group, box, glass, [p.x, 47 * s, p.z], [20 * s, 20 * s, 16 * s]);

    mesh(
      this.group,
      box,
      glow,
      [p.x, 58 * s, p.z],
      [14 * s, 0.16 * s, 0.3 * s],
    );

    mesh(
      this.group,
      poleGeo,
      glow,
      [p.x, 67 * s, p.z],
      [0.14 * s, 18 * s, 0.14 * s],
    );
  }

  addBillboardDistrict(landmark) {
    const s = landmark.scale || 1;

    const p = landmark.point;

    const pole = this.material({
      color: 0x303a42,
      roughness: 0.56,
      metalness: 0.72,
    });

    const signs = ["CITY LOOP", "NORTH DISTRICT", "MERIDIAN AVE"];

    for (let i = 0; i < 3; i++) {
      const x = p.x + (i - 1) * 8 * s;

      const y = (7 + i * 4) * s;

      mesh(
        this.group,
        poleGeo,
        pole,
        [x, y * 0.52, p.z],
        [0.22 * s, y, 0.22 * s],
      );

      this.addTextBillboard(
        signs[i],
        new THREE.Vector3(x, y, p.z - 0.35 * s),
        0.92 * s,
        i % 2 ? "#54dcff" : "#ff3d93",
      );
    }
  }

  addTextBillboard(text, position, scale = 1, tint = "#54dcff", yaw = 0) {
    const texture = makeCanvasTexture(
      (ctx, w, h) => {
        ctx.clearRect(0, 0, w, h);

        ctx.fillStyle = "#071018";

        ctx.fillRect(0, 0, w, h);

        ctx.strokeStyle = tint;

        ctx.lineWidth = 5;

        ctx.strokeRect(3, 3, w - 6, h - 6);

        ctx.fillStyle = "#f4fbff";

        ctx.font = "bold 30px Arial";

        ctx.textAlign = "center";
        ctx.textBaseline = "middle";

        ctx.fillText(text, w / 2, h / 2);
      },
      512,
      128,
    );

    const material = this.basic({
      map: texture,
      transparent: true,
    });

    const sign = mesh(
      this.group,
      new THREE.PlaneGeometry(3.8 * scale, 0.95 * scale),
      material,
      [position.x, position.y, position.z],
      [1, 1, 1],
      [0, yaw, 0],
    );

    sign.material.side = THREE.DoubleSide;

    sign.userData.worldOwned = true;
  }

  placeParkedCar(type,color,position,yaw) {
    if(!this.clearForRoadside(position,2.5) || this.nearCrossStreet(position,2.5)) return;
    const paint=this.material({vertexColors:true,roughness:.47,metalness:.36});
    this.addBuildingPart("parked-cars",paint,position,[1,1,1],yaw+Math.PI/2,parkedCar(type,color));
  }

  buildCityStreetScenes() {
    const env = this.map.environment;

    const metal = this.material({
      color: 0x4a535a,
      roughness: 0.5,
      metalness: 0.82,
    });

    const binMat = this.material({
      color: 0x242c30,
      roughness: 0.84,
      metalness: 0.22,
    });

    for (let i = 0; i < this.cityBuildings.length; i++) {
      const record = this.cityBuildings[i];

      const district = this.getDistrictForSegment(
        record.segment,
      );
      const propDensity = district?.propDensity ?? 0.7;

      if (this.distanceToRoad(record.center) > 62) {
        continue;
      }

      const r = seeded(record.seed + 900);

      const front = -record.d / 2 - 2.0;

      const localX = (r() - 0.5) * record.w * 0.52;

      if (r() < 0.35 * propDensity) {
        const p = localPoint(
          record.center,
          record.yaw,
          localX,
          0.7,
          front + r() * 1.2,
        );

        this.addBuildingPart(
          "dumpster",
          binMat,
          p,
          [1.05, 1.2, 0.7],
          record.yaw,
        );
      }

      if (r() < 0.43 * propDensity) {
        const p = localPoint(
          record.center,
          record.yaw,
          -record.w * 0.26,
          0.35,
          front + 0.3,
        );

        this.addBuildingPart(
          "bollardCluster",
          metal,
          p,
          [0.18, 0.7, 1.1],
          record.yaw,
        );
      }

      if (r() < 0.28 * propDensity && record.family !== "glassTower") {
        const p = localPoint(
          record.center,
          record.yaw,
          record.w * 0.3,
          0.6,
          front + 0.15,
        );

        this.addBuildingPart(
          "loadingBay",
          this.cityMats.darkGlass,
          p,
          [record.w * 0.12, 1.0, 0.08],
          record.yaw,
        );
      }

      if (r() < 0.34 * propDensity) {
        const p = localPoint(
          record.center,
          record.yaw,
          localX*.45, .03, front-1.1,
        );
        const colors=[0x405667,0x72434b,0x737c79];
        const type=record.id%3 ? "coupe" : "hatch";
        this.placeParkedCar(type,colors[(record.id+Math.floor(r()*3))%3],p,record.yaw);
      }
    }

    for (const scene of env.streetScenes || []) {
      this.addStreetScene(scene, metal, binMat);
    }

    for (const item of env.signage || []) {
      const p = this.pointOnSegment(
        item.segment,
        item.distance,
        0.5,
        item.side,
      );

      const yaw = this.segmentAngle(
        this.authorSegmentToRouteIndex(item.segment),
      );
      if (!this.clearForRoadside(p, 3)) continue;

      const pole = new THREE.Mesh(poleGeo, metal);

      pole.position.set(p.x, 1.8, p.z);

      pole.scale.set(0.12, 3.6, 0.12);

      pole.rotation.y = yaw;

      pole.userData.worldOwned = true;

      this.group.add(pole);

      this.addTextBillboard(
        item.text,
        new THREE.Vector3(p.x, 3.4, p.z),
        0.72,
        item.side < 0 ? "#54dcff" : "#ff4f8f",
        yaw,
      );
    }

    const service = this.findCityParcel(this.pointOnSegment(8, 31, 0.45, -1), 3.3);
    if (!service) return;

    this.addBuildingPart(
      "serviceBay",
      binMat,
      service,
      [4.8, 1.8, 3.1],
      this.segmentAngle(this.authorSegmentToRouteIndex(8)),
    );
  }

  addStreetScene(scene, metal, dark) {
    const anchor = this.pointOnSegment(
      scene.segment,
      scene.distance,
      scene.fraction ?? 0.52,
      scene.side,
    );
    const center = this.findCityParcel(anchor, 6.5);
    if (!center) return;

    const yaw =
      this.segmentAngle(this.authorSegmentToRouteIndex(scene.segment)) -
      scene.side * (Math.PI / 2);

    const label = scene.label || "CITY LOOP";

    const tint = scene.side < 0 ? "#54dcff" : "#ff4f8f";

    const signAt = (x, y, z, scale = 0.5) => {
      this.addTextBillboard(
        label,
        localPoint(center, yaw, x, y, z),
        scale,
        tint,
        yaw,
      );
    };

    if (scene.type === "taxiDropoff") {
      this.addBuildingPart(
        "dropoffCanopy",
        this.cityMats.neon,
        localPoint(center, yaw, 0, 2.55, -0.7),
        [9.5, 0.16, 1.25],
        yaw,
      );

      this.addBuildingPart(
        "dropoffGlass",
        this.cityMats.storefront,
        localPoint(center, yaw, 0, 1.25, -0.1),
        [7.2, 2.3, 0.08],
        yaw,
      );

      for (const x of [-3.2, 3.2]) {
        this.placeParkedCar(x<0?"hatch":"coupe",x<0?0xa47b45:0x53666e,
          localPoint(center,yaw,x,.03,2.6),yaw);
      }

      signAt(0, 3.45, -1.42, 0.62);
      return;
    }

    if (scene.type === "construction") {
      for (let i = -2; i <= 2; i++) {
        this.addBuildingPart(
          "constructionBarrier",
          this.cityMats.warning,
          localPoint(center, yaw, i * 1.55, 0.55, 0.35),
          [1.1, 0.55, 0.22],
          yaw,
        );

        this.addBuildingPart(
          "constructionCone",
          this.cityMats.warning,
          localPoint(center, yaw, i * 1.6, 0.48, 1.35),
          [0.38, 0.95, 0.38],
          yaw,
          coneGeo,
        );
      }

      for (const x of [-3.3, 3.3]) {
        this.addBuildingPart(
          "scaffoldPole",
          metal,
          localPoint(center, yaw, x, 2.4, -1.1),
          [0.16, 4.8, 0.16],
          yaw,
          poleGeo,
        );
      }

      signAt(0, 3.15, -1.25, 0.52);
      return;
    }

    if (scene.type === "transitStop") {
      this.addBuildingPart(
        "busShelterRoof",
        metal,
        localPoint(center, yaw, 0, 2.75, -0.4),
        [7.6, 0.16, 2.2],
        yaw,
      );

      this.addBuildingPart(
        "busShelterGlass",
        this.cityMats.storefront,
        localPoint(center, yaw, 0, 1.45, -1.15),
        [7.2, 2.45, 0.08],
        yaw,
      );

      this.addBuildingPart(
        "busShelterBench",
        dark,
        localPoint(center, yaw, 0, 0.52, 0.05),
        [4.8, 0.36, 0.55],
        yaw,
      );

      signAt(0, 3.45, -1.6, 0.58);
      return;
    }

    if (scene.type === "delivery") {
      this.placeParkedCar("van",0xb0b5af,localPoint(center,yaw,-.85,.03,1.35),yaw);

      this.addBuildingPart(
        "deliveryBayDoor",
        this.cityMats.darkGlass,
        localPoint(center, yaw, 2.7, 1.8, -1.05),
        [3.4, 3.2, 0.12],
        yaw,
      );

      signAt(2.7, 3.85, -1.25, 0.5);
      return;
    }

    if (scene.type === "parkingEntry") {
      this.addBuildingPart(
        "parkingPortal",
        this.cityMats.concrete,
        localPoint(center, yaw, 0, 2.0, -0.95),
        [7.2, 4.0, 0.55],
        yaw,
      );

      this.addBuildingPart(
        "parkingVoid",
        this.cityMats.darkGlass,
        localPoint(center, yaw, 0, 1.65, -1.28),
        [4.8, 2.8, 0.12],
        yaw,
      );

      for (const x of [-2.6, 2.6]) {
        this.addBuildingPart(
          "parkingGate",
          this.cityMats.warning,
          localPoint(center, yaw, x, 0.9, 1.5),
          [2.2, 0.12, 0.16],
          yaw + 0.25 * Math.sign(x),
        );
      }

      signAt(0, 4.4, -1.55, 0.56);
      return;
    }

    if (scene.type === "maintenance") {
      for (let i = -3; i <= 3; i++) {
        this.addBuildingPart(
          "maintenanceFence",
          metal,
          localPoint(center, yaw, i * 1.15, 1.0, 0.2),
          [0.1, 2.0, 0.12],
          yaw,
          poleGeo,
        );
      }

      this.addBuildingPart(
        "maintenanceBox",
        dark,
        localPoint(center, yaw, -2.4, 0.85, -1.0),
        [1.4, 1.7, 0.82],
        yaw,
      );

      this.addBuildingPart(
        "maintenanceServiceDoor",
        this.cityMats.darkGlass,
        localPoint(center, yaw, 2.1, 1.55, -1.15),
        [1.7, 2.8, 0.12],
        yaw,
      );

      signAt(0, 3.2, -1.35, 0.46);
    }
  }

  buildCityPark() {
    const park = this.cityPark;

    if (!park) return;

    const grass = this.material({
      color: 0x11261d,
      roughness: 0.98,
      metalness: 0,
    });

    const path = this.material({
      color: 0x505252,
      roughness: 0.92,
      metalness: 0.02,
    });

    const water = this.physical({
      color: 0x173b47,
      roughness: 0.2,
      metalness: 0.35,
      clearcoat: 0.55,
    });

    mesh(
      this.group,
      new THREE.CircleGeometry(park.radius, 28),
      grass,
      [park.x, -0.16, park.z],
      [1, 1, 1],
      [-Math.PI / 2, 0, 0],
    );

    mesh(
      this.group,
      new THREE.RingGeometry(park.radius * 0.38, park.radius * 0.43, 26),
      path,
      [park.x, -0.11, park.z],
      [1, 1, 1],
      [-Math.PI / 2, 0, 0],
    );

    mesh(
      this.group,
      new THREE.CircleGeometry(5.6, 20),
      water,
      [park.x + 4, -0.04, park.z - 3],
      [1, 0.35, 1],
      [-Math.PI / 2, 0, 0],
    );

    const r = seeded(778);

    const treeMats = [
      this.material({
        color: 0x143021,
        roughness: 0.95,
      }),

      this.material({
        color: 0x1b392a,
        roughness: 0.94,
      }),

      this.material({
        color: 0x2a211d,
        roughness: 1,
      }),
    ];

    const crownMatricesA = [];
    const crownMatricesB = [];
    const trunkMatrices = [];

    const q = new THREE.Quaternion();

    const matrix = new THREE.Matrix4();

    const treeGeoA = new THREE.IcosahedronGeometry(1.5, 0);

    const trunkGeo = new THREE.CylinderGeometry(0.55, 0.7, 1, 7);

    this.trackGeometry(treeGeoA);

    this.trackGeometry(trunkGeo);

    for (let i = 0; i < (this.lowPower ? 10 : 15); i++) {
      const angle = r() * TAU;

      const radius = 6 + r() * (park.radius - 8);

      const x = park.x + Math.cos(angle) * radius;

      const z = park.z + Math.sin(angle) * radius;

      const scale = 0.85 + r() * 0.55;

      matrix.compose(
        new THREE.Vector3(x, 3.7 * scale, z),
        q.identity(),
        new THREE.Vector3(1.8 * scale, 2.3 * scale, 1.8 * scale),
      );

      (i % 2 ? crownMatricesA : crownMatricesB).push(matrix.clone());

      matrix.compose(
        new THREE.Vector3(x, 1.55 * scale, z),
        q.identity(),
        new THREE.Vector3(0.38 * scale, 3.1 * scale, 0.38 * scale),
      );

      trunkMatrices.push(matrix.clone());
    }

    this.installInstance("parkCrownsA", treeGeoA, treeMats[0], crownMatricesA);

    this.installInstance("parkCrownsB", treeGeoA, treeMats[1], crownMatricesB);

    this.installInstance("parkTrunks", trunkGeo, treeMats[2], trunkMatrices);

    const benchMat = this.material({
      color: 0x4b4c49,
      roughness: 0.78,
      metalness: 0.3,
    });

    for (let i = 0; i < 4; i++) {
      const a = (i * Math.PI) / 2 + 0.3;

      const x = park.x + Math.cos(a) * 10;

      const z = park.z + Math.sin(a) * 10;

      mesh(
        this.group,
        box,
        benchMat,
        [x, 0.55, z],
        [2.4, 0.35, 0.55],
        [0, a + Math.PI / 2, 0],
      );
    }
  }

  addSkylineLayers() {
    const r = seeded(801);

    const farMat = this.cityMats.horizon;

    for (let i = 0; i < this.quality.skylineCount; i++) {
      const angle = (i / this.quality.skylineCount) * TAU + r() * 0.08;

      const radius = 353 + r() * 132;

      const h = (i%4===0 ? 54 : 20) + r() * 35;

      const w = 17 + r() * 16;
      const depth = w * (.7 + r() * .7);
      const footprint = Math.hypot(w, depth) / 2;
      const radial = new THREE.Vector3(Math.cos(angle), 0, Math.sin(angle));
      const point = radial.clone().multiplyScalar(radius);
      // The outer circuit passes through the original skyline ring. Move these
      // towers out along their own bearing to retain the silhouette.
      const fits = () => this.clearForRoadside(point, footprint + 45) && this.cityParcelClear(point, footprint);
      while (!fits() && point.length() < 650) point.addScaledVector(radial, 12);
      if (!fits()) continue;

      this.addBuildingPart(
        "midtown-setback",
        farMat,
        point.setY(0),
        [w, h, depth],
        i%3*.22,midtownRoof(i),
      );
    }
  }

  buildRegionalWorld() {
    const g = this.group;

    const m = this.map;

    const r = seeded(m.id.length * 81);
    if (m.id === "mesa") {
      this.rockForms = [2, 9, 13, 24].map((seed,form) => this.trackGeometry(sandstone(seed,form)));
      this.rockFace = surfaceFinish(this,"rock");
    } else {
      this.frontageBox = this.trackGeometry(facadeBox());
      const facade = districtTexture(regionalPhoto(districtFacades[m.id],this.textureProfile), m.id === "coast" ? "#bdc7bd" : "#867971");
      facade.colorSpace = THREE.SRGBColorSpace;
      facade.anisotropy = 4;
      this.regionalFacade = this.material({map:facade, roughness:.85});
    }

    if(m.id==="dock")this.freight=freightEquipment(this);
    if (m.id === "coast") {
      this.tide = addCoastWater(this);

      for (let i = 0; i < 22; i++) {
        const x = -500 + r() * 1000;

        const z = 100 + r() * 230;

        const h = 5 + r() * 14, width = 10 + r() * 13;
        if (isOpenWater(x,z-width*.8) || isOpenWater(x,z+width*.8) ||
            !this.clearForRoadside(new THREE.Vector3(x,0,z), width * .75)) continue;
        mesh(g, this.frontageBox, this.regionalFacade, [x,h/2,z], [width,h,width*.7], [0,r()*TAU,0]);
      }

      this.addCoastalSetPieces(r);
    }

    if (m.id === "dock") {
      this.tide = addCoastWater(this);
      this.addDockSetPieces(r);
    }

    if (m.id === "mesa") {
      this.addMesaSetPieces(r);
    }

    for (let i = 0; i < (this.lowPower ? 44 : 64); i++) {
      const angle = r() * TAU;

      const radius = 90 + r() * 390;

      const x = Math.cos(angle) * radius;

      const z = Math.sin(angle) * radius;

      const w = 12 + r() * 19, depth = w * (.65 + r() * .45);
      if (m.id === "coast" && isOpenWater(x, z)) continue;
      if (m.id === "dock" && (z - depth * .72 < quayEdge(x) || inLoadingBay(x,z,Math.hypot(w,depth)/2))) continue;
      if (!this.clearForRoadside(new THREE.Vector3(x,0,z), Math.hypot(w,depth) / 2)) continue;
      const rock = m.id === "mesa";
      const h = rock ? 11 + r() * 23 : m.id === "dock" ? 5 + r() * 7 : 6 + r() * 15;
      mesh(g, rock ? this.rockForms[i % this.rockForms.length] : this.frontageBox,
        rock ? this.rockFace : this.regionalFacade, [x,h/2-.09,z], [w,h,depth], [0,r()*TAU,0]);
    }
  }

  addCoastalSetPieces(r) {
    const resortMatrices=[],matrix=new THREE.Matrix4(),q=new THREE.Quaternion();
    for (let i = 0; i < (this.lowPower ? 7 : 12); i++) {
      const x = -190 + r() * 380;
      const z = 122 + r() * 68;
      const h = 10 + r() * 26;

      if (this.nearCrossStreet({x,z}, 12) || this.distanceToRoad({x,z}) < 26) continue;

      matrix.compose(
        new THREE.Vector3(x, h / 2, z),
        q.setFromAxisAngle(new THREE.Vector3(0, 1, 0), r() * 0.4),
        new THREE.Vector3(8 + r() * 10, h, 7 + r() * 8),
      );
      resortMatrices.push(matrix.clone());
    }

    this.installInstance("coastResortTowers", this.frontageBox, this.regionalFacade, resortMatrices);
  }

  addDockSetPieces(r) {
    const containerMats=this.freight.materials;
    const containerMatrices = [[], [], []];
    const q = new THREE.Quaternion();
    const matrix = new THREE.Matrix4();

    for (let i = 0; i < (this.lowPower ? 36 : 58); i++) {
      const anchor = this.route[i % this.route.length];
      const yaw = this.segmentAngle(i % this.route.length);
      const side = i % 2 ? -1 : 1;
      const row = Math.floor(i / this.route.length);
      const pos = localPoint(
        anchor,
        yaw,
        side * (31 + row * 8 + r() * 7),
        1.0,
        (r() - 0.5) * 18,
      );

      if (this.nearCrossStreet(pos, 8) || this.distanceToRoad(pos) < 24 || pos.z - 4 < quayEdge(pos.x) || inLoadingBay(pos.x,pos.z,4)) continue;

      matrix.compose(
        pos,
        q.setFromAxisAngle(new THREE.Vector3(0, 1, 0), yaw + (r() - 0.5) * 0.2),
        new THREE.Vector3(6.6, 2.7, 2.55),
      );
      containerMatrices[i % containerMatrices.length].push(matrix.clone());
      if (i % 4 === 2) {
        matrix.elements[13] += 2.71;
        containerMatrices[(i + 1) % containerMatrices.length].push(matrix.clone());
      }
    }

    containerMatrices.forEach((matrices, i) =>
      this.installInstance(
        `dockContainers${i}`,
        this.freight.geometry,
        containerMats[i],
        matrices,
      ),
    );


  }

  addMesaSetPieces(r) {
    const wallMatrices = this.rockForms.map(()=>[]);
    const gateMatrices = [];
    const q = new THREE.Quaternion();
    const matrix = new THREE.Matrix4();

    for (let i = 0; i < this.route.length; i += 2) {
      const yaw = this.segmentAngle(i);
      const h = 12 + r() * 22;

      for (const side of [-1, 1]) {
        const pos = localPoint(
          this.route[i],
          yaw,
          side * (28 + r() * 16),
          h / 2 - 0.2,
          (r() - 0.5) * 12,
        );
        const width = 13 + r() * 12, depth = 9 + r() * 10;
        if (!this.clearForRoadside(pos, Math.hypot(width,depth) * .5)) continue;
        matrix.compose(pos, q.setFromAxisAngle(new THREE.Vector3(0,1,0), yaw + (r()-.5)*.4),
          new THREE.Vector3(width, h * .83, depth));
        matrix.elements[13] = h * .415 - .25;
        wallMatrices[(i/2+(side<0?1:0))%wallMatrices.length].push(matrix.clone());
      }
    }

    for (const index of [2, 6, 10]) {
      if (index >= this.route.length) continue;
      const yaw = this.segmentAngle(index);
      for (const side of [-1, 1]) {
        matrix.compose(
          localPoint(this.route[index], yaw, side * 18.5, 7.0, 0),
          q.setFromAxisAngle(new THREE.Vector3(0, 1, 0), yaw + side * 0.16),
          new THREE.Vector3(4.4, 14, 4.4),
        );
        if (this.clearForRoadside(new THREE.Vector3().setFromMatrixPosition(matrix), 3.5)) gateMatrices.push(matrix.clone());
      }
    }

    wallMatrices.forEach((matrices,form)=>this.installInstance("mesaCanyonWalls"+form,this.rockForms[form],this.rockFace,matrices));
    this.installInstance("mesaRockGates", this.rockForms[1], this.rockFace, gateMatrices);
  }

  buildStartingLights() {
    this.launchLenses=[];
    if (this.mode==="escape") return;
    const rig = new THREE.Group();
    rig.name = "Timing gantry";
    rig.position.copy(this.finishLine).addScaledVector(this.finishForward, 9);
    rig.rotation.y = Math.atan2(this.finishForward.x, this.finishForward.z);
    this.group.add(rig);
    const steel = this.material({color:0x414b53, roughness:.62, metalness:.38});
    const housing = this.material({color:0x171e28, roughness:.8});
    for (const side of [-1,1]) {
      const x=side*12.7;
      mesh(rig,box,steel,[x,2.75,0],[.23,5.5,.55]);
      mesh(rig,box,housing,[x,.35,0],[.75,.7,.95]);
    }
    mesh(rig,box,steel,[0,5.38,0],[25.6,.14,.43]);
    mesh(rig,box,steel,[0,6.02,0],[25.6,.13,.43]);
    for (let i=-12;i<12;i++) {
      mesh(rig,box,steel,[i+.5,5.70,0],[1.2,.085,.15],[0,0,(i%2 ? -1 : 1)*.55]);
    }
    mesh(rig,box,housing,[0,5.03,-.07],[4.4,1.05,.46]);
    for (let i=0;i<3;i++) {
      const x=(i-1)*1.36;
      mesh(rig,lowCylinderGeo,steel,[x,5.03,-.34],[.40,.11,.40],[-Math.PI/2,0,0]);
      const face=this.basic({color:0x261e24, toneMapped:false});
      mesh(rig,lowCylinderGeo,face,[x,5.03,-.41],[.31,.065,.31],[-Math.PI/2,0,0]);
      this.launchLenses.push(face);
    }
    this.setStartingLights(1);
  }

  setStartingLights(stage) {
    if (this.launchStage === stage) return;
    this.launchStage=stage;
    this.launchLenses.forEach((lens,i) => {
      lens.color.setHex(stage===4 ? 0x86ffbf : i<stage ? 0xff533f : 0x32222a);
    });
  }

  buildCheckpoints() {
    this.buildStartingLights();
    const g = this.group;
    const canvas = document.createElement("canvas");
    canvas.width = 512; canvas.height = 96;
    const texture = new THREE.CanvasTexture(canvas);
    texture.colorSpace = THREE.SRGBColorSpace;
    const beaconMaterial = new THREE.SpriteMaterial({map: texture, transparent: true, toneMapped: false});
    this.materials.push(beaconMaterial);
    this.textures.push(texture);
    this.gateBeacon = new THREE.Sprite(beaconMaterial);
    this.gateBeacon.scale.set(10.6, 2, 1);
    this.gateBeacon.renderOrder = 2;
    g.add(this.gateBeacon);
    const branchGlow = this.basic({ color: 0x66ffcc, transparent: true, opacity: 0.84 });
    this.branchGate = new THREE.Group();
    for (const side of [-1, 1]) {
      mesh(this.branchGate, box, branchGlow, [side * (shortcutHalfWidth - 0.3), 2.1, 0], [0.22, 4.2, 0.22]);
    }
    mesh(this.branchGate, box, branchGlow, [0, 4.2, 0], [shortcutHalfWidth * 2 - 0.4, 0.18, 0.18]);
    this.branchGate.visible = false;
    g.add(this.branchGate);
    this.passedArch = this.branchGate.clone();
    this.passedArch.name = "Crossed checkpoint";
    this.passedGlow = this.basic({color:0x96e2bd,transparent:true,opacity:0,depthWrite:false});
    for (const piece of this.passedArch.children) piece.material=this.passedGlow;
    g.add(this.passedArch);
    if (this.mode !== "escape") {
      const start = this.finishLine, yaw = this.finishYaw;
      const checkers = makeCanvasTexture((ctx, width, height) => {
        ctx.fillStyle = "#11151b";
        ctx.fillRect(0, 0, width, height);
        ctx.fillStyle = "#f8fafc";
        ctx.fillRect(0, 0, width / 2, height / 2);
        ctx.fillRect(width / 2, height / 2, width / 2, height / 2);
      }, 64, 64);
      checkers.repeat.set(10, 1);
      checkers.anisotropy = this.asphaltTexture.anisotropy;
      this.textures.push(checkers);
      const finishPaint = new THREE.Mesh(
        this.trackGeometry(new THREE.PlaneGeometry(20, 2).rotateX(-Math.PI / 2)),
        this.basic({map: checkers}),
      );
      finishPaint.name = "Finish line paint";
      finishPaint.position.set(start.x, this.roadSurfaceY + .011, start.z);
      finishPaint.rotation.y = yaw;
      g.add(finishPaint);
    }

    // Every gate keeps its own timing plane. Two reusable arches show the active
    // and preview gate, so hidden checkpoints never enter the scene graph.
    for (const active of [true,false]) {
      const marker=new THREE.Group();
      marker.name=active?"Active checkpoint":"Upcoming checkpoint";
      marker.visible=false;
      const postMat=this.basic({color:active?0x66ffcc:0xb1d9d5,transparent:true,opacity:active?.93:.32});
      const glow=this.basic({color:active?0x66ffcc:0xe1fff6,transparent:true,opacity:active?.93:.27});
      mesh(marker,box,postMat,[-10.2,2.4,0],[.38,4.8,.38]);
      mesh(marker,box,postMat,[10.2,2.4,0],[.38,4.8,.38]);
      mesh(marker,box,glow,[0,4.75,0],[20.7,.24,.24]);
      if(active)marker.userData.arrow=mesh(marker,coneGeo,glow,[0,2.85,-.1],[.48,.92,.48],[Math.PI/2,0,Math.PI]);
      g.add(marker);

      this.markers.push(marker);
    }
  }

  buildRegionalDetails() {
    const id = this.map.id;
    if (id === "neon" || id === "coast") return;
    const r = seeded(290 + id.length),
      dummy = new THREE.Object3D();
    const groups = new Map();
    const put = (
      key,
      geometry,
      material,
      position,
      scale,
      rotation = [0, 0, 0],
    ) => {
      if (!groups.has(key))
        groups.set(key, { geometry, material, matrices: [] });
      dummy.position.copy(position);
      dummy.scale.set(...scale);
      dummy.rotation.set(...rotation);
      dummy.updateMatrix();
      groups.get(key).matrices.push(dummy.matrix.clone());
    };
    const cactus = this.material({ color: 0x486b50, roughness: 0.9 });
    for (let i = 0; i < this.samples.length; i += 18) {
      const p = this.samples[i],
        t = tangentAt(this.samples, i),
        side = new THREE.Vector3(-t.z, 0, t.x),
        yaw = Math.atan2(t.x, t.z);
      for (const sign of [-1, 1]) {
        const base = p
          .clone()
          .addScaledVector(
            side,
            sign * (id === "mesa" ? 24 + r() * 18 : 20 + r() * 7),
          );
        if (this.nearCrossStreet(base, 6) || this.distanceToRoad(base) < 17) continue;
        if (id === "dock") {
          if (base.z - 4 < quayEdge(base.x) || inLoadingBay(base.x,base.z,4)) continue;
          const {geometry,materials:containers}=this.freight;
          const color = (Math.floor(i / 18) + (sign > 0 ? 1 : 0)) % containers.length;
          put(
            "containers-" + color,
            geometry,
            containers[color],
            base.clone().setY(.95),
            [5.8, 2.6, 2.5],
            [0, yaw, 0],
          );
          if (i % 36 === 0)
            put(
              "containers-upper-" + color,
              geometry,
              containers[color],
              base.clone().setY(3.55),
              [5.8, 2.6, 2.5],
              [0, yaw + 0.05, 0],
            );
        } else {
          const height = 6 + r() * 13,
            width = 4 + r() * 7;
          if (this.clearForRoadside(base, width)) {
            put("mesa-rocks", this.rockForms[1], this.rockFace, base.clone().setY(height / 2 - .3),
              [width * 1.8, height, width * 1.4], [0, yaw, 0]);
          }
          const plant = base.clone().addScaledVector(t, 9);
          if (this.distanceToRoad(plant) > 17 && !this.nearCrossStreet(plant, 3)) {
            put(
              "cactus",
              lowCylinderGeo,
              cactus,
              plant.clone().setY(1.25),
              [0.22, 3.2, 0.22],
            );
            put(
              "cactus-arms",
              lowCylinderGeo,
              cactus,
              plant.clone().add(new THREE.Vector3(0.55, 1.25, 0)),
              [0.15, 1.1, 0.15],
              [0, 0, Math.PI / 2],
            );
            put(
              "cactus-tips",
              lowCylinderGeo,
              cactus,
              plant.clone().add(new THREE.Vector3(1, 1.7, 0)),
              [0.15, 1.1, 0.15],
            );
          }
        }
      }
    }
    for (const [key, { geometry, material, matrices }] of groups)
      this.installInstance(key, geometry, material, matrices);
  }

  buildAtmosphere() {
    // Broad textured pools imply street lighting without adding dynamic lights.
    const glow = makeCanvasTexture(
      (ctx, w, h) => {
        const gradient = ctx.createRadialGradient(
          w / 2,
          h / 2,
          1,
          w / 2,
          h / 2,
          w / 2,
        );
        gradient.addColorStop(0, "rgba(188,224,255,.23)");
        gradient.addColorStop(0.3, "rgba(132,185,231,.10)");
        gradient.addColorStop(1, "rgba(90,160,220,0)");
        ctx.fillStyle = gradient;
        ctx.fillRect(0, 0, w, h);
      },
      64,
      64,
    );
    const pool = this.basic({
      map: glow,
      transparent: true,
      depthWrite: false,
      blending: THREE.AdditiveBlending,
      opacity: this.map.id === "neon" ? 0.65 : 0.22,
    });
    const geometry = this.trackGeometry(new THREE.PlaneGeometry(1, 1));
    const matrices = [];
    const dummy = new THREE.Object3D();
    for (let i = 0; i < this.samples.length; i += 18) {
      const p = this.samples[i],
        t = tangentAt(this.samples, i);
      dummy.position.set(p.x, 0.058, p.z);
      dummy.rotation.set(-Math.PI / 2, 0, -Math.atan2(t.x, t.z));
      dummy.scale.set(17, 28, 1);
      dummy.updateMatrix();
      matrices.push(dummy.matrix.clone());
    }
    this.installInstance("baked-street-light", geometry, pool, matrices);

  }

  buildTraffic() {
    this.trafficLimits = trafficSpeedLimits(this.samples);
    const count = this.mode === "escape" ? (this.lowPower ? 12 : 18) : this.map.id === "neon" && !this.lowPower ? 9 : 6;

    for (let i = 0; i < count; i++) {
      const spec = {
        kind: "car",

        profile:i%2?"rally":"coupe",
        commuter:i%2?"hatch":"coupe",
      };

      const color = ["#2d465c", "#6e293e", "#4b5d66", "#1c6872", "#70502b"][
        i % 5
      ];

      const traffic = createVehicle(spec, color);

      traffic.scale.setScalar(.94);
      traffic.userData.signalPhase=(i*.317)%.78;

      const routeIndex = Math.floor((i + 1) * this.samples.length / (count + 1));

      traffic.position.copy(this.samples[routeIndex]);

      const tangent = tangentAt(this.samples, routeIndex);

      const side = new THREE.Vector3(-tangent.z, 0, tangent.x);

      traffic.position.addScaledVector(side, i % 2 ? 3.2 : -3.2);

      alignVehicleToSurface(
        traffic,
        this.roadSurfaceY,
      );

      traffic.rotation.y = Math.atan2(-tangent.x, -tangent.z);

      traffic.userData.disposeWithWorld = true;

      traffic.traverse((object) => {
        object.userData.disposeWithWorld = true;

        object.castShadow = false;
      });

      this.group.add(traffic);

      const cruiseSpeed = 7.5 + (i % 4) * 1.8;
      this.traffic.push({
        mesh: traffic,
        cruiseSpeed,
        steering: 0,
        acceleration: 0,
        heading: traffic.rotation.y,
        index: routeIndex,
        progress: 0,
        speed: Math.min(cruiseSpeed, this.trafficLimits[routeIndex]),
        lane: i % 2 ? 3.2 : -3.2,
        cruisingLane: i % 2 ? 3.2 : -3.2,
      });
    }
  }

  gatePosition(index) {
    return index === 0 ? this.finishLine : this.route[index];
  }

  lapFraction(actor) {
    const position = actor.mesh.position;
    const stride = this.samples.length / this.route.length;
    if (actor.cut) {
      const { road, gate } = actor.cut;
      const from = this.sampleDistances[this.authorSegmentToRouteIndex(road.from) * stride];
      const to = this.sampleDistances[this.authorSegmentToRouteIndex(road.to) * stride];
      const previous = road.points[gate - 1], target = road.points[gate];
      const dx = target.x - previous.x, dz = target.z - previous.z;
      const along = clamp(((position.x - previous.x)*dx + (position.z - previous.z)*dz) / (dx*dx + dz*dz || 1), 0, 1);
      const fraction = (gate - 1 + along) / (road.points.length - 1);
      return (from + (to - from) * fraction - this.timingOffset) / this.courseLength;
    }
    const { distance } = this.mainLocation(actor);
    return clamp((distance - this.timingOffset) / this.courseLength, 0, 1);
  }

  mainLocation(actor) {
    const position = actor.mesh.position;
    const samples = this.samples, count = samples.length, stride = count / this.route.length;
    const end = (actor.next || this.route.length) * stride;
    const last = actor.next === 0 ? end + this.finishSamples : end;
    let closest = Infinity, distance = 0, sample = 0;
    for (let i = end - stride; i < last; i++) {
      const index = i % count, a = samples[index], b = samples[(index + 1) % count];
      const dx = b.x - a.x, dz = b.z - a.z;
      const t = clamp(((position.x - a.x) * dx + (position.z - a.z) * dz) / (dx * dx + dz * dz || 1), 0, 1);
      const squared = (position.x - a.x - t * dx) ** 2 + (position.z - a.z - t * dz) ** 2;
      if (squared < closest) {
        closest = squared;
        sample = i;
        distance = (i >= count ? this.courseLength : 0) + this.sampleDistances[index]
          + t * (this.sampleDistances[index + 1] - this.sampleDistances[index]);
      }
    }
    return { distance, sample };
  }

  markSectors(gates) {
    const paint = this.basic({color: 0x8cf5d8});
    for (const gate of gates) {
      if (this.timingLines.has(gate)) continue;
      const {point, forward} = this.gateLines[gate];
      this.timingLines.set(gate, {point, forward});
      const yaw = Math.atan2(forward.x, forward.z);
      for (const offset of [-.4, .4]) {
        const at = localPoint(point, yaw, 0, .20, offset);
        mesh(this.group, box, paint, [at.x, at.y, at.z], [roadHalfWidth * 2, .025, .24], [0, yaw, 0]);
      }
    }
  }

  finishFraction(fromX, fromZ, to) {
    return this.timingFraction(0, fromX, fromZ, to);
  }

  timingFraction(gate, fromX, fromZ, to, road = null) {
    const {point: line, forward} = (road ? road.gateLines : this.gateLines)[gate];
    const before = (fromX - line.x) * forward.x + (fromZ - line.z) * forward.z;
    const after = (to.x - line.x) * forward.x + (to.z - line.z) * forward.z;
    if (!(before < 0 && after >= 0)) return null;
    const fraction = -before / (after - before);
    const x = fromX + (to.x - fromX) * fraction - line.x;
    const z = fromZ + (to.z - fromZ) * fraction - line.z;
    const halfWidth = road ? shortcutHalfWidth : roadHalfWidth;
    return Math.abs(x * forward.z - z * forward.x) <= halfWidth + shoulderAllowance ? fraction : null;
  }

  markCrossed(index, road = null) {
    const line = road ? road.gateLines[index] : this.gateLines[index];
    const point = road ? road.points[index] : this.gatePosition(index);
    const arch = this.passedArch;
    arch.position.set(point.x, road ? road.heightProfile[index] : point.y, point.z);
    arch.rotation.y = Math.atan2(line.forward.x,line.forward.z);
    arch.scale.set(road ? 1 : roadHalfWidth/shortcutHalfWidth,road ? 1 : 4.75/4.2,1);
    this.passedDirection = line.forward;
    this.passedAge = 0;
    this.passedGlow.opacity = .63;
    arch.visible = true;
  }

  setNextMarker(index, label = index ? "GATE " + index : "LAP LINE", road = null, gate = 0) {
    if (road) gate = shortcutMarkerIndex(road, gate);
    if (this.activeMarker === index && this.gateLabel === label && this.markedRoad === road && this.branchIndex === gate) return;
    const roadChanged = this.markedRoad !== road || this.activeMarker !== index;
    this.markedRoad = road;
    this.branchIndex = gate;
    this.activeMarker = index;
    const position = road ? road.points[gate] : this.gatePosition(index);
    const height = road ? road.heightProfile[gate] : position.y;
    this.branchGate.visible = !!road;
    if (road) {
      const {forward} = road.gateLines[gate];
      this.branchGate.position.set(position.x, height, position.z);
      this.branchGate.rotation.y = Math.atan2(forward.x, forward.z);
    }
    const texture = this.gateBeacon.material.map;
    if (this.gateLabel !== label) {
      this.gateLabel = label;
      const ctx = texture.image.getContext("2d");
      ctx.fillStyle = "#062a29"; ctx.fillRect(0, 0, 512, 96);
      ctx.lineWidth = 8; ctx.strokeStyle = "#76ffce"; ctx.strokeRect(4, 4, 504, 88);
      ctx.fillStyle = "#ffffff"; ctx.font = "bold 52px sans-serif"; ctx.textAlign = "center";
      ctx.fillText(label, 256, 67, 485);
      texture.needsUpdate = true;
    }
    this.gateBeacon.position.set(position.x, height + 6.6, position.z);
    if (!roadChanged) return;
    for(const [slot,marker] of this.markers.entries()){
      marker.visible=slot===1 || !road;
      if (!marker.visible) continue;
      const gate=slot===1 && !road ? (index+1)%this.route.length : index;
      const {point,forward}=this.gateLines[gate];
      marker.position.copy(point);
      marker.rotation.y=Math.atan2(forward.x,forward.z);
    }
  }

  tunnelCover(actor) {
    if(actor.roadBranch || !Number.isFinite(actor.courseDistance))return 0;
    for(const {center,half} of this.tunnelSpans){
      const gap=Math.abs(actor.courseDistance-center)%this.courseLength;
      const depth=half-Math.min(gap,this.courseLength-gap);
      if(depth>0)return THREE.MathUtils.smoothstep(depth,0,8);
    }
    return 0;
  }

  nearCrossStreet(position, margin) {
    return this.flyovers.some(layout => distanceToFlyover(position, layout) < 5.6 + margin);
  }

  distanceToRoad(position) {
    let nearest = this.projectMainRoad(position).distance;
    for (const shortcut of this.shortcutRoads) {
      nearest = Math.min(nearest, nearestPointOnPath(position, shortcut.points, false).distance);
    }
    return nearest;
  }

  constrainToRoad(actor) {
    const position = actor.mesh.position;
    let center = this.projectMainRoad(position);
    const segment = center.index;
    actor.courseSection = Math.floor(segment * this.controlRoute.length / this.samples.length);
    actor.courseDistance = THREE.MathUtils.lerp(this.sampleDistances[segment], this.sampleDistances[segment + 1], center.fraction);
    const onMainSurface = center.distance <= roadHalfWidth;
    let pastEdge = center.distance - roadHalfWidth;
    let branch = null;
    const activeRoad = actor.cut?.road ?? actor.roadBranch;
    const stride = this.samples.length / this.controlRoute.length;
    for (const road of this.shortcutRoads) {
      if (actor.role === "race" || (activeRoad && activeRoad !== road)) continue;
      if (!activeRoad) {
        // A car can only join at a mouth. Skip distant branches before projecting
        // onto all their segments. Keep the closed-loop seam at the first gate.
        const entryGap=Math.abs(segment-road.from*stride), exitGap=Math.abs(segment-road.to*stride);
        if (Math.min(entryGap,exitGap,this.samples.length-entryGap,this.samples.length-exitGap)>stride) continue;
      }
      const candidate = nearestPointOnPath(position, road.points, false);
      const junction = candidate.index < 3 || candidate.index >= road.points.length - 4;
      const following = actor.roadBranch === road;
      if (!following && !actor.cut && junction) {
        // A shortcut mouth can pass next to an unrelated part of the loop.
        // Only the main-road segment that actually owns the junction connects.
        const mouth = (candidate.index < 3 ? road.from : road.to) * stride;
        const gap = Math.abs(segment - mouth);
        if (Math.min(gap, this.samples.length - gap) > stride) continue;
      }
      // Neighbouring shoulders and overpasses are not junctions. Hold the
      // current surface through the middle of a shortcut even at a crossing.
      if (!following && !junction && actor.cut?.road !== road) continue;
      const pastShortcut = candidate.distance - shortcutHalfWidth;
      const aboveJunction = road.elevated &&
        (actor.roadHeight > this.roadSurfaceY + .22 || road.heightProfile[candidate.index] > this.roadSurfaceY + .22);
      if ((following && (!junction || aboveJunction)) || pastShortcut + (following ? -.4 : .4) < pastEdge) {
        center = candidate;
        pastEdge = pastShortcut;
        branch = road;
      }
    }
    this.alignRoadSurface(actor, branch, center);
    // The main ribbon covers the loose surface at shared level junctions.
    const exposedShortcut = branch && (!onMainSurface || actor.roadHeight > this.roadSurfaceY + .04);
    actor.onGravel = !!exposedShortcut || !!this.gravelSegments?.[segment];
    if (branch) {
      const stride = this.samples.length / this.route.length;
      const from = this.sampleDistances[this.authorSegmentToRouteIndex(branch.from) * stride];
      const to = this.sampleDistances[this.authorSegmentToRouteIndex(branch.to) * stride];
      const fraction = (center.index + center.fraction) / (branch.points.length - 1);
      actor.courseDistance = from + ((to - from + this.courseLength) % this.courseLength) * fraction;
    }
    if (branch?.elevated && actor.roadHeight > this.roadSurfaceY + .08) return true;
    if (pastEdge > shoulderAllowance) {
      const nx = (center.x - position.x) / center.distance;
      const nz = (center.z - position.z) / center.distance;
      position.x += nx * (pastEdge - shoulderAllowance);
      position.z += nz * (pastEdge - shoulderAllowance);
      deflectVelocity(actor, nx, nz, 0);
    }
    return pastEdge <= 0;
  }

  hasMergedFromShortcut(road, actor, fromX, fromZ) {
    const pos = actor.mesh.position, end = road.points.at(-1);
    if (Math.hypot(pos.x - end.x, pos.z - end.z) > 44 || actor.surfaceY > this.roadSurfaceY + .55) return false;
    const location = this.projectMainRoad(pos);
    if (location.distance > roadHalfWidth) return false;
    const stride = this.samples.length / this.route.length;
    const merge = this.authorSegmentToRouteIndex(road.to) * stride;
    const relative = (location.index - merge + this.samples.length) % this.samples.length;
    if (relative >= stride) return false;
    const a = this.samples[location.index], b = this.samples[(location.index + 1) % this.samples.length];
    return (pos.x - fromX) * (b.x - a.x) + (pos.z - fromZ) * (b.z - a.z) > 0;
  }

  alignRoadSurface(actor, branch, center) {
    actor.roadBranch = branch;
    setRoadGrade(actor,branch,center?.index);
    actor.roadHeight = branch ? THREE.MathUtils.lerp(branch.heightProfile[center.index],
      branch.heightProfile[center.index + 1], center.fraction) : this.roadSurfaceY;
    // A raised deck has a parapet instead of a shoulder. Apply this to the
    // rendered position of a network peer as well as to local contact physics.
    if (branch?.elevated && actor.roadHeight > this.roadSurfaceY + .08 && center.distance > .001) {
      const pos=actor.mesh.position, nx=(pos.x-center.x)/center.distance, nz=(pos.z-center.z)/center.distance;
      const outside=center.distance+hullReach(actor.mesh,nx,nz)+.12-shortcutHalfWidth;
      if(outside>0){
        pos.x-=nx*outside;pos.z-=nz*outside;
        deflectVelocity(actor,-nx,-nz,0);
      }
    }
  }

  axleSurface(actor) {
    const mesh=actor.mesh, road=actor.roadBranch, span=mesh.userData.axleSpan;
    const sin=Math.sin(mesh.rotation.y),cos=Math.cos(mesh.rotation.y);
    const scale=mesh.scale.z*(mesh.userData.roadRig?.scale.z??1);
    const front=span.frontZ*scale,rear=span.rearZ*scale;
    const sample=z=>{
      const point={x:mesh.position.x+sin*z,z:mesh.position.z+cos*z};
      const hit=nearestPointOnPath(point,road.points,false);
      return THREE.MathUtils.lerp(road.heightProfile[hit.index],road.heightProfile[hit.index+1],hit.fraction);
    };
    const frontY=sample(front),rearY=sample(rear);
    const along=(rearY-frontY)/(rear-front || 1);
    const correction=along-(actor.roadSlopeX*sin+actor.roadSlopeZ*cos);
    return {y:rearY-along*rear,slopeX:actor.roadSlopeX+correction*sin,slopeZ:actor.roadSlopeZ+correction*cos};
  }

  roadSupportAt(position, previousHeight, previousRoad) {
    let support = null;
    for (const road of this.shortcutRoads) {
      if (!road.heightProfile?.length) continue;
      const center = nearestPointOnPath(position, road.points, false);
      // A peer already on this deck may interpolate past the rail for a frame.
      // Keep its support long enough for the hull constraint to bring it back.
      const reach = shortcutHalfWidth + (road === previousRoad ? shoulderAllowance : 0);
      if (center.distance > reach || (support && center.distance >= support.center.distance)) continue;
      const height = THREE.MathUtils.lerp(road.heightProfile[center.index], road.heightProfile[center.index + 1], center.fraction);
      if (road !== previousRoad && Number.isFinite(previousHeight) && height - previousHeight > 1.1 &&
          this.projectMainRoad(position).distance <= roadHalfWidth + shoulderAllowance) continue;
      support = {road, center, height};
    }
    return support;
  }

  getRoadHeightAt(x, z, previousHeight) {
    return this.roadSupportAt({x, z}, previousHeight)?.height ?? this.roadSurfaceY;
  }

  createVisibilityCells() {
    this.visibilityCells = [];
    // A building enters the draw list when its nearest point reaches the
    // draw distance. Clip beyond its opposite wall and the chase camera.
    this.clipPadding=100;
    const moving=new Set(this.destructibles);
    this.group.updateWorldMatrix(true,false);
    for (const object of this.group.children) {
      if (!object.isMesh || object.frustumCulled === false || moving.has(object)) continue;
      // Commit the final placement of static scenery, including anything added
      // after batching. Bounds and drawing now use the same world transform.
      object.updateWorldMatrix(false,false);
      object.matrixAutoUpdate=false;
      if (!object.geometry.boundingSphere)
        object.geometry.computeBoundingSphere();
      if (object.isInstancedMesh && !object.boundingSphere)
        object.computeBoundingSphere();
      const sphere = (
        object.isInstancedMesh
          ? object.boundingSphere
          : object.geometry.boundingSphere
      ).clone();
      sphere.applyMatrix4(object.matrixWorld);
      const architecture=object.name.startsWith("instances:");
      if (sphere.radius > 160 && !architecture) continue;
      if(architecture)this.clipPadding=Math.max(this.clipPadding,2*sphere.radius+22);
      this.visibilityCells.push({ object, sphere });
    }
    this.visibilityTimer = 0;
  }

  update(dt, time, focus, distance = 290, animateScenery = true, flag = "furled", racers = [], camera) {
    this.streetLife.update(dt,time,focus,distance,animateScenery,racers[0]?.speed || 0,camera);
    this.finishMarshal.update(flag, time, dt, focus, distance, animateScenery);
    if (this.passedArch.visible && focus) {
      const p=this.passedArch.position, f=this.passedDirection;
      const beyond=(focus.x-p.x)*f.x+(focus.z-p.z)*f.z;
      this.passedAge+=dt;
      const fade=Math.max(THREE.MathUtils.smoothstep(beyond,8,19),THREE.MathUtils.smoothstep(this.passedAge,.85,1.70));
      this.passedGlow.opacity=.63*(1-fade);
      this.passedArch.visible=fade<1;
    }
    if (animateScenery) {
      this.landmark.update(time, focus, distance);
      if (this.tide) this.tide.value = time;
      if (this.foliageWind) this.foliageWind.value = time * .74;
    }
    for (const crossing of this.crossings) crossing.update(time, focus, distance);
    this.visibilityTimer -= dt;
    if (focus && this.visibilityTimer <= 0) {
      this.visibilityTimer = 0.2;
      for (const { object, sphere } of this.visibilityCells)
        object.visible =
          focus.distanceToSquared(sphere.center) <
          (distance + sphere.radius) ** 2;
    }
    for (const traffic of this.traffic) {
      const limit = Math.min(followingSpeed(traffic, racers), followingSpeed(traffic, this.traffic), traffic.barrierLimit ?? Infinity);
      const oldLane=traffic.lane;
      if (this.mode === "escape") {
        const targetLane=time<(traffic.yieldUntil??0) ? Math.sign(traffic.cruisingLane)*8 : traffic.cruisingLane;
        const direction=Math.sign(targetLane-traffic.lane);
        if(Math.abs(targetLane-traffic.lane)>.22){
          traffic.signalSide=direction;traffic.signalUntil=time+.60;
        }
        traffic.mesh.userData.signalSide=time<traffic.signalUntil?traffic.signalSide:0;
        traffic.mesh.userData.hazards=traffic.barrierLimit<.8 && traffic.speed<1.4;
        // Turning onto the shoulder takes distance. A stopped car stays where it stopped.
        const step=dt*Math.min(2.0,traffic.speed*.27);
        traffic.lane+=clamp(targetLane-traffic.lane,-step,step);
      }
      moveStreetTraffic(this.samples, this.trafficLimits, traffic, dt, limit);
      if(traffic.impactVX || traffic.impactVZ || traffic.impactSpin || traffic.impactX || traffic.impactZ || traffic.impactYaw){
        const decay=Math.exp(-3.5*dt),settle=Math.exp(-1.4*dt);
        traffic.impactX=((traffic.impactX||0)+(traffic.impactVX||0)*dt)*settle;
        traffic.impactZ=((traffic.impactZ||0)+(traffic.impactVZ||0)*dt)*settle;
        traffic.impactYaw=((traffic.impactYaw||0)+(traffic.impactSpin||0)*dt)*settle;
        traffic.impactVX=(traffic.impactVX||0)*decay;traffic.impactVZ=(traffic.impactVZ||0)*decay;traffic.impactSpin=(traffic.impactSpin||0)*decay;
        if(Math.abs(traffic.impactX)+Math.abs(traffic.impactZ)+Math.abs(traffic.impactYaw)+Math.abs(traffic.impactSpin)+Math.abs(traffic.impactVX)+Math.abs(traffic.impactVZ)<.002){
          traffic.impactX=traffic.impactZ=traffic.impactYaw=traffic.impactSpin=traffic.impactVX=traffic.impactVZ=0;
        }
      }
      traffic.mesh.position.x=traffic.x+(traffic.impactX||0);
      traffic.mesh.position.z=traffic.z+(traffic.impactZ||0);

      alignVehicleToSurface(
        traffic.mesh,
        this.roadSurfaceY,
      );

      traffic.mesh.rotation.y = traffic.heading+(traffic.impactYaw||0)-Math.atan2(traffic.lane-oldLane,Math.max(.05,traffic.speed*dt));

      if (
        !focus ||
        traffic.mesh.position.distanceToSquared(focus) < distance * distance
      ) {
        const poseDt=(traffic.poseDebt || 0)+dt;
        if(focus && traffic.mesh.position.distanceToSquared(focus)>(this.lowPower?52:80)**2 && poseDt<.1){
          traffic.poseDebt=poseDt;continue;
        }
        traffic.poseDebt=0;
        traffic.mesh.userData.acceleration = traffic.acceleration;
        animateVehicle(
          traffic.mesh,
          traffic.speed,
          false,
          time,
          traffic.steering,
          traffic.acceleration < -.5,
          false,
          poseDt,
        );
      }
    }

    const marker=this.markers[0], arrow=marker.userData.arrow;
    if (animateScenery && marker.visible) {
      arrow.rotation.z = time * 2;
      arrow.position.y = 2.85 + Math.sin(time * 3) * 0.12;
    }

    for (let i = 0; i < this.cityLights.length; i++) {
      const light = this.cityLights[i];

      light.intensity = animateScenery ? 3.0 + Math.sin(time * (0.8 + i * 0.17)) * 0.14 : 3.0;
    }
  }

  dispose() {
    this.disposed = true;
    this.finishMarshal?.dispose();
    this.streetLife?.dispose();
    if (this.skyReflection && this.scene.environment === this.skyReflection) this.scene.environment = null;
    this.scene.remove(this.group);

    const disposed = new Set();

    this.group.traverse((object) => {
      if (object.isInstancedMesh) object.dispose();
      if (
        (object.userData?.worldOwned ||
          object.geometry?.userData?.disposeWithActor) &&
        object.geometry && !object.geometry.userData.sharedScenery &&
        ![box, poleGeo, lowCylinderGeo, discGeo, sphereGeo, coneGeo].includes(
          object.geometry,
        )
      ) {
        object.geometry.dispose?.();
      }

      if (object.userData?.disposeWithWorld) {
        if (Array.isArray(object.material)) {
          object.material.forEach((material) => {
            if (material.userData.disposeWithActor) material.dispose?.();
          });
        } else {
          if (object.material?.userData.disposeWithActor)
            object.material.dispose();
        }
      }
    });

    for (const material of this.materials) {
      if (!disposed.has(material)) {
        material.dispose?.();
        disposed.add(material);
      }
    }

    for (const texture of new Set(this.textures)) {
      texture.dispose?.();
    }

    for (const geometry of new Set(this.geometries)) geometry.dispose();
    this.materials.length = 0;
    this.textures.length = 0;
    this.geometries.length = 0;

    this.materialCache.clear();
    this.instancedBatches.clear();

    this.markers.length = 0;
    this.traffic.length = 0;
    this.destructibles.length = 0;
    this.cityLights.length = 0;
  }
}
