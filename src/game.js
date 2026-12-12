import {openBikeService} from "./motorcycle-service.js";
import {dressRoadBike} from "./road-riders.js";
import { bodyContact, impactYaw } from "./contact.js";
import { TrafficPasses } from "./traffic-passes.js";
import { openingDuration,getawayBeat } from "./getaway-timeline.js";
import { eventLaps } from "./race-format.js";
import { advanceService, beginService, paintPitBoxes, serviceRemaining } from "./pit-lane.js";
import {courseWarmup,retireDraws,sceneBuildTurns,warmDraws,warmGridGeometry,warmTextures,waitForPicture} from "./course-warmup.js";
import {startGrid} from "./start-grid.js";
import { courseFlag } from "./finish-marshal.js";
import { storage } from "./storage.js";
import {filmPhotoTexture} from "./film-photo.js";
import { PaceLap } from "./pace-lap.js";
import { PursuitHeat, breakawayDistance, breakawaySeconds } from "./pursuit-heat.js";
import { nearestPointOnPath } from "./road-projection.js";
import { shortcutApproach, shortcutMarkerIndex, shortcutMergeCue } from "./shortcut-guide.js";
import { RaceTiming } from "./race-timing.js";
import { paceGhost } from "./pace-ghost.js";
import { approachingCorner } from "./corner-notes.js";
import * as THREE from "three";
import {
  createVehicle,
  loadVehicleDetail,
  animateVehicle,
  alignVehicleToSurface,
  applyStreetLighting,
  getVehicleGroundOffset,
  setVehicleColor,
  disposeVehicle,
  seatBikePassenger,
} from "./vehicle.js";
import { vehicles, patrolVehicle } from "./data.js";
import { Effects } from "./effects.js";
import { openBoardingBay } from "./boarding-bay.js";
import { createYard } from "./yard-scene.js";
import { AudioEngine } from "./audio.js";
import {districtLayout, loadDistrictLayout} from "./district-layout.js";
import { deviceProfile, measuredAdapterProfile } from "./graphics-profile.js";
import { QUALITY, createEnvironment } from "./rendering.js";
import {RendererResources} from "./renderer-resources.js";
import { FixedClock, damp, spring, pixelRatioFor, presentationDeadline } from "./timing.js";
import { addNitroPickups } from "./nitro-pickups.js";
import {nitroLens} from "./nitro-lens.js";
import {racePassenger} from "./race-passenger.js";
import { scoreDrift, driveStep } from "./driving.js";
import { createCrewDare } from "./crew-dare.js";
import { Tachometer } from "./tachometer.js";
import { SkidTrails } from "./skid-trails.js";
import { RoadLights } from "./road-lights.js";
import { advanceRoute, angleDelta, routeStateAt } from "./route-motion.js";

import { rivalDrivers, rivalPassenger, passengerById } from "./street-meet.js";

const clamp = THREE.MathUtils.clamp;
const chasePosition = new THREE.Vector3();
const chaseAim = new THREE.Vector3();
const riderFrustum=new THREE.Frustum(),riderProjection=new THREE.Matrix4();
const riderBounds=new THREE.Sphere(new THREE.Vector3(),3.1);

function contactMass(actor) {
  return ({bike: .55, heavy: 2.1, monster: 2.4})[actor.spec.kind] || 1;
}
function changeVelocity(actor, nx, nz, amount) {
  actor.velocityX = (actor.velocityX || 0) + nx * amount;
  actor.velocityZ = (actor.velocityZ || 0) + nz * amount;
  actor.speed = -Math.sin(actor.mesh.rotation.y) * actor.velocityX - Math.cos(actor.mesh.rotation.y) * actor.velocityZ;
}
const mod = (a, n) => ((a % n) + n) % n;
const gridRowSpacing = 8;
const carGrid=vehicles.filter(spec=>spec.kind==="car");
const streetGrid = carGrid.filter(spec => spec.profile === "street");
const bikeGrid=vehicles.filter(spec=>spec.kind==="bike");
function rivalVehicle(player,index) {
  const grid = player.profile === "street" ? streetGrid : player.kind === "bike" ? bikeGrid : carGrid;
  const start=Math.max(0,grid.indexOf(player));
  return grid[(start+index+1)%grid.length];
}

export class Game {
  constructor(stage, callbacks = {}) {
    this.stage = stage;

    this.callbacks = callbacks;

    this.keys = {};

    this.actors = [];

    this.remotes = new Map();

    this.projectiles = [];

    this.running = false;

    this.lastNetwork = 0;

    this.audio = new AudioEngine();

    this.fxTimer = 0;

    this.weaponCooldown = 0;

    this.automaticQuality = deviceProfile();
    this.applyQuality(storage.getItem("nightshift-quality") || "auto", false);
    this.shadowMapsEnabled = false;
    this.touch = {};
    this.guideShortcuts = storage.getItem("nightshift-guide-cuts") === "true";
    this.autoAccelerate = storage.getItem("nightshift-auto") !== "false";
    this.reducedMotion = storage.getItem("nightshift-reduced-motion") === "true" ||
      (storage.getItem("nightshift-reduced-motion") === null && matchMedia("(prefers-reduced-motion: reduce)").matches);
    document.documentElement.classList.toggle('reduced-motion',this.reducedMotion);
    this.lastFrameTime = 0;
    this.lastSimulationTime = 0;
    this.hudTimer = 0;
    this.clock = new FixedClock();
    this.frameCallback = (stamp) => this.frame(stamp);
    this.cameraVelocity = new THREE.Vector3();
    this.cameraLook = new THREE.Vector3();
    this.cameraAnchor = new THREE.Vector3();
    this.cameraReady = false;
    this.gpuResources=new RendererResources();
    this.prepareRenderer();

    this.scene = new THREE.Scene();
    this.scene.matrixAutoUpdate=false;

    this.camera = new THREE.PerspectiveCamera(
      65,
      innerWidth / innerHeight,
      0.1,
      800,
    );

    this.environment=null;
    this.studioReady=null;
    this.scene.environmentIntensity = 0.6;

    this.listen();

    this.resize = () => {
      this.camera.aspect = innerWidth / innerHeight;

      this.camera.updateProjectionMatrix();
      if (this.preview) return;

      this.applyRenderScale();

      this.renderer.setSize(innerWidth, innerHeight);
      this.speedLens?.prepare();
      if (this.running && this.paused) this.renderScene();
    };

    addEventListener("resize", this.resize);
  }

  listen() {
    addEventListener("blur", () => {
      this.keys = {};
      this.touch = {};
      if (this.running && !this.paused && this.phase !== "finished")
        this.togglePause();
    });
    document.addEventListener("visibilitychange", () => {
      if (
        document.hidden &&
        this.running &&
        !this.paused &&
        this.phase !== "finished"
      )
        this.togglePause();
    });
    addEventListener("keydown", (e) => {
      this.keys[e.code] = true;

      if (
        this.running && !this.paused && this.phase !== "finished" &&
        ["ArrowUp", "ArrowDown", "ArrowLeft", "ArrowRight", "Space"].includes(
          e.code,
        )
      ) {
        e.preventDefault();
      }

      if (e.code === "Escape" && !e.repeat && this.running) {
        this.togglePause();
      }
    });

    addEventListener("keyup", (e) => {
      this.keys[e.code] = false;
    });
  }

  setReducedMotion(reduced){
    this.reducedMotion=reduced;this.boostPull=0;
    if(!reduced && this.running && !this.speedLens){
      this.speedLens=nitroLens(this.renderer);
      this.speedLens.prepare();
    }
  }

  prepareRenderer() {
    const antialias=this.qualityMode!=="battery";
    if(this.renderer && antialias===this.antialiasRequest)return;
    const previous=this.renderer;
    // Antialiasing is fixed when a WebGL context is created. Change it between
    // scenes so a manual quality change also takes effect on the next grid.
    try {
      this.renderer=new THREE.WebGLRenderer({antialias,powerPreference:"low-power"});
      this.antialiasRequest=antialias;
    } catch(error) {
      if (!previous)throw error;
      return;
    }
    this.displayLost=false;
    const renderer=this.renderer, canvas=renderer.domElement;
    if(!previous){
      this.automaticQuality=measuredAdapterProfile(renderer,this.automaticQuality);
      if(this.qualityChoice==="auto")this.applyQuality("auto",false);
    }
    renderer.debug.checkShaderErrors=import.meta.env.DEV;
    this.rendererEvents?.abort();
    this.rendererEvents=new AbortController();
    const events={signal:this.rendererEvents.signal};
    canvas.addEventListener("webglcontextlost",event=>{
      if (this.renderer!==renderer) return;
      event.preventDefault();
      this.displayLost=true;
      if (this.running && !this.paused && this.phase!=="finished") this.togglePause();
      cancelAnimationFrame(this.previewFrame);this.previewFrame=0;
      this.callbacks.display?.(true);
    },events);
    canvas.addEventListener("webglcontextrestored",()=>{
      if (this.renderer!==renderer) return;
      this.displayLost=false;
      if (this.preview) this.preview.redraw();
      else if (this.running && this.paused && !document.hidden) this.renderScene();
      this.callbacks.display?.(false);
    },events);
    this.applyRenderScale();
    this.renderer.setSize(innerWidth,innerHeight);
    this.renderer.setClearColor(0x07111d,1);
    this.renderer.outputColorSpace=THREE.SRGBColorSpace;
    this.renderer.shadowMap.enabled=this.shadowMapsEnabled;
    this.renderer.shadowMap.type=this.lowPower?THREE.BasicShadowMap:THREE.PCFSoftShadowMap;
    this.renderer.toneMapping=THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure=this.lowPower?1.16:1.28;
    this.renderer.domElement.className="game-canvas";
    this.stage.append(this.renderer.domElement);
    if(previous){
      this.gpuResources.retire();
      previous.domElement.remove();
      previous.dispose();previous.forceContextLoss();
      if (this.environment?.isRenderTargetTexture) {
        this.environment.dispose();this.environment=null;this.studioReady=null;
      }
    }
  }

  studioLighting() {
    const renderer=this.renderer;
    this.studioReady ??= createEnvironment(renderer).then(texture => {
      if (renderer!==this.renderer && texture.isRenderTargetTexture) {
        texture.dispose();this.studioReady=null;return this.studioLighting();
      }
      this.environment = texture;
      if (this.running && !this.world?.skyReflection) this.scene.environment = texture;
      return texture;
    });
    return this.studioReady;
  }

  courseReady(map,mode) {
    return this.World && (mode !== "escape" || this.Getaway) && districtLayout(map.id,this.qualityMode === "battery");
  }

  warmCourse(map,mode) {
    this.courseRequest ??= import("./world.js").then(({World}) => {
      this.World = World;
    }).catch(error => {
      this.courseRequest = null;
      throw error;
    });
    if (mode === "escape") this.getawayRequest ??= Promise.all([
      import("./pursuit-event.js"),loadVehicleDetail(patrolVehicle(carGrid[0]),true)?.catch(()=>{})
    ]).then(([{Getaway}]) => {
      this.Getaway=Getaway;
    }).catch(error => {
      this.getawayRequest=null;
      throw error;
    });
    return Promise.all([this.courseRequest,mode === "escape" ? this.getawayRequest : null,loadDistrictLayout(map.id,this.qualityMode === "battery")]);
  }

  mountPreview(host, spec, color) {
    if (!host?.isConnected || host.closest("[inert]") || this.running) return;
    this.clearPreview(false);
    this.prepareRenderer();

    // The showroom and race never draw together. Moving the existing canvas
    // keeps the graphics context, shader cache and environment probe warm.
    const renderer = this.renderer;
    renderer.toneMappingExposure = 1.18;
    renderer.shadowMap.enabled = false;
    renderer.domElement.className = "preview-canvas";
    renderer.domElement.style.removeProperty("width");
    renderer.domElement.style.removeProperty("height");
    host.append(renderer.domElement);

    const scene = new THREE.Scene();

    scene.background = new THREE.Color(0x080c12);
    // Own the flat studio plate so its shader, sampler and geometry retire
    // with this showroom. The panoramic race sky still follows the camera.
    const shader=THREE.ShaderLib.background;
    const workshop=new THREE.Mesh(new THREE.PlaneGeometry(2,2),new THREE.ShaderMaterial({
      name:"Workshop photograph",uniforms:THREE.UniformsUtils.clone(shader.uniforms),
      vertexShader:shader.vertexShader,fragmentShader:shader.fragmentShader,
      toneMapped:false,depthTest:false,depthWrite:false
    }));
    workshop.geometry.deleteAttribute("normal");
    workshop.renderOrder=-1000;workshop.frustumCulled=false;workshop.visible=false;scene.add(workshop);
    scene.environment = this.environment;
    scene.environmentIntensity = 1.12;

    const camera = new THREE.PerspectiveCamera(34, 1, 0.05, 120);

    const stage = new THREE.Group();

    scene.add(stage);

    const vehicle = createVehicle(spec, color);
    if (spec.asset && !vehicle.userData.asset) {
      loadVehicleDetail(spec,true)?.then(() => {
        if (this.preview?.vehicle === vehicle) {
          this.mountPreview(host, spec, "#" + vehicle.userData.paint.color.getHexString());
        }
      }).catch(() => {}); // The playable mesh stays available if the model download fails.
    }
    stage.add(vehicle);

    const hemi = new THREE.HemisphereLight(0xc6dce2, 0x121b18, 1.25);

    scene.add(hemi);

    const key = new THREE.DirectionalLight(0xfff3df, 2.35);

    key.position.set(5.5, 8.5, 6);

    scene.add(key);

    const rim = new THREE.DirectionalLight(0xb8cdd9, 2.3);

    rim.position.set(-6, 4.5, -5);

    scene.add(rim);

    const fill = new THREE.DirectionalLight(0xc5e2d4, .86);

    fill.position.set(7, 2.5, -5);

    scene.add(fill);

    const frontGlow = new THREE.PointLight(0xbde6ff, 2.4, 15, 2);

    frontGlow.position.set(0, 1.2, -4.5);

    scene.add(frontGlow);

    const backGlow = new THREE.PointLight(0xd4ff8c, 2.8, 15, 2);

    backGlow.position.set(0, 2.5, 3.6);

    scene.add(backGlow);

    const hull=vehicle.userData.footprint,previewSurfaceY=-.4;
    const targetY=previewSurfaceY+getVehicleGroundOffset(vehicle);
    alignVehicleToSurface(vehicle,previewSurfaceY);
    const aimY=targetY+(hull.top+hull.bottom)*.5;
    const halfHeight=(hull.top-hull.bottom)*.5;
    const elevation=spec.kind==="bike"?.18:.205;
    const sin=Math.sin(elevation),cos=Math.cos(elevation);
    const azimuth=.77;
    const viewDirection=new THREE.Vector3(Math.sin(azimuth)*cos,sin,Math.cos(azimuth)*cos);
    const focus=new THREE.Vector3(0,aimY,0);

    let active = true;
    let lastPreviewTime = 0;
    let wakeUntil = performance.now() + (this.reducedMotion ? 0 : 1800);
    let drag = null;
    let turn = spec.kind==="bike"?-1.24:-1.46;
    let entranceTurn=this.reducedMotion?0:.16;

    let time = 0;

    let width = 520;
    let height = 330;

    function cropWorkshop(){
      const uniforms=workshop.material.uniforms,photo=uniforms.t2D.value?.image;
      if(!photo)return;
      const scale=width/height/(photo.width/photo.height);
      const x=Math.min(1,scale),y=Math.min(1,1/scale);
      uniforms.uvTransform.value.setUvTransform((1-x)*.5,(1-y)*.5,x,y,0,0,0);
    }
    const resize = () => {
      const rect = host.getBoundingClientRect();

      width = Math.max(180, Math.floor(rect.width || 520));

      height = Math.max(180, Math.floor(rect.height || 330));

      const studioScale=this.lowPower?1:1.35;
      renderer.setPixelRatio(pixelRatioFor(width,height,Math.max(devicePixelRatio,studioScale),studioScale,
        this.lowPower?360000:510000,760));
      cropWorkshop();
      renderer.setSize(width, height, false);

      camera.aspect=width/height;
      const tanY=Math.tan(THREE.MathUtils.degToRad(camera.fov/2));
      const vertical=1/(tanY*.91),horizontal=1/(tanY*camera.aspect*.88);
      // Fit the complete body during a full turntable rotation. Vertex
      // supports put the tyres, rider and roof inside the live canvas.
      const side=halfHeight*sin+hull.radius*Math.hypot(cos,horizontal);
      const upper=halfHeight*Math.abs(sin+cos*vertical)+hull.radius*Math.abs(cos-sin*vertical);
      const lower=halfHeight*Math.abs(sin-cos*vertical)+hull.radius*(cos+sin*vertical);
      camera.position.copy(focus).addScaledVector(viewDirection,Math.max(side,upper,lower));
      camera.lookAt(focus);
      camera.updateProjectionMatrix();
      wake();
    };

    const observer = new ResizeObserver(resize);


    const cleanupMaterial = (material) => {
      if (!material?.userData?.sharedVehicle) material?.dispose?.();
    };

    let prime=null,materialsReady=false;
    const tick = (stamp = performance.now()) => {
      this.previewFrame = 0;
      if (!active || document.hidden) return;
      if(!materialsReady){
        prime??=warmDraws(renderer,scene,camera,[scene]);
        materialsReady=prime();
        if(!materialsReady){this.previewFrame=requestAnimationFrame(tick);return;}
        prime=null;
      }
      const fps=drag?(this.lowPower?24:30):15;
      if (stamp - lastPreviewTime < 1000 / fps - .5) {
        this.previewFrame = requestAnimationFrame(tick); return;
      }
      const delta = Math.min(
        (stamp - (lastPreviewTime || stamp - 33)) / 1000,
        0.1,
      );
      lastPreviewTime = stamp;
      time += delta;

      stage.rotation.y = turn+entranceTurn*Math.exp(-4*time);
      vehicle.position.y = targetY;

      animateVehicle(vehicle, 0, false, time, 0, false, false, delta);

      renderer.render(scene, camera);
      if (stamp < wakeUntil) this.previewFrame = requestAnimationFrame(tick);
    };
    function wake() {
      if (active && !document.hidden && !thisGame.displayLost && !thisGame.previewFrame)
        thisGame.previewFrame = requestAnimationFrame(tick);
    }
    const thisGame = this;
    function changedMaterials(){
      if(!active)return;
      materialsReady=false;prime=null;wake();
    }
    dressRoadBike(vehicle)?.ready.then(changedMaterials);
    const down = (event) => {
      turn+=entranceTurn*Math.exp(-4*time);entranceTurn=0;
      drag = { id: event.pointerId, x: event.clientX };
      host.setPointerCapture?.(event.pointerId);
    };
    const move = (event) => {
      if (!drag || drag.id !== event.pointerId) return;
      turn += (event.clientX - drag.x) * .008;
      drag.x = event.clientX; wake();
    };
    const release = () => { drag = null; };
    const visibility = () => {
      if (document.hidden) { cancelAnimationFrame(this.previewFrame); this.previewFrame = 0; }
      else wake();
    };
    host.style.touchAction = "pan-y";
    host.setAttribute("aria-label", "Vehicle preview. Drag to rotate.");
    host.addEventListener("pointerdown", down);
    host.addEventListener("pointermove", move);
    host.addEventListener("lostpointercapture", release);
    host.addEventListener("pointerup", release);
    document.addEventListener("visibilitychange", visibility);
    resize();
    observer.observe(host);
    vehicle.userData.shadowReady?.then(changedMaterials);
    this.studioLighting().then(texture=>{
      if(active && scene.environment!==texture){scene.environment=texture;changedMaterials();}
    });
    this.workshopPlate??=filmPhotoTexture(new URL("./garage/workshop.webp",import.meta.url).href)
      .then(texture=>{texture.colorSpace=THREE.SRGBColorSpace;return texture;})
      .catch(()=>{this.workshopPlate=null;});
    this.workshopPlate.then(texture=>{
      if(!active || !texture)return;
      workshop.material.uniforms.t2D.value=texture;workshop.visible=true;cropWorkshop();changedMaterials();
    });

    this.preview = {
      renderer,
      active,
      observer,
      scene,
      host,
      vehicle,
      redraw: wake,
      recolor(paint) { setVehicleColor(vehicle, paint); wake(); },

      dispose: () => {
        active = false;
        host.removeEventListener("pointerdown", down);
        host.removeEventListener("pointermove", move);
        host.removeEventListener("pointerup", release);
        host.removeEventListener("lostpointercapture", release);
        document.removeEventListener("visibilitychange", visibility);
        observer.disconnect();
        this.gpuResources.remember(scene);
        // The showroom and the road use the same chassis, fittings and
        // wardrobe. Retire just this instance before releasing the studio.
        retireDraws(renderer,()=>{
          disposeVehicle(vehicle);
          scene.traverse(o=>{
            o.geometry?.dispose();
            if(Array.isArray(o.material))o.material.forEach(cleanupMaterial);
            else cleanupMaterial(o.material);
          });
        });
      },
    };
  }

  openBoardingBay(layer, crew) {
    return openBoardingBay(layer, this, crew);
  }

  createYard(host, map) { return createYard(this, host, map); }

  clearPreview(restoreRaceCanvas = true) {
    if (!this.preview) return;
    cancelAnimationFrame(this.previewFrame);
    this.previewFrame = 0;
    this.preview.dispose();
    this.preview = null;
    if (restoreRaceCanvas) {
      this.stage.append(this.renderer.domElement);
      this.renderer.domElement.className = "game-canvas";
      this.renderer.toneMappingExposure = this.lowPower ? 1.16 : 1.28;
      this.renderer.shadowMap.enabled = this.shadowMapsEnabled;
      this.resize();
    }
  }

  reserveDistrict(map, mode) {
    const quality=this.qualityMode, current=this.districtSlot;
    if(current?.map===map && current.mode===mode && current.quality===quality)return;
    this.releaseDistrict();
    const slot={map,mode,quality};
    this.districtSlot=slot;
    slot.ready=(async()=>{
      await this.warmCourse(map,mode);
      await new Promise(requestAnimationFrame);
      if(slot.cancelled)return null;
      const scene=new THREE.Scene();scene.matrixAutoUpdate=false;
      scene.environment=this.environment;scene.environmentIntensity=.6;
      const world=slot.world=new this.World(scene,map,quality==="battery",mode,undefined,quality,true);
      if(!await world.finishBuild(()=>slot.cancelled))return null;
      await world.lightingReady;
      if(slot.cancelled)return null;
      const textures=new Set(world.textures);
      const upload=()=>{
        if(this.districtSlot!==slot || this.displayLost)return;
        if(!warmTextures(this.renderer,textures))slot.frame=requestAnimationFrame(upload);
      };
      slot.frame=requestAnimationFrame(upload);
      return world;
    })().catch(error=>{
      if(this.districtSlot===slot)this.releaseDistrict();
      console.warn("District preparation",error);return null;
    });
  }

  releaseDistrict() {
    const slot=this.districtSlot;
    if (!slot) return;
    this.districtSlot=null;slot.cancelled=true;cancelAnimationFrame(slot.frame);slot.world?.dispose();
  }

  prepareGrid(config, depart=false) {
    if (this.running || config.network) return;
    if (this.stagedGrid) {
      if (depart) this.stagedGrid.choose(config);
      return;
    }
    const slot = {config, locked:false};
    slot.choice = new Promise(resolve=>{
      slot.choose = selected=>{
        if(slot.locked)return;
        slot.locked=true;
        if(selected)slot.config.passengerId=selected.passengerId;
        resolve();
      };
    });
    if(depart)slot.choose(config);
    slot.ready = this.start(config, slot).catch(error => {
      slot.failed = true;
      console.warn("Starting grid preparation", error);
    });
  }

  async start(config, staging = null) {
    const slot = this.stagedGrid;
    if (!staging && slot && Object.keys(config).every(key =>
      config[key] === slot.config[key] || key==="passengerId" && !slot.locked)) {
      slot.released=true;
      slot.choose(config);

      await slot.ready;
      if (this.stagedGrid !== slot) return;
      if (slot.failed) { this.stop(); return this.start(config); }
      await this.presentGrid();
      if(this.stagedGrid!==slot)return;
      this.stagedGrid = null;
      this.activateRun();
      return;
    }
    this.clearPreview();

    this.stop();
    this.stagedGrid = staging;
    const request = this.pendingStart = {};

    if (!this.courseReady(config.map,config.mode.id)) {
      do {
        await this.warmCourse(config.map,config.mode.id);
        if (this.pendingStart !== request) return;
      } while (!this.courseReady(config.map,config.mode.id));
    }
    this.prepareRenderer();
    this.studioLighting();
    this.config = config;

    const district=this.districtSlot;
    let preparedWorld=null;
    if(district?.map===config.map && district.mode===config.mode.id && district.quality===this.qualityMode){
      preparedWorld=await district.ready;
      if(this.pendingStart!==request)return;
      if(this.districtSlot===district)this.districtSlot=null;
      if(preparedWorld)this.scene=preparedWorld.scene;
    }else this.releaseDistrict();
    if(!preparedWorld?.skyReflection){
      this.scene.environment = this.environment;
      this.scene.environmentIntensity = .6;
    }
    this.lastFrameTime = 0;
    this.lastSimulationTime = 0;
    this.clock.reset();
    this.lastNetwork = 0;
    this.cameraReady = false;
    this.cameraVelocity.set(0, 0, 0);

    const compactDistrict = this.qualityMode === "battery";
    const buildInTurns=!!staging || !config.network;
    const buildTurn=buildInTurns?sceneBuildTurns(()=>this.pendingStart!==request):null;
    this.world = preparedWorld ?? new this.World(this.scene, config.map, compactDistrict, config.mode.id, undefined, this.qualityMode, buildInTurns);
    if(buildInTurns && !preparedWorld && !await this.world.finishBuild(()=>this.pendingStart!==request))return;
    if(buildTurn && !await buildTurn())return;
    this.bottles=addNitroPickups(this.world);
    this.camera.far = QUALITY[this.qualityMode].distance + this.world.clipPadding;
    this.camera.updateProjectionMatrix();

    this.effects = new Effects(this.scene);
    if(!this.reducedMotion){
      this.speedLens=nitroLens(this.renderer);
      this.speedLens.prepare();
    }
    this.skids = new SkidTrails(this.scene);
    this.roadLights = new RoadLights(this.scene, config.map.id);

    this.actorGroup = new THREE.Group();

    this.actorGroup.name = "GameplayActors";

    this.scene.add(this.actorGroup);

    this.projectiles = [];

    this.weaponCooldown = 0;

    this.projectileGeo = new THREE.SphereGeometry(0.22, 10, 8);
    this.projectileGeo.userData.disposeWithActor = true;

    this.bulletMat = new THREE.MeshBasicMaterial({
      color: 0x9eefff,
      toneMapped: false,
    });
    this.bulletMat.userData.disposeWithActor = true;

    this.rocketMat = new THREE.MeshBasicMaterial({
      color: 0xffc15d,
      toneMapped: false,
    });
    this.rocketMat.userData.disposeWithActor = true;

    this.tachometer = new Tachometer(config.vehicle);
    this.gridTone = "";


    const hemi = new THREE.HemisphereLight(
      0xa9dfff,
      0x1a1420,
      this.lowPower ? 1.75 : 2.1,
    );

    this.scene.add(hemi);

    const sun = new THREE.DirectionalLight(
      config.map.id === "neon"
        ? 0xb8d2f3
        : config.map.id === "coast"
          ? 0xffefd1
          : 0xffba87,
      config.map.id === "neon" ? 1.4 : 2.5,
    );

    sun.position.set(-60, 90, 35);

    sun.castShadow = false;

    if (!this.lowPower) {
      sun.shadow.mapSize.set(1024, 1024);

      sun.shadow.camera.left = -140;

      sun.shadow.camera.right = 140;

      sun.shadow.camera.top = 140;

      sun.shadow.camera.bottom = -140;
    }

    this.scene.add(sun);

    this.scene.add(new THREE.AmbientLight(0x273149, 1.1));
    if(buildTurn && !await buildTurn())return;
    this.player = this.makeActor(config.vehicle, config.color, false, "YOU");
    if(buildTurn && !await buildTurn())return;
    this.getaway = config.mode.id === "escape" ? new this.Getaway(this.world,config.difficulty,this.callbacks.bankReady?.()) : null;
    this.getaway?.crew.prepareVehicle(config.vehicle,config.color,!this.lowPower);
    const startGate = this.getaway?.departureGate ?? 0;
    const startLine = this.world.gateLines[startGate];
    this.player.mesh.position.copy(startLine.point);
    this.player.next = startGate+1;
    const competitive = ["race", "sprint"].includes(config.mode.id);
    this.player.passengerId = config.passengerId ?? null;
    if(competitive){
      const active=staging?()=>this.pendingStart===request:null;
      if(active){
        await new Promise(requestAnimationFrame);
        if(!active())return;
      }
      const grid=await startGrid(this.world,this.player.passengerId,this.renderer,active);
      if(this.pendingStart!==request){grid?.dispose();return;}
      this.startGrid=grid;
    }
    const ridingWith=this.getaway?{id:"courier",name:"Courier",color:"#42564e"}:passengerById(this.player.passengerId);
    if(buildTurn && !await buildTurn())return;
    seatBikePassenger(this.player.mesh,ridingWith);
    dressRoadBike(this.player.mesh,this.getaway?"lookout":"driver",ridingWith?.id,buildTurn);
    this.crewDare = createCrewDare(this.player.passengerId, config.mode.id);
    this.racePassenger=competitive?racePassenger(this.player.passengerId):null;
    if (this.lapGoal() > 1) paintPitBoxes(this.world);
    if (competitive) {
      this.player.mesh.position.addScaledVector(this.world.finishForward, -2.5);
    }

    this.alignActorToRoad(this.player);

    this.player.mesh.rotation.y = Math.atan2(-startLine.forward.x,-startLine.forward.z);

    this.player.lap = 0;

    this.player.health = 100;

    this.player.boost = 100;

    this.player.progress = 0;
    this.lapTimes = [];
    this.raceTiming = competitive && !config.network ? new RaceTiming(this.world, config.mode.id, config.difficulty || "medium", this.lapGoal()) : null;
    if (this.raceTiming) this.world.markSectors(this.raceTiming.gates);
    this.lastLapAt = 0;
    this.goUntil = 0;
    this.pace = config.mode.id === "time" ? new PaceLap(config.map.id, this.world.route.length, config.vehicle) : null;
    this.pace?.record(0, this.player.mesh.position, this.player.surfaceY, this.player.mesh.rotation.y);
    if (this.pace?.reference && storage.getItem("nightshift-ghost") !== "false") {
      this.ghost = paceGhost(this.pace.reference.kind);
      this.actorGroup.add(this.ghost);
    }

    this.actors.push(this.player);
    this.trafficPasses=this.world.openTraffic && !config.network?new TrafficPasses():null;

    if (competitive) {
      for (let i = 0; i < Math.min(5, config.aiCount || 5); i++) {
        if(staging){
          await new Promise(requestAnimationFrame);
          if(this.stagedGrid!==staging)return;
        }
        this.spawnAI(i, "race");
      }
    }

    this.showNextGate();

    this.camera.position
      .copy(this.player.mesh.position)
      .add(new THREE.Vector3(10, 7, 13));

    this.phase = "countdown";

    this.countdown = config.mode.id === "escape" && !config.network ? openingDuration(this) :
      config.flagDropped && !config.network && ["race","sprint"].includes(config.mode.id) ? 0 : 3.2;

    this.elapsed = 0;

    this.time = 0;

    this.pursuit = config.mode.id === "escape" ? new PursuitHeat(config.difficulty, 3) : null;
    this.heat = this.pursuit?.level ?? 1;
    this.pursuitContact = false;

    this.paused = false;

    this.finishTimer = 0;

    this.shake = 0;

    if (staging) {
      await Promise.all(this.actors.map(actor=>actor.detailReady));
      if(this.stagedGrid!==staging)return;
      await this.primeGrid(staging);
      if(this.stagedGrid!==staging)return;
      await staging.choice;
      if(this.stagedGrid!==staging)return;
      const selected=config.passengerId ?? null;
      if(this.player.passengerId!==selected){
        this.changeGridCrew(selected);
        await this.primeGrid(staging);
      }
      return;
    }
    if(!this.getaway && (competitive || !config.network)){
      if(!competitive){
        const warm=courseWarmup(this);
        while(!warm()){
          await new Promise(requestAnimationFrame);
          if(this.pendingStart!==request)return;
        }
      }
      await this.presentGrid();
      if(this.pendingStart!==request)return;
    }
    this.activateRun();
  }

  async presentGrid(){
    const request=this.pendingStart;
    await this.player.detailReady;
    if(this.pendingStart!==request)return;
    await this.player.mesh.userData.roadCast?.ready;
    if(this.pendingStart!==request)return;
    this.player.mesh.userData.roadCast?.update(0);
    this.updateCamera(0);
    this.renderScene(false);
    await waitForPicture(this.renderer,()=>this.pendingStart!==request || this.displayLost);
  }

  async primeGrid(staging) {
    await Promise.all([this.startGrid?.ready,...this.actors.map(actor=>actor.mesh.userData.roadCast?.ready)]);
    if(this.stagedGrid!==staging)return;
    this.updateCamera(0);
    this.roadLights?.update(this.player,this.world);
    const warm=courseWarmup(this);
    while(!warm(!staging.released)){
      await new Promise(requestAnimationFrame);
      if(this.stagedGrid!==staging)return;
    }
    // Keep the second graphics context on a small budget while the pub or
    // boarding camera is on screen, even after the passenger has accepted.
    if(staging.released)return;
    await warmGridGeometry(this,()=>this.stagedGrid===staging && !staging.released);
  }

  changeGridCrew(selected) {
    // The vehicles can be staged before anyone leaves the pub. If the
    // driver invites somebody else, only the affected seats need redressing.
    this.startGrid.selectStarter(selected);
    const staging=this.stagedGrid;
    const beforeRig=sceneBuildTurns(()=>this.stagedGrid!==staging);
    for(const [index,actor] of this.actors.entries()){
      const passenger=index?rivalPassenger(index-1,selected):selected;
      if(actor.passengerId===passenger)continue;
      actor.passengerId=passenger;
      seatBikePassenger(actor.mesh,passengerById(passenger));
      dressRoadBike(actor.mesh,index?rivalDrivers[index-1].toLowerCase():"driver",passenger,beforeRig);
    }
    this.crewDare=createCrewDare(selected,this.config.mode.id);
    this.racePassenger=racePassenger(selected);
  }

  activateRun() {
    this.running = true;
    this.audio.start(this.config.vehicle, this.config.mode.id === "escape");
    this.callbacks.countdown?.(this.countdown>3.2?"":this.countdown===0?"GO!":"3");
    this.callbacks.hud?.(this.hudState());
    if (this.displayLost) this.togglePause();
    else this.animationFrame=requestAnimationFrame(this.frameCallback);
  }

  stop() {
    this.stagedGrid?.choose();
    this.stagedGrid = null;
    this.pendingStart = null;
    this.running = false;
    cancelAnimationFrame(this.animationFrame);
    this.keys = {};
    this.touch = {};
    this.lookingBack=this.rearPad=false;
    this.boostPull=0;
    this.pinnedTime=0;

    this.audio.stop();
    this.pitPerformance?.close();
    this.startGrid?.dispose();this.startGrid=null;
    this.getaway?.dispose();this.getaway = null;
    if(this.world)this.gpuResources.remember(this.scene);
    this.pace = null;
    this.raceTiming = null;
    this.crewDare = null;
    this.racePassenger=null;
    this.trafficPasses=null;
    this.speedLens?.dispose();this.speedLens=null;
    this.ghost = null;
    this.skids?.dispose(); this.skids = null;
    this.roadLights?.dispose(); this.roadLights = null;

    this.projectiles.length = 0;
    this.projectileGeo?.dispose();
    this.bulletMat?.dispose();
    this.rocketMat?.dispose();

    if (this.actorGroup) {
      disposeVehicle(this.actorGroup);
      this.actorGroup = null;
    }

    if (this.effects) {
      this.effects.dispose();

      this.effects = null;
    }

    if (this.world) {
      this.world.dispose();
      this.world = null;
      this.bottles=null;
      this.scene.clear();
      this.scene.background = null;
      this.scene.environment = null;
      this.scene.fog = null;
      // Three keeps the latest render list for each scene. Returning to the
      // garage can leave the race scene idle indefinitely.
      this.renderer.renderLists.dispose();
    }
    this.actors = [];
    this.remotes.clear();
    this.player = null;
  }

  warmGrid(vehicle) {
    if(navigator.connection?.saveData)return;
    loadVehicleDetail(vehicle,true)?.catch(()=>{});
    const limit=["slow-2g","2g","3g"].includes(navigator.connection?.effectiveType)?1:5;
    for(let i=0;i<limit;i++) loadVehicleDetail(rivalVehicle(vehicle,i))?.catch(()=>{});
  }

  makeActor(spec, color, police = false, name = "DRIVER") {
    const mesh = createVehicle(spec, color, police);
    mesh.userData.presentRider=true;
    mesh.userData.presentationFPS=this.targetFPS;
    applyStreetLighting(mesh, this.world?.streetLighting);

    this.actorGroup?.add(mesh);

    const actor = {
      mesh,
      spec,
      name,
      police,
      role: police ? "police" : "racer",
      speed: 0,
      next: 1,
      lap: 0,
      progress: 0,
      health: 100,
      boost: 100,
      onRoad: true,
      remote: false,
      steerInput: 0,
      weaponHeat: 0,
    };
    if (spec.asset && !mesh.userData.asset) {
      actor.detailReady=loadVehicleDetail(spec)?.then(() => {
        if (!this.actorGroup || mesh.parent !== this.actorGroup || actor.parkedForArrest) return;
        const detail = createVehicle(spec, mesh.userData.paint.color, police);
        applyStreetLighting(detail, this.world.streetLighting);
        detail.position.copy(mesh.position); detail.quaternion.copy(mesh.quaternion);
        detail.scale.copy(mesh.scale);detail.visible = mesh.visible;
        if(mesh.userData.roadCast){
          const {driver,passenger}=mesh.userData.roadCast;
          const person=passengerById(passenger) || (passenger?{id:passenger,name:"Courier",color:"#42564e"}:null);
          seatBikePassenger(detail,person);dressRoadBike(detail,driver,passenger);
        }
        detail.userData.presentationFPS=this.targetFPS;
        detail.userData.presentRider=mesh.userData.presentRider;
        animateVehicle(detail, actor.speed, actor.boosting, this.time || 0, -actor.steerInput,
          actor.acceleration < -2, actor.drifting, 1/30);
        this.actorGroup.add(detail);
        actor.mesh = detail;
        this.alignActorToRoad(actor); this.rememberPose(detail);
        this.gpuResources.remember(mesh);
        disposeVehicle(mesh);
      }).catch(() => {});
    }
    return actor;
  }

  applyRenderScale() {
    if (!this.renderer || this.preview) return;

    const profile = QUALITY[this.qualityMode];
    const ratio = pixelRatioFor(innerWidth, innerHeight, devicePixelRatio || 1,
      this.renderScale, profile.pixels, profile.height);
    if(ratio!==this.renderer.getPixelRatio()){
      this.renderer.setPixelRatio(ratio);
      this.speedLens?.prepare();
    }
  }

  applyQuality(choice, save = true) {
    this.qualityChoice = Object.hasOwn(QUALITY, choice) ? choice : "auto";
    this.qualityMode = this.qualityChoice === "auto" ? this.automaticQuality : this.qualityChoice;
    this.lowPower = this.qualityMode === "battery";
    document.documentElement.dataset.quality=this.qualityMode;
    const profile = QUALITY[this.qualityMode];
    this.targetFPS = profile.fps;
    for(const actor of this.actors || [])actor.mesh.userData.presentationFPS=profile.fps;
    this.renderScale = profile.scale;
    this.minRenderScale = profile.min;
    this.maxRenderScale = profile.scale;
    this.qualityTimer = 0;
    this.frameCost = this.frameInterval = this.qualityRecovery = this.qualityPressure = 0;
    this.previousLongFrame = false;
    if (save) storage.setItem("nightshift-quality", this.qualityChoice);
    if (this.renderer && !this.preview) this.renderer.toneMappingExposure = this.lowPower ? 1.16 : 1.28;
    if (!this.running || this.paused) this.applyRenderScale();
    if (this.camera) {
      this.camera.far = profile.distance + (this.world?.clipPadding || 100);
      this.camera.updateProjectionMatrix();
      if (this.running && this.paused && this.world) this.renderScene();
    }
  }

  updateAdaptiveQuality(cost, dt) {
    if (this.phase !== "play" || dt <= 0) return;
    // Ignore an isolated compile or resume hitch. Repeated long frames are
    // precisely when a struggling mobile GPU needs a smaller drawing buffer.
    const late = dt > .35;
    const isolatedHitch = late && !this.previousLongFrame;
    this.previousLongFrame = late;
    if (isolatedHitch) return;
    if (late) {
      dt = .35;
      cost = Math.min(cost,350);
    }
    this.frameCost = THREE.MathUtils.lerp(this.frameCost || cost, cost, 0.06);
    this.frameInterval = THREE.MathUtils.lerp(
      this.frameInterval || dt,
      dt,
      0.04,
    );
    this.qualityTimer += dt;
    if (this.qualityTimer < 3) return;
    this.qualityTimer = 0;
    const budget = 1000 / this.targetFPS;
    const slow = this.frameCost > budget * .85 || this.frameInterval * 1000 > budget * 1.30;
    const comfortable = this.frameCost < budget * .58 && this.frameInterval * 1000 < budget * 1.12;
    this.qualityRecovery = comfortable ? this.qualityRecovery + 1 : 0;
    const previous = this.renderScale;
    if (slow) this.renderScale = Math.max(this.minRenderScale, previous - .06);
    else if (this.qualityRecovery >= 4) {
      this.renderScale = Math.min(this.maxRenderScale, previous + .035);
      this.qualityRecovery = 0;
    }
    // The next render applies the scale before drawing. Resizing here would
    // clear the frame that just reached the screen.
    this.qualityPressure = slow && this.renderScale <= this.minRenderScale ? this.qualityPressure + 1 : 0;
    if (this.qualityChoice === "auto" && this.qualityPressure >= 3 && this.qualityMode !== "battery") {
      this.automaticQuality = this.qualityMode === "quality" ? "balanced" : "battery";
      this.applyQuality("auto", false);
    }
  }

  alignActorToRoad(actor) {
    if (!actor?.mesh || !this.world) return;

    actor.surfaceY = actor.roadHeight ?? this.world.getRoadHeightAt(actor.mesh.position.x, actor.mesh.position.z, actor.surfaceY ?? 0);
    if(actor.roadBranch?.elevated && actor.mesh.userData.axleSpan) {
      const support=this.world.axleSurface(actor);
      alignVehicleToSurface(actor.mesh,support.y,support.slopeX,support.slopeZ);
    } else alignVehicleToSurface(actor.mesh,actor.surfaceY,actor.roadSlopeX,actor.roadSlopeZ);
  }

  spawnAI(i, role = "racer") {
    const base = role==="police" ? carGrid[(i+1)%carGrid.length] : rivalVehicle(this.player.spec,i);
    const spec = role==="police" ? patrolVehicle(base) : base;

    const a = this.makeActor(
      spec,
      spec.color,
      role === "police",
      role === "police" ? `POLICE ${i + 1}` : rivalDrivers[i],
    );

    let h = this.routeAngle(0);

    if (role === "police") {
      const world = this.world;
      const playerDistance = this.player.courseDistance ?? world.mainLocation(this.player).distance;
      a.patrolLane = i % 2 ? -3.3 : 3.3;
      a.disabledFor = 0;
      a.patrolSlot = i;
      a.regroupTime = 0;
      a.patrol = this.getaway.drivers.spawnPosition(this,i,playerDistance,a.patrolLane);
      if(!a.patrol){disposeVehicle(a.mesh);return false;}
      a.mesh.position.set(a.patrol.x, world.roadSurfaceY, a.patrol.z);
      a.roadHeight = world.roadSurfaceY;
    } else {
      a.passengerId = rivalPassenger(i, this.config.passengerId);
      seatBikePassenger(a.mesh,passengerById(a.passengerId));
      dressRoadBike(a.mesh,rivalDrivers[i].toLowerCase(),a.passengerId);
      a.raceLane = ((i % 3) - 1) * 3.2;

      // Leave the center lane open for the player's launch. Racers keep their
      // starting columns until the field has room to merge onto the racing line.
      a.gridLane = i % 2 ? -5.5 : 5.5;
      const row = Math.floor(i / 2);

      const distance = this.world.timingOffset - 2.5 - (row + 1) * gridRowSpacing;
      const slot = routeStateAt(this.world.sampleDistances, distance, -a.gridLane);
      advanceRoute(this.world.samples, slot, 0);
      a.mesh.position.set(slot.x, this.world.roadSurfaceY, slot.z);
      h = slot.heading;
    }

    this.alignActorToRoad(a);

    a.mesh.rotation.y = a.patrol?.heading ?? h;

    a.next = 1;

    a.role = role;

    a.skill =
      ({
        easy: 0.73,
        medium: 0.87,
        hard: 1.02,
      }[this.config.difficulty || "medium"] || 0.87) +
      i * 0.035;

    this.actors.push(a);
    return true;
  }

  routeAngle(i) {
    if (i === 0) return Math.atan2(-this.world.finishForward.x, -this.world.finishForward.z);
    const a = this.world.route[i];

    const b = this.world.route[(i + 1) % this.world.route.length];

    return Math.atan2(a.x - b.x, a.z - b.z);
  }

  readGamepad() {
    try {
      const pads = Array.from(navigator.getGamepads?.() ?? []).filter(Boolean);
      const active = pad => pad.buttons.some(button => button.pressed || button.value > .15) || pad.axes.some(axis => Math.abs(axis) > .24);
      const previous = pads.find(pad => pad.index === this.padIndex);
      const pad = previous && active(previous) ? previous : pads.find(active) ?? previous ?? pads[0];
      if (pad) this.padIndex = pad.index;
      return pad;
    } catch {
      // Some embedded players have no gamepad permission. Keyboard and touch still drive.
      return null;
    }
  }

  updatePlayer(dt, score = true) {
    const p = this.player;
    if (advanceService(this,p,dt)) {
      p.dareTravelStep = p.dareDriftStep = 0;
      animateVehicle(p.mesh,p.speed,false,this.time,0,true,false,dt);
      this.tachometer.update(p.speed,false,false,dt);
      this.audio.update(p.speed,false,this.tachometer,false);
      return;
    }
    const fromX = p.mesh.position.x, fromZ = p.mesh.position.z;

    const k = { ...this.keys };
    // Releasing a touch pedal must not cancel a held physical keyboard key.
    for(const [key,pressed] of Object.entries(this.touch)) if(pressed) k[key]=pressed;

    const pad = this.readGamepad();
    this.rearPad=!!pad?.buttons[11]?.pressed;

    let gas =
      k.KeyW ||
      k.ArrowUp ||
      (this.touch.active && this.autoAccelerate && !k.KeyS && (k.Space ? .55 : 1));

    let brake = k.KeyS || k.ArrowDown;

    let hand = k.Space;

    let boost = k.ShiftLeft || k.ShiftRight;

    let gun = k.KeyF || k.ControlLeft || k.ControlRight;

    let rocket = k.KeyR || k.KeyE;

    if (pad) {
      gas ||= pad.buttons[7]?.value || pad.buttons[0]?.pressed;

      brake ||= pad.buttons[6]?.value || pad.buttons[1]?.pressed;

      hand ||= pad.buttons[2]?.pressed;

      boost ||= pad.buttons[5]?.pressed;

      gun ||= pad.buttons[4]?.pressed;

      rocket ||= pad.buttons[3]?.pressed;
    }

    const bike = p.spec.kind === "bike", monster = p.spec.kind === "monster";
    const axis = pad && Math.abs(pad.axes[0] || 0) > .18
      ? (pad.axes[0] - Math.sign(pad.axes[0]) * .18) / .82 : 0;
    const keyboardSteer = (k.KeyD || k.ArrowRight ? 1 : 0) - (k.KeyA || k.ArrowLeft ? 1 : 0);
    const padSteer = Number(!!pad?.buttons[15]?.pressed) - Number(!!pad?.buttons[14]?.pressed);
    p.heading = p.mesh.rotation.y;
    const slide=Math.max(0,(p.fallUntil??0)-this.time);
    const steering=keyboardSteer || padSteer || axis || this.touch.steerAxis || 0;
    driveStep(p, { gas:slide>.42?0:gas, brake, steer:slide>.42?0:steering, hand, boost:!slide && boost }, p.spec, dt);
    p.mesh.userData.fallLeft=slide;
    p.heading+=(p.impactSpin||0)*dt;
    p.impactSpin=(p.impactSpin||0)*Math.exp(-3.8*dt);
    const steer = p.steerInput, drifting = p.drifting;
    boost = p.boosting;
    p.mesh.rotation.y = p.heading;
    p.mesh.position.x += p.velocityX * dt;
    p.mesh.position.z += p.velocityZ * dt;
    Object.assign(p.mesh.userData, { acceleration: p.acceleration, yawRate: p.yawRate, slip: p.slip, handbrake: !!hand });

    p.onRoad = this.world.constrainToRoad(p);

    if (!p.onRoad && !p.spec.offroadImmune) {
      const penalty = monster
        ? 0.975
        : bike && p.spec.profile === "dirt"
          ? 0.965
          : 0.93;

      p.speed *= Math.pow(penalty, dt * 18);
    }

    this.alignActorToRoad(p);
    scoreDrift(p,fromX,fromZ,dt);
    p.pickupNotice=Math.max(0,(p.pickupNotice||0)-dt);
    p.passNotice=Math.max(0,(p.passNotice||0)-dt);
    this.skids?.sample(p, this.world, drifting || (brake && p.speed > 22) || (p.onGravel && Math.abs(p.speed) > 1.6));

    const previousGear=this.tachometer.gear;
    this.effects?.nitroWake?.sample(p,dt,this.reducedMotion);
    this.tachometer.update(p.speed,gas,boost,dt);
    p.mesh.userData.nitroPressure=p.nitroPressure;
    p.mesh.userData.shifted=this.tachometer.gear>previousGear && (gas>.65 || boost);
    p.mesh.userData.onGravel=p.onGravel || !p.onRoad;
    animateVehicle(
      p.mesh,
      p.speed,
      boost,
      this.time,
      -steer,
      brake,
      drifting,
      dt,
    );

    this.handleWeapons(p, gun, rocket, dt);

    this.audio.update(p.speed, boost, this.tachometer, drifting, p.onGravel || !p.onRoad, p.slip, this.audio.enabled ? this.world.tunnelCover(p) : 0,p.nitroPressure);

    this.fxTimer -= dt;

    const loose = (!p.onRoad || p.onGravel) && Math.abs(p.speed) > 7;
    const sliding = drifting || (brake && p.speed > 22);
    if (this.fxTimer <= 0 && (boost || sliding || loose)) {
      this.fxTimer = this.reducedMotion ? .16 : (loose ? .075 : .055);
      if (sliding || loose) this.effects?.tireSpray(p, this.world.map.id, loose, this.reducedMotion);
      if (boost) this.effects?.exhaust(p, this.reducedMotion);
    }

    if (score) this.checkProgress(p, fromX, fromZ, dt);

  }

  handleWeapons(p, gun, rocket, dt) {
    if (!p.spec.armed) return;

    p.weaponHeat = Math.max(0, (p.weaponHeat || 0) - dt);

    if (rocket && p.weaponHeat <= 0) {
      this.fireProjectile(p, "rocket");
      p.weaponHeat = 1.25;
      return;
    }

    if (gun && p.weaponHeat <= 0) {
      this.fireProjectile(p, "bullet");
      p.weaponHeat = 0.13;
    }
  }

  fireProjectile(actor, type) {
    const dir = new THREE.Vector3(
      -Math.sin(actor.mesh.rotation.y),
      0,
      -Math.cos(actor.mesh.rotation.y),
    );
    if (actor.roadBranch) {
      const road = actor.roadBranch;
      const {index} = nearestPointOnPath(actor.mesh.position, road.points, false);
      const a = road.points[index], b = road.points[index + 1];
      const dx = b.x - a.x, dz = b.z - a.z;
      const rise = road.heightProfile[index + 1] - road.heightProfile[index];
      dir.y = rise * (dx * dir.x + dz * dir.z) / (dx * dx + dz * dz || 1);
      dir.normalize();
    }
    const start = actor.mesh.position.clone();
    start.y = (actor.surfaceY ?? start.y) + (type === "rocket" ? 1.35 : .9);
    start.addScaledVector(dir, type === "rocket" ? 3.4 : 2.8);

    const shot = new THREE.Mesh(
      this.projectileGeo,
      type === "rocket" ? this.rocketMat : this.bulletMat,
    );
    shot.position.copy(start);
    shot.scale.setScalar(type === "rocket" ? 1.9 : 0.8);
    shot.userData.disposeWithActor = true;
    this.actorGroup?.add(shot);

    this.projectiles.push({
      mesh: shot,
      owner: actor,
      dir,
      type,
      speed: type === "rocket" ? 82 : 138,
      ttl: type === "rocket" ? 2.2 : 0.9,
      radius: type === "rocket" ? 5.6 : 1.7,
      damage: type === "rocket" ? 55 : 12,
    });

    this.audio.blip(
      type === "rocket" ? 74 : 220,
      type === "rocket" ? 0.18 : 0.045,
    );
  }

  updateProjectiles(dt) {
    for (let i = this.projectiles.length - 1; i >= 0; i--) {
      const projectile = this.projectiles[i];

      projectile.ttl -= dt;
      projectile.mesh.position.addScaledVector(
        projectile.dir,
        projectile.speed * dt,
      );

      const hit =
        projectile.ttl <= 0 ||
        this.hitProjectileActor(projectile) ||
        this.hitProjectileObstacle(projectile) ||
        this.world.distanceToRoad(projectile.mesh.position) > 62;

      if (hit) {
        this.effects?.emit(
          projectile.mesh.position,
          projectile.type === "rocket" ? 0xffb45b : 0x9eefff,
          projectile.type === "rocket" ? 16 : 4,
          projectile.type === "rocket" ? 7 : 2,
        );

        projectile.mesh.removeFromParent();
        this.projectiles.splice(i, 1);
      }
    }
  }

  hitProjectileActor(projectile) {
    for (const actor of this.actors) {
      if (actor === projectile.owner || actor.remote || actor.disabledFor > 0) continue;

      const bodyHeight = (actor.surfaceY ?? actor.mesh.position.y) + 1;
      if (Math.abs(projectile.mesh.position.y - bodyHeight) > 1.65) continue;
      const limit = (actor.mesh.userData.radius || 2) + projectile.radius;

      if (actor.mesh.position.distanceTo(projectile.mesh.position) < limit) {
        actor.health = Math.max(0, actor.health - projectile.damage);
        if (actor.role === "police" && actor.health === 0) actor.disabledFor = 6;
        actor.speed *= projectile.type === "rocket" ? -0.18 : 0.55;

        const away = actor.mesh.position.clone().sub(projectile.mesh.position);
        if (away.lengthSq() < 0.01) away.set(1, 0, 0);
        actor.mesh.position.addScaledVector(
          away.normalize(),
          projectile.type === "rocket" ? 5.2 : 1.4,
        );

        if (actor === this.player) {
          this.shake = projectile.type === "rocket" ? 1.6 : 0.55;
        }

        return true;
      }
    }

    return false;
  }

  hitProjectileObstacle(projectile) {
    for (const obstacle of this.world.destructibles || []) {
      if (!obstacle.userData.alive) continue;

      const limit = (obstacle.userData.radius || 2.4) + projectile.radius;

      const height = projectile.mesh.position.y;
      if (height < obstacle.position.y - .35 || height > obstacle.userData.topY + .35) continue;
      if (Math.hypot(obstacle.position.x - projectile.mesh.position.x, obstacle.position.z - projectile.mesh.position.z) < limit) {
        this.world.destroyDestructible(obstacle, projectile.damage);
        return true;
      }
    }

    return false;
  }

  updateRacer(a, dt, score = true) {
    if (advanceService(this,a,dt)) {
      animateVehicle(a.mesh,a.speed,false,this.time,0,true,false,dt);
      return;
    }
    const world = this.world, position = a.mesh.position, samples = world.samples;
    const fromX = position.x, fromZ = position.z;
    if (a.finishedAt != null && this.elapsed - a.finishedAt > 2.5) {
      a.mesh.visible = false;
      return;
    }
    const stride = samples.length / world.route.length;
    const end = (a.next || world.route.length) * stride;
    const last = a.next === 0 ? end + world.finishSamples : end;
    let nearest = end, distance = Infinity;
    for (let index = end - stride; index <= last; index++) {
      const d = position.distanceToSquared(samples[index % samples.length]);
      if (d < distance) { distance = d; nearest = index; }
    }
    let look = nearest, length = 0;
    const lookAhead = Math.max(12, Math.abs(a.speed) * .65);
    while (length < lookAhead) {
      const i = look % samples.length;
      const next = (i + 1) % samples.length;
      length += samples[i].distanceTo(samples[next]);
      look++;
    }
    const target = samples[look % samples.length];
    const ahead = samples[(look + 1) % samples.length];
    const forward = ahead.clone().sub(target).normalize();
    const merge = clamp((this.elapsed - 4) / 3, 0, 1);
    const lane = THREE.MathUtils.lerp(a.gridLane, a.raceLane, merge * merge * (3 - 2 * merge));
    const x = target.x + forward.z * lane;
    const z = target.z - forward.x * lane;
    const desired = Math.atan2(position.x - x, position.z - z);
    const error = angleDelta(a.mesh.rotation.y, desired);
    const cruise = (a.spec.maxSpeed || 260) / 5.7 * a.skill * .85;
    const corner = clamp(1 - Math.abs(error) * .75, .35, 1);
    const targetSpeed = a.finishedAt == null ? cruise * corner : 12;
    a.heading = a.mesh.rotation.y;
    driveStep(a, {
      gas: a.speed < targetSpeed ? 1 : 0,
      brake: a.speed > targetSpeed + 2 ? .65 : 0,
      steer: clamp(-error * 2.5, -1, 1),
    }, a.spec, dt);
    a.heading+=(a.impactSpin||0)*dt;
    a.impactSpin=(a.impactSpin||0)*Math.exp(-3.8*dt);
    a.mesh.rotation.y = a.heading;
    position.x += a.velocityX * dt;
    position.z += a.velocityZ * dt;
    a.onRoad = world.constrainToRoad(a);
    if (!a.onRoad && !a.spec.offroadImmune) a.speed *= Math.pow(.93, dt * 18);
    this.alignActorToRoad(a);
    if (score) this.scoreRacer(a, fromX, fromZ, dt);
    Object.assign(a.mesh.userData,{yawRate:a.yawRate,acceleration:a.acceleration,onGravel:a.onGravel || !a.onRoad});
    this.animateOpponent(a,-a.steerInput,a.acceleration < -2,dt);
  }

  animateOpponent(actor,steer,braking,dt) {
    const distance=actor.mesh.position.distanceToSquared(this.player.mesh.position);
    const poseDt=(actor.poseDebt || 0)+dt;
    // Physics still run every tick. Beyond the near field a silhouette needs
    // fewer pose samples; accumulating time preserves wheel travel.
    if(distance>(this.lowPower?58:92)**2 && poseDt<.10){actor.poseDebt=poseDt;return;}
    actor.poseDebt=0;
    animateVehicle(actor.mesh,actor.speed,false,this.time,steer,braking,false,poseDt);
    const loose=actor.onGravel || !actor.onRoad;
    if(loose && actor.speed>8 && distance<(this.lowPower?26:46)**2 && this.time>=(actor.sprayAt || 0)){
      this.effects?.tireSpray(actor,this.world.map.id,true,this.reducedMotion);
      actor.sprayAt=this.time+((this.lowPower || this.reducedMotion) ? .30 : .16);
    }
  }

  scoreRacer(a, fromX, fromZ, dt) {
    const world = this.world, position = a.mesh.position;
    if (a.finishedAt == null) {
      const crossing = world.timingFraction(a.next, fromX, fromZ, position);
      if (crossing !== null) {
        if (a.next === 0) {
          a.lap++;
          if (a.lap >= this.lapGoal()) {
            a.finishedAt = Math.max(0, this.elapsed - (1 - crossing) * dt);
            if (this.config.network) this.finish(a.name + " WINS");
          } else beginService(this,a);
        }
        a.next = (a.next + 1) % world.route.length;
      }
    }
  }

  updateAI(a, dt, score = true) {
    if (a.role !== "police") { this.updateRacer(a, dt, score); return; }
    const player=this.player,previousSpeed=a.speed;
    if (a.disabledFor > 0) {
      a.disabledFor = Math.max(0, a.disabledFor - dt);
      if (a.disabledFor === 0) a.health = 100;
    }
    if(a.parkedForArrest){
      this.animateOpponent(a,0,true,dt);return;
    }
    const steer=this.getaway.drivers.move(this,a,dt);
    this.alignActorToRoad(a);
    if (a.disabledFor <= 0 && bodyContact(player.mesh, a.mesh, a.mesh.userData.footprint, .025)) {
      this.pursuitContact = true;
      // A moving driver can pull clear after a sideswipe. At a standstill the unit holds contact.
      if (a.regroupTime <= 0 && player.speed > 7) {
        a.regroupTime = 3;
        a.regroupAhead = a.pursuitGap < -.25;
        a.thinkIn = 0;
        if(!a.regroupAhead)a.speed *= .65;
      }
    }
    this.animateOpponent(a,steer,a.speed < previousSpeed,dt);
  }

  updateRemote(a, dt) {
    if (!a.target) {
      return;
    }

    const blend=-Math.expm1(-dt*12);
    a.mesh.position.lerp(a.target.position, blend);
    a.mesh.rotation.y += angleDelta(a.mesh.rotation.y,a.target.rotation)*blend;
    a.speed = a.target.speed;
    if (a.target.surface !== undefined) {
      const road = this.world.shortcutRoads[a.target.surface - 1] ?? null;
      const center = road ? nearestPointOnPath(a.mesh.position, road.points, false) : null;
      this.world.alignRoadSurface(a, road, center);
    } else {
      // Older clients send no surface ID. Infer the support from the last
      // known deck so they stay below an overpass or inside its upper rail.
      const support = this.world.roadSupportAt(a.mesh.position, a.surfaceY, a.roadBranch);
      this.world.alignRoadSurface(a, support?.road ?? null, support?.center);
    }
    this.alignActorToRoad(a);

    animateVehicle(
      a.mesh,
      a.target.speed || 0,
      false,
      this.time,
      0,
      false,
      false,
      dt,
    );
  }

  collisions(p) {
    if (p.pit) return false;
    let hit = false;
    const resolve = (mesh, other, contact, movable) => {
      if (!contact) return;
      const {nx, nz, depth} = contact;
      const share = movable ? contactMass(other) / (contactMass(p) + contactMass(other)) : 1;
      p.mesh.position.x += nx * depth * share;
      p.mesh.position.z += nz * depth * share;
      if (movable) {
        mesh.position.x -= nx * depth * (1 - share);
        mesh.position.z -= nz * depth * (1 - share);
        other.onRoad = this.world.constrainToRoad(other);
        this.alignActorToRoad(other);
      }
      const vx = other?.velocityX ?? -(other?.speed || 0) * Math.sin(mesh.rotation.y);
      const vz = other?.velocityZ ?? -(other?.speed || 0) * Math.cos(mesh.rotation.y);
      const relativeX=(p.velocityX||0)-vx,relativeZ=(p.velocityZ||0)-vz;
      const closing=-(relativeX*nx+relativeZ*nz);
      if (closing > 0) {
        const impulse = closing * 1.025;
        const momentumShare=movable || !other ? share : (other.police ? .66 : .55);
        changeVelocity(p,nx,nz,impulse*momentumShare);
        if (movable) changeVelocity(other, -nx, -nz, impulse * (1 - share));
        if(closing>2 && other){
          const spin=impactYaw(p.mesh,contact,relativeX,relativeZ,closing,impulse);
          const otherSpin=impactYaw(mesh,contact,relativeX,relativeZ,closing,-impulse);
          p.impactSpin=clamp((p.impactSpin||0)+spin*momentumShare,-3,3);
          if(movable)other.impactSpin=clamp((other.impactSpin||0)+otherSpin*(1-share),-3,3);
          else if(!other.police){
            other.impactVX=clamp((other.impactVX||0)-nx*impulse*.32,-7,7);
            other.impactVZ=clamp((other.impactVZ||0)-nz*impulse*.32,-7,7);
            other.impactSpin=clamp((other.impactSpin||0)+otherSpin*.48,-2,2);
          }else{
            other.mesh.rotation.y+=otherSpin*.065;
            other.speed*=.83;
          }
        }
      }
      hit = true;
      if (p !== this.player || closing < 1.2 || this.time < (p.nextCollisionEffect || 0)) return;
      p.nextCollisionEffect = this.time + .22;
      p.health = Math.max(this.getaway?1:0, p.health - Math.min(4, closing * .12));
      if(closing>5)p.recoverUntil=this.time+1.8;
      if(other && p.spec.kind==="bike" && closing>7 && this.time>(p.fallUntil||0)+.45){
        p.fallUntil=this.time+1.4;
        p.mesh.userData.fallSide=Math.sign(nx*Math.cos(p.heading)-nz*Math.sin(p.heading))||1;
        p.speed*=.50;p.velocityX*=.50;p.velocityZ*=.50;
      }
      this.shake = Math.min(.8, closing * .055);
      this.effects?.emit(new THREE.Vector3(contact.x, p.mesh.position.y + .5, contact.z), 0xffb45b, 5, 4);
      this.audio.blip(94, .12);
    };
    for (let i = this.actors.indexOf(p) + 1; i < this.actors.length; i++) {
      const a = this.actors[i];
      if (a.remote || a.pit || a.finishedAt != null) continue;
      const contact = bodyContact(p.mesh, a.mesh);
      if (!contact) continue;
      if (a.police && !(a.regroupAhead && a.regroupTime>0) && Math.abs(p.speed) < 1 && Math.abs(a.speed) < 4) {
        a.speed = 0;
        continue;
      }
      resolve(a.mesh, a, contact, !a.police);
    }
    for (const traffic of this.world.traffic) {
      resolve(traffic.mesh, traffic, bodyContact(p.mesh, traffic.mesh), false);
    }
    for (const obstacle of this.world.destructibles || []) {
      if (!obstacle.userData.alive) continue;
      for (const shape of obstacle.userData.footprints) {
        const contact = bodyContact(p.mesh, obstacle, shape);
        if (!contact) continue;
        if (p.spec.canSmash || p.spec.kind === "monster") {
          if (p === this.player) this.crewDare?.bump();
          this.world.destroyDestructible(obstacle, Math.abs(p.speed));
          p.speed *= .92;
          this.effects?.emit(obstacle.position, 0xffb45b, 12, 6);
          this.audio.blip(62, .14);
          break;
        }
        resolve(obstacle, null, contact, false);
      }
    }
    return hit;
  }

  checkProgress(p, fromX = p.mesh.position.x, fromZ = p.mesh.position.z, dt = 0) {
    const refill=this.bottles?.collect(p,fromX,fromZ);
    if(refill!=null){
      p.lastRefill=refill;p.pickupNotice=1.7;if(refill>0)p.boostEmpty=false;
      this.audio.blip(620,.13);
    }
    const world = this.world;
    const pos = p.mesh.position;
    const near = (point, radius) => Math.hypot(pos.x - point.x, pos.z - point.z) < radius;
    let crossing = world.timingFraction(p.next, fromX, fromZ, pos);
    let hit = crossing !== null ? p.next : -1;
    // A legal shortcut substitutes its own ordered gates between the two junctions.
    if (!p.cut) {
      for (const road of world.shortcutRoads) {
        const entry = world.authorSegmentToRouteIndex(road.from);
        if (p.next !== (entry + 1) % world.route.length) continue;
        if (world.timingFraction(3, fromX, fromZ, pos, road) !== null) { world.markCrossed(3,road); p.cut = { road, gate: 4 }; break; }
      }
    }
    if (p.cut) {
      const { road, gate } = p.cut;
      const target = road.points[gate];
      const finalGate = gate === road.points.length - 1;
      // Inside and outside lanes join the circuit on different sides of the arch.
      const branchCrossing = world.timingFraction(gate, fromX, fromZ, pos, road);
      const merged = finalGate && branchCrossing === null && world.hasMergedFromShortcut(road,p,fromX,fromZ);
      if ((branchCrossing !== null || merged) && gate === shortcutMarkerIndex(road,gate)) {
        world.markCrossed(gate,road);
        if (!finalGate) this.crewDare?.gate();
      }
      // Only every third route sample carries an arch. A driver may round an
      // unmarked control point on an inside line as the two roads converge.
      const unmarked = gate !== shortcutMarkerIndex(road, gate) && (fromX !== pos.x || fromZ !== pos.z);
      if (branchCrossing !== null || merged || (unmarked && near(target, 10))) {
        if (finalGate) {
          hit = world.authorSegmentToRouteIndex(road.to);
          crossing = branchCrossing;
          p.cut = null;
        } else {
          p.cut.gate++;
        }
      } else if (hit >= 0 || !near(target, Math.max(65, road.points[gate - 1].distanceTo(target) + 16))) {
        p.cut = null;
      }
      if (p.cut) {
        world.setNextMarker(world.authorSegmentToRouteIndex(road.to), road.label, road, p.cut.gate);
        return;
      }
      this.showNextGate();
    }
    if (hit >= 0) {
      if (hit === p.next && crossing !== null) world.markCrossed(hit);
      this.crewDare?.gate();
      const stamp = Math.max(0, this.elapsed - (1 - (crossing ?? 1)) * dt);
      this.pace?.gate(hit, stamp);
      this.raceTiming?.gate(hit, stamp);
      p.next = (hit + 1) % this.world.route.length;

      if (hit === 0) {
        p.lap++;

        if (this.config.mode.id !== "cruise") {
          this.lapTimes.push(stamp - this.lastLapAt);
          this.lastLapAt = stamp;
          if (p.lap >= this.lapGoal()) p.finishedAt = stamp;
          else beginService(this,p);
        }
        if (this.config.mode.id === "time") this.finish("TIME RECORDED");
        if (this.getaway) {
          this.elapsed=stamp;
          this.phase="extraction";
          p.progress = p.lap * world.route.length;
          this.getaway.beginPickup(this);
          return;
        }
      }

      p.progress = p.lap * this.world.route.length + p.next;

      this.showNextGate();
    }
    this.updateShortcutGuide();
  }

  dressRemoteCrew(actor,passengerId){
    const competitive=this.config.mode.id==="race" || this.config.mode.id==="sprint";
    const person=this.getaway?{id:"courier",name:"Courier",color:"#42564e"}:competitive?passengerById(passengerId):null;
    actor.passengerId=person?.id??null;
    seatBikePassenger(actor.mesh,person);
    dressRoadBike(actor.mesh,this.getaway?"lookout":"driver",actor.passengerId);
  }

  remotePosition(id, data) {
    if(!this.running || !this.world || !data || ![data.x,data.z,data.rotation,data.speed].every(Number.isFinite)) return;
    let a = this.remotes.get(id);

    if (!a) {
      const spec = vehicles.find((v) => v.name === data.vehicle) || vehicles[0];

      a = this.makeActor(spec, data.color || "#ffffff", false, "LAN DRIVER");

      this.dressRemoteCrew(a,data.passengerId);
      a.remote = true;

      this.remotes.set(id, a);

      this.actors.push(a);
    }

    if (Number.isInteger(data.next) && data.next >= 0 && data.next < this.world.route.length) a.next = data.next;
    if (Number.isInteger(data.lap) && data.lap >= 0 && data.lap <= this.lapGoal()) a.lap = data.lap;
    a.target = {
      position: new THREE.Vector3(data.x, a.mesh.position.y, data.z),
      surface: Number.isInteger(data.surface) && data.surface >= 0 && data.surface <= this.world.shortcutRoads.length ? data.surface : undefined,
      rotation: data.rotation,
      speed: data.speed,
    };
  }

  addRemotePlayer(player) {
    if (player.id === this.config.network?.id || this.remotes.has(player.id)) {
      return;
    }

    const spec = vehicles.find((v) => v.name === player.vehicle) || vehicles[0];

    const a = this.makeActor(spec, player.color, false, player.name);
    this.dressRemoteCrew(a,player.passengerId);

    a.remote = true;

    a.mesh.position.copy(this.world.route[0]);

    a.mesh.position.add(new THREE.Vector3(4 + this.remotes.size * 3, 0, 0));

    this.alignActorToRoad(a);

    this.remotes.set(player.id, a);

    this.actors.push(a);
  }

  setRemotePlayers(players) {
    if(!this.running || !this.world) return;
    const ids=new Set(players.map(p=>p.id));
    for(const [id,actor] of this.remotes) if(!ids.has(id)) {
      this.remotes.delete(id);this.actors=this.actors.filter(a=>a!==actor);
      this.gpuResources.remember(actor.mesh);
      disposeVehicle(actor.mesh);
    }
    players.forEach((p) => this.addRemotePlayer(p));
  }

  skipGetawayScene() {
    if(!this.getaway || this.paused)return;
    if(this.phase==="countdown" && this.countdown>3.2){this.countdown=3.2;this.getaway.departure(this);}
    else if(this.phase==="extraction")this.finish("ESCAPED THE HEAT");
    else if(this.phase==="arrest" || this.phase==="downed")this.finish(this.phase==="arrest"?"BUSTED":"WASTED");
  }

  finish(title) {
    if (this.phase === "finished") {
      return;
    }

    this.phase = "finished";

    this.finishTimer = 3;

    const stamp = this.player.finishedAt ?? this.elapsed;
    let trial;
    if (this.pace && this.player.finishedAt != null) {
      const p = this.player;
      trial = this.pace.finish(stamp, p.mesh.position, p.surfaceY, p.mesh.rotation.y);
      if (trial.improved) title = "NEW PERSONAL BEST";
    }

    this.config.network?.send({
      type: "event",
      event: {
        type: "finish",
        title,
        time: stamp,
        mode: this.config.mode.id,
      },
    });

    const classified = !this.config.network && ["race", "sprint"].includes(this.config.mode.id) && this.player.finishedAt != null;
    const race = classified ? this.raceTiming?.finish() : null;
    this.callbacks.result?.({
      title,
      time: stamp,
      dare: this.crewDare?.result(),
      race,
      laps: [...this.lapTimes],
      standings: classified ? this.standings().map(({ actor }) => ({
        name: actor.name, me: actor === this.player, passengerId: actor.passengerId, time: actor.finishedAt ?? null,
        lap: Math.min(this.lapGoal(), actor.lap + 1)
      })) : null,
      mode: this.config.mode.title,
      pursuit: this.pursuit && { peak: this.pursuit.peak, breakaways: this.pursuit.breakaways, health: Math.round(this.player.health), passes:this.trafficPasses?.count || 0, cleared:this.getaway.blocksCleared, barriers:this.getaway.blocks.length },
      best: race?.best ?? trial?.best,
      delta: race?.delta ?? trial?.delta,
    });
  }

  remoteFinish(event, sender) {
    if (!this.running || !this.world || this.phase === "finished") {
      return;
    }

    this.phase = "finished";

    this.finishTimer = 3;

    const name = this.config.network?.players?.find((p) => p.id === sender)?.name || "CREW DRIVER";
    const place = event.title === "FIRST PLACE";
    const title = place ? name + " WINS" : this.config.mode.id === "time" ? name + " FINISHED" : event.title;
    this.callbacks.result?.({
      title: title || "RACE COMPLETE",
      time: event.time ?? this.elapsed,
      dare: this.crewDare?.result(),
      mode: this.config.mode.title,
    });
  }

  updatePoliceHeat(dt = 0) {
    if (!this.pursuit) return;
    const units = this.actors.filter(actor => actor.role === "police");
    const player=this.player;
    const separated=units.length>0 && !this.pursuitContact && units.every(unit=>{
      if(unit.disabledFor>0)return true;
      if(Math.abs(unit.pursuitGap)>breakawayDistance)return true;
      if(!player.roadBranch || player.roadBranch===unit.roadBranch)return false;
      return player.mesh.position.distanceToSquared(unit.mesh.position)>55*55 ||
        Math.abs(player.surfaceY-unit.surfaceY)>3.5;
    });
    this.pursuit.update(dt, separated && !this.getaway?.airContact, this.player.health);
    this.heat = this.pursuit.level;
    if (units.length > this.heat) {
      // The abandoned unit is already well behind the driver when dispatch recalls it.
      const available=units.filter(unit=>!unit.parkedForArrest);
      if(!available.length)return;
      const leaving = available.reduce((back, unit) => Math.abs(unit.pursuitGap) > Math.abs(back.pursuitGap) ? unit : back);
      this.actors.splice(this.actors.indexOf(leaving), 1);
      this.gpuResources.remember(leaving.mesh);
      disposeVehicle(leaving.mesh);
    } else {
      for (let slot = 0, count = units.length; count < this.heat; slot++) {
        if (units.some(unit => unit.patrolSlot === slot)) continue;
        if(!this.spawnAI(slot, "police"))break;
        count++;
      }
    }
  }

  returnToCheckpoint() {
    if (!this.paused || this.phase !== "play") return;
    const p = this.player;
    if (p.pit) { this.togglePause(); return; }
    this.crewDare?.settle("missed");
    this.racePassenger?.reset();
    this.trafficPasses?.pending.clear();p.passNotice=0;
    const previous = mod(p.next - 1, this.world.route.length);
    p.cut = null;
    p.roadBranch = null;
    p.roadSlopeX = p.roadSlopeZ = 0;
    p.guidedFork = null;
    p.roadHeight = this.world.roadSurfaceY;
    p.mesh.position.copy(this.world.gatePosition(previous));
    p.mesh.rotation.y = this.routeAngle(previous);
    p.surfaceY = this.world.roadSurfaceY;
    p.speed = p.velocityX = p.velocityZ = p.steerInput = p.slip = 0;
    p.driftMetres=p.driftNotice=p.pickupNotice=0;
    this.alignActorToRoad(p);
    this.rememberPose(p.mesh);
    p.courseDistance = this.world.mainLocation(p).distance;
    this.pace?.record(this.elapsed, p.mesh.position, p.surfaceY, p.mesh.rotation.y, {force: true, jump: true});
    this.cameraReady = false;
    this.showNextGate();
    this.togglePause();
  }

  togglePause() {
    if (this.phase === "finished" || (this.displayLost && this.paused)) {
      return;
    }

    this.paused = !this.paused;
    cancelAnimationFrame(this.animationFrame);
    this.lastFrameTime = 0;
    this.lastSimulationTime = 0;
    this.clock.accumulator = 0;
    this.keys = {};
    this.touch = { active: matchMedia("(pointer: coarse)").matches };
    this.audio.setMuted(this.paused);
    // A gate can be crossed between the last 10 Hz HUD refresh and this input.
    // Freeze the exact race state the recovery button will restore.
    if(this.running && this.player && this.world)this.callbacks.hud?.(this.hudState());

    this.callbacks.pause?.(this.paused);
    if (!this.paused && this.running) this.animationFrame = requestAnimationFrame(this.frameCallback);
  }

  warmGetawayRoad(crew) {
    if(crew.roadWarm)return;
    crew.warmRoad??=courseWarmup(this);
    crew.roadWarm=crew.warmRoad(true);
    if(crew.roadWarm)crew.warmRoad=null;
  }

  renderScene(covered = this.callbacks.covered?.(this)) {
    if(this.displayLost)return;
    if(this.getaway?.crew.recordedBank && getawayBeat(this)==="bank"){
      const crew=this.getaway.crew;
      if(!crew.curb.readyShaders || crew.curb.warmCar!==(crew.hero||this.player.mesh))crew.curb.warm(this,crew);
      else if(!crew.roadWarm)this.warmGetawayRoad(crew);
      else if(!crew.waitingVehicle && !crew.curb.pictureReady && !crew.curb.pendingPicture)crew.preparePicture(this);
      return;
    }
    if(covered)return;
    // Resizing clears WebGL's drawing buffer. Paint the road in the same frame.
    this.applyRenderScale();
    if(this.getaway && getawayBeat(this)==="bank"){
      const crew=this.getaway.crew;
      if(crew.bankLoading && !crew.bank || crew.bank && !crew.bank.openingReady(this,crew)){
        // Start the approaching curb's programs while the opening photograph
        // is on screen. Its masks, doors and vehicle share the bank's context.
        if(!crew.curb.readyShaders)crew.curb.warm(this,crew);
        crew.bankShot=null;return;
      }
      crew.bankShot=crew.bank?.render(this,crew,Math.max(0,openingDuration(this)-this.countdown));
      if(crew.bankShot){
        const age=openingDuration(this)-this.countdown;
        // The bank, curb and road share one GPU. Give just one upcoming
        // set an upload turn after the visible bank frame has been submitted.
        if((this.actualFrameDelta||0)<.056 || age-(crew.lastBankWarm||0)>.25){
          crew.lastBankWarm=age;
          const roadTurn=age>.34 && !crew.roadWarm && (crew.curb.readyShaders || crew.nextWarmRoad);
          if(roadTurn)this.warmGetawayRoad(crew);
          else if(!crew.curb.readyShaders)crew.curb.warm(this,crew);
          crew.nextWarmRoad=!roadTurn;
        }
        return;
      }
    }
    if (this.getaway?.crew.curb.render(this,this.getaway.crew)) {
      if(this.phase==="countdown")this.warmGetawayRoad(this.getaway.crew);
      return;
    }
    if (this.player && this.world) {
      const { x, z } = this.player.mesh.position;
      this.world.guidanceFocus.set(x, z);
      this.roadLights?.update(this.player, this.world);
    }
    this.renderer.render(this.scene, this.camera);
    if(this.phase==="play" && !this.lookingBack && !this.reducedMotion && !this.player.pit){
      this.speedLens?.render(this.player,this.camera);
    }
  }

  eachMovingMesh(callback) {
    for (const actor of this.actors) callback(actor.mesh);
    for (const actor of this.world?.traffic || []) callback(actor.mesh);
  }

  rememberPose(mesh) {
    let pose = mesh.userData.presentation;
    if (!pose) pose = mesh.userData.presentation = {
      previous: mesh.position.clone(), rotation: mesh.quaternion.clone(),
      saved: mesh.position.clone(), savedRotation: mesh.quaternion.clone(),
    };
    pose.previous.copy(mesh.position); pose.rotation.copy(mesh.quaternion);
  }

  frame(timestamp = performance.now()) {
    if (!this.running || this.paused || document.hidden) return;
    this.animationFrame = requestAnimationFrame(this.frameCallback);
    const getawayFilm=this.getaway && (this.phase==="arrest" || this.phase==="extraction" || this.phase==="countdown" && this.countdown>3.2);
    const frameRate=getawayFilm && this.qualityMode!=="quality"?Math.min(this.targetFPS,30):this.targetFPS;
    const interval = 1000 / frameRate;
    const deadline = presentationDeadline(this.lastFrameTime, timestamp, interval);
    if (deadline === null) return;
    const dt = this.lastSimulationTime ? (timestamp - this.lastSimulationTime) / 1000 : 1 / this.targetFPS;
    // Background/focus changes pause explicitly. A slow shader compilation
    // drops excess catch-up through FixedClock instead of trapping the player
    // in repeated automatic pauses on a slower machine.
    this.actualFrameDelta = dt;
    this.lastSimulationTime = timestamp;
    this.lastFrameTime = deadline;
    const workStart = performance.now();
    this.clock.advance(dt, (step) => this.simulate(step));
    if (!this.running || !this.world) return;
    if(this.phase==="countdown")this.getaway?.departure(this);
    const covered=this.callbacks.covered?.(this);
    const bank=this.getaway && getawayBeat(this)==="bank" && this.getaway.crew.bank;
    const showRoad=!covered && !bank;
    if(showRoad){
      this.eachMovingMesh((mesh) => {
        const pose = mesh.userData.presentation;
        if (!pose) return;
        pose.saved.copy(mesh.position); pose.savedRotation.copy(mesh.quaternion);
        // Never interpolate across a recovery teleport or a remote respawn.
        if (pose.previous.distanceToSquared(pose.saved) > 144) return;
        mesh.position.lerpVectors(pose.previous, pose.saved, this.clock.fraction);
        mesh.quaternion.slerpQuaternions(pose.rotation, pose.savedRotation, this.clock.fraction);
      });
      this.updateCamera(dt);
      this.camera.updateWorldMatrix(true,false);
      riderFrustum.setFromProjectionMatrix(riderProjection.multiplyMatrices(this.camera.projectionMatrix,this.camera.matrixWorldInverse));
      const pictureTime=this.time+this.clock.fraction/60;
      for(const {mesh} of this.actors){
        const data=mesh.userData;
        if(!data.roadCast || !mesh.visible || !data.rider.lod.visible)continue;
        riderBounds.center.copy(mesh.position);riderBounds.center.y+=1;
        if(!riderFrustum.intersectsSphere(riderBounds))continue;
        data.rider.lod.updateWorldMatrix(true,false);data.rider.lod.update(this.camera);
        data.roadCast.update(pictureTime);
      }
    }
    this.renderScene(covered);
    if(showRoad)this.eachMovingMesh((mesh) => {
      const pose = mesh.userData.presentation;
      if (pose) { mesh.position.copy(pose.saved); mesh.quaternion.copy(pose.savedRotation); }
    });
    this.hudTimer += dt;
    if (this.hudTimer >= .1) {
      this.callbacks.hud?.(this.hudState()); this.hudTimer = 0;
    }
    this.updateAdaptiveQuality(performance.now() - workStart, dt);
  }

  simulate(dt) {
    if (!this.running || !this.world) return;
    const indoors=this.getaway && getawayBeat(this)==="bank" && (this.getaway.crew.bank || this.getaway.crew.recordedBank);
    const pickupMovie=this.phase==="extraction" && this.callbacks.covered?.(this);
    if(!indoors && !pickupMovie)this.eachMovingMesh((mesh) => this.rememberPose(mesh));
    this.time += dt;

    const racing = this.phase === "play";
    if (this.phase === "countdown") {
      if(this.getaway?.crew.recordedBank && getawayBeat(this)==="bank"){
        const age=openingDuration(this)-this.countdown;
        const step=this.callbacks.bankAdvance?.(age,this.getaway.crew.curb.pictureReady);
        if(step==null)this.getaway.crew.loadBank();else this.countdown-=step;
      }else if (!this.getaway || !this.callbacks.awaitingFilm?.(this)) this.countdown -= dt;
      this.world.setStartingLights(this.countdown > 2 ? 1 : this.countdown > 1 ? 2 : this.countdown > 0 ? 3 : 4);

      const value =
        this.countdown > 3.2 ? "" : this.countdown > 2
          ? "3"
          : this.countdown > 1
            ? "2"
            : this.countdown > 0
              ? "1"
              : "GO!";

      const pad = this.readGamepad();
      const throttle = this.keys.KeyW || this.keys.ArrowUp || this.touch.KeyW ||
        pad?.buttons[7]?.value || pad?.buttons[0]?.pressed;
      this.tachometer.onGrid(throttle, dt);
      this.audio.update(0, false, this.tachometer, false);
      if (value !== this.gridTone) {
        this.gridTone = value;
        this.audio.blip(value === "GO!" ? 880 : 440, value === "GO!" ? .18 : .075);
      }
      this.callbacks.countdown?.(value);

      if (this.countdown <= 0) {
        this.phase = "play";
        this.goUntil = .7;
      }
    } else if (racing) {
      this.elapsed += dt;
      if (this.goUntil && this.elapsed >= this.goUntil) {
        this.goUntil = 0;
        this.world.setStartingLights(0);
        this.callbacks.countdown?.("");
      }

      this.updatePoliceHeat(dt);

      this.updatePlayer(dt, false);
      this.pursuitContact = false;
      for (const a of this.actors) {
        if (a === this.player) {
          continue;
        }

        if (a.remote) {
          this.updateRemote(a, dt);
        } else {
          this.updateAI(a, dt, false);
        }
      }

    } else if (this.phase==="arrest" || this.phase==="downed") {
      this.audio.update(0,false,this.tachometer,false);
      this.getaway.patrol.animate(this.time,this.reducedMotion);
      if(this.getaway.arrest.step(this,dt))this.finish(this.phase==="arrest"?"BUSTED":"WASTED");
    } else if (this.phase === "extraction") {
      this.tachometer.onGrid(0,dt);
      this.audio.update(0,false,this.tachometer,false);
      const advance=this.callbacks.pickupAdvance?.(this,dt) ?? dt;
      if(this.getaway.lift(this,advance))this.finish("ESCAPED THE HEAT");
    } else if (this.phase === "finished") {
      this.finishTimer -= dt;

      if (this.finishTimer < 0) {
        this.stop();
        return;
      }
    }

    if(pickupMovie || indoors && getawayBeat(this)==="bank")return;
    this.bottles?.update(this.player,this.time,this.reducedMotion,QUALITY[this.qualityMode].distance);
    if (!this.callbacks.covered?.(this)) this.world.update(
      dt,
      this.time,
      this.player.mesh.position,
      QUALITY[this.qualityMode].distance,
      !this.reducedMotion,
      courseFlag(this.config.mode.id, this.player, this.phase, this.elapsed, this.lapGoal()),
      this.actors,this.camera,
    );

    if (racing && this.phase === "play") {
      let playerContact=false;
      for (const actor of this.actors) {
        if (!actor.remote && !actor.police && actor.finishedAt == null && this.collisions(actor)) {
          if (actor === this.player){playerContact=true;this.crewDare?.bump();}
          actor.onRoad = this.world.constrainToRoad(actor);
          this.alignActorToRoad(actor);
        }
      }

      if(this.trafficPasses){
        const before=this.trafficPasses.count;
        const p=this.player,side=this.trafficPasses.update(p,this.world.traffic,this.elapsed,playerContact);
        if(side){
          const next=Math.min(100,p.boost+8*(this.trafficPasses.count-before));p.passRefill=Math.round(next-p.boost);
          p.boost=next;p.boostEmpty=false;p.passNotice=1.65;
          this.audio.burst(980,.21,.072,side*.80);
        }
      }
      if(this.getaway){
        this.getaway.update(this,dt,this.player.mesh.userData.presentation.previous);
        if(this.getaway.checkCapture(this,dt))return;
      }
      // Score the complete displacement, including a nudge across a timing line.
      // Remote peers and the pace ghost must see the same settled pose as the HUD.
      for (const actor of this.actors) {
        if (actor.remote || actor.police || actor.pit || actor.finishedAt != null) continue;
        const start = actor.mesh.userData.presentation.previous;
        if (actor === this.player) this.checkProgress(actor, start.x, start.z, dt);
        else this.scoreRacer(actor, start.x, start.z, dt);
      }
      if (this.pace && this.phase === "play") {
        const p = this.player;
        this.pace.record(this.elapsed, p.mesh.position, p.surfaceY, p.mesh.rotation.y);
        if (this.ghost) {
          const pose = this.pace.pose(this.elapsed);
          this.ghost.visible = !!pose;
          if (pose) {
            this.ghost.position.set(pose.x, pose.y, pose.z);
            this.ghost.rotation.y = pose.heading;
            // Fade the outline where it would overlap the player's bodywork.
            this.ghost.material.opacity = clamp(Math.hypot(pose.x - p.mesh.position.x, pose.z - p.mesh.position.z) / 12, .12, .75);
          }
        }
      }

      if (this.pursuitContact && this.phase === "play") {
        // A stationary capture and a glancing sideswipe have different costs.
        // Closing-speed impacts are already counted by the contact solver.
        const speed=Math.abs(this.player.speed);
        this.pinnedTime=speed<2.8?(this.pinnedTime||0)+dt:0;
        const trapped=1-THREE.MathUtils.smoothstep(speed,3,16);
        if(speed>2.8)this.player.health=Math.max(this.getaway?1:0,this.player.health-2.5*dt);
        this.shake=Math.max(this.shake,.28+.72*trapped);
      } else this.pinnedTime=0;
      this.crewDare?.update(this.player, this.world, this.lapGoal(), dt);
      this.racePassenger?.sample(this.player,this.actors,this.world,this.elapsed);
      if(this.player.mesh.userData.rider){
        this.player.mesh.userData.rider.call=this.racePassenger?.call;
        this.player.mesh.userData.rider.callTime=this.elapsed;
      }
      this.resolveRaceFinish();
      if (this.player.health <= 0) {
        this.finish("WRECKED");
      }

      if (this.config.network && this.time - this.lastNetwork > 0.05) {
        this.lastNetwork = this.time;

        this.config.network.position({
          x: this.player.mesh.position.x,

          z: this.player.mesh.position.z,

          rotation: this.player.mesh.rotation.y,

          speed: this.player.speed,
          surface: this.world.shortcutRoads.indexOf(this.player.roadBranch) + 1,

          vehicle: this.player.spec.name,

          color: this.config.color,

          next: this.player.next,

          lap: this.player.lap,
        });
      }
    }
    this.effects?.update(dt);
    this.skids?.update(dt);

    this.updateProjectiles(dt);

  }

  openBikeService(kiss,stopNumber){return openBikeService(this,kiss,stopNumber);}

  updateCamera(dt) {
    if(this.pitPerformance?.frame())return;
    if(this.phase==="arrest" || this.phase==="downed"){this.getaway.arrest.camera(this);return;}
    if(this.phase==="extraction"){this.getaway.framePickup(this.camera,this.player);return;}
    if(this.getaway && this.phase==="countdown" && this.countdown>3.2){this.getaway.frameDeparture(this);this.cameraReady=false;return;}
    const player = this.player, p = player.mesh.position;
    const heading = player.mesh.rotation.y + (player.slip || 0) * (player.spec.kind==="bike"?.14:.55);
    const sin = Math.sin(heading), cos = Math.cos(heading);
    const speed = Math.abs(player.speed);
    const grid = this.phase === "countdown" && !this.reducedMotion
      ? THREE.MathUtils.smoothstep(this.countdown, .85, 3.2) : 0;
    const rear=this.phase==="play" && !player.pit && !!(this.keys.KeyC || this.touch.KeyC || this.rearPad);
    if(rear!==this.lookingBack){this.cameraReady=false;this.lookingBack=rear;}
    const bike=player.spec.kind==="bike",pressure=player.nitroPressure||0;
    const atSpeed=THREE.MathUtils.smoothstep(speed,8,26);
    const exposure=rear || this.reducedMotion?0:atSpeed*THREE.MathUtils.smoothstep(pressure,.035,.92);
    // A short pull on ignition precedes full pressure. The spring settles
    // onto the regular chase boom as the exhaust and road exposure build.
    const ignition=player.boosting && !rear && !this.reducedMotion
      ? Math.max(0,atSpeed*THREE.MathUtils.smoothstep(player.nitroSpool||0,.025,.52)-exposure):0;
    this.boostPull=damp(this.boostPull||0,ignition,ignition?8:5,dt);
    const boom=bike?5.35+Math.min(speed*.010,.48):7.3+Math.min(speed*.023,1.15);
    const back=rear?(bike?-4.05:-5.8):boom-grid*(bike?1.4:2.5)+exposure*(bike?.42:.67)+this.boostPull*(bike?.31:.47);
    const lateral=grid*3.8;
    const grade = THREE.MathUtils.clamp(
      -(player.roadSlopeX || 0) * sin - (player.roadSlopeZ || 0) * cos, -.30, .30,
    );
    const desired = chasePosition.set(p.x + sin * back + cos * lateral,
      p.y + (bike?2.05:2.55) + Math.min(speed * (bike?.004:.009),bike?.21:.4) - grid * 1.15 - grade * back * .42,
      p.z + cos * back - sin * lateral);
    const lookAhead=rear?(bike?-4.8:-7.1):(bike?1.85:3.3)+Math.min(speed*(bike?.025:.04),bike?1.18:2.1)-grid*(bike?1.65:2.9);
    const look = chaseAim.set(p.x - sin * lookAhead,
      p.y + (bike?1.08:1.12) + grade * lookAhead * .72, p.z - cos * lookAhead);
    if(this.startGrid){
      this.startGrid.update(this);
      if(!rear)this.startGrid.frame(this,desired,look);
    }
    // Damp the camera boom relative to the car. World-space damping let the
    // car recede ten metres into the distance on a fast straight.
    const jumped = this.cameraReady && this.cameraAnchor.distanceToSquared(p) >= 144;
    if (this.cameraReady && !jumped) {
      this.camera.position.sub(this.cameraAnchor).add(p);
      this.cameraLook.sub(this.cameraAnchor).add(p);
    }
    this.cameraAnchor.copy(p);
    if (!this.cameraReady || jumped || this.camera.position.distanceToSquared(desired) > 1600) {
      this.camera.position.copy(desired); this.cameraLook.copy(look);
      this.cameraVelocity.set(0, 0, 0); this.cameraReady = true;
    }
    for (const axis of ['x', 'y', 'z']) {
      const result = spring(this.camera.position[axis], this.cameraVelocity[axis], desired[axis], 9, dt);
      this.camera.position[axis] = result[0]; this.cameraVelocity[axis] = result[1];
    }
    this.cameraLook.lerp(look, -Math.expm1(-dt * 12));
    const target = chaseAim.copy(this.cameraLook);
    if (this.shake > 0 && !this.reducedMotion) {
      target.x += Math.sin(this.time * 51) * Math.min(.12, this.shake * .1);
      target.y += Math.sin(this.time * 67) * Math.min(.06, this.shake * .05);
    }
    this.shake = Math.max(0, this.shake - dt * 2.7);
    this.camera.lookAt(target);
    const fov=this.reducedMotion?(bike?57:63):(bike?53:59)+Math.min(speed*.14,bike?6:8)+exposure*(bike?6:7.2)+this.boostPull*(bike?2.7:3.4);
    this.camera.fov = damp(this.camera.fov, fov, 5, dt);
    this.camera.updateProjectionMatrix();
  }

  lapGoal() { return eventLaps(this.config.mode.id,this.config.laps); }

  standings() {
    return this.actors.filter((a) => !a.police).map((actor) => ({
      actor, distance: actor.lap + this.world.lapFraction(actor)
    })).sort((a, b) => {
      const left = a.actor.finishedAt ?? Infinity, right = b.actor.finishedAt ?? Infinity;
      return left === right ? b.distance - a.distance : left - right;
    });
  }

  resolveRaceFinish() {
    if (this.phase !== "play" || this.player.finishedAt == null || !["race", "sprint"].includes(this.config.mode.id)) return;
    const rank = this.standings().findIndex(({ actor }) => actor === this.player) + 1;
    const place = ["FIRST", "SECOND", "THIRD", "FOURTH", "FIFTH", "SIXTH"][rank - 1] ?? rank + "TH";
    this.finish(place + " PLACE");
  }

  finalLap() {
    return this.config.mode.id !== "cruise" && this.player.lap >= this.lapGoal() - 1;
  }

  updateShortcutGuide() {
    const player = this.player;
    const previous = player.guidedFork;
    const next = this.guideShortcuts && !player.cut ? shortcutApproach(this.world, player) : null;
    player.guidedFork = next;
    if (previous?.road !== next?.road || previous?.gate !== next?.gate || previous?.arriving !== next?.arriving) this.showNextGate();
  }

  showNextGate() {
    const gate = this.player.next;
    const fork = this.player.guidedFork;
    if (fork && !fork.arriving && gate === (fork.entry + 1) % this.world.route.length) {
      this.world.setNextMarker(this.world.authorSegmentToRouteIndex(fork.road.to), fork.road.label, fork.road, fork.gate);
      return;
    }
    let label;
    if (!gate) label = this.config.mode.id === "escape" ? "EXTRACTION" : this.finalLap() ? "FINISH" : "LAP LINE";
    else if (this.raceTiming) {
      const sector = this.raceTiming.gates.indexOf(gate);
      if (sector >= 0) label = "S" + (sector + 1) + " · GATE " + gate;
    }
    this.world.setNextMarker(gate, label);
  }

  routeCue() {
    if (this.phase === "countdown") {
      const controls = this.touch.active
        ? (this.autoAccelerate ? "AUTO ACCELERATE ON" : "HOLD GAS TO LAUNCH")
        : "HOLD W, ↑ OR RT TO LAUNCH";
      const launch = {escape: "REACH EXTRACTION", time: "TIME TRIAL", cruise: "FREE DRIVE"};
      return { label: launch[this.config.mode.id] ?? "STARTING GRID", detail: controls };
    }
    const p = this.player;
    const route = this.world.route;
    const n = route.length;
    const index = p.next % n;
    const prev = route[(index - 1 + n) % n];
    const here = this.world.gatePosition(index);
    const next = route[(index + 1) % n];
    const fork = !p.cut && p.guidedFork;
    const entering = fork && !fork.arriving;
    const target = p.cut ? p.cut.road.points[p.cut.gate] : entering ? fork.road.points[fork.gate] : here;
    const pos = p.mesh.position;
    let distanceToTarget = Math.round(Math.hypot(target.x - pos.x, target.z - pos.z));
    let ahead = target, courseDistance = 0;
    if (!p.cut && !entering) {
      const world = this.world, stride = world.samples.length / n;
      const location = world.mainLocation(p);
      courseDistance = location.distance;
      const end = index ? world.sampleDistances[index * stride] : world.courseLength + world.timingOffset;
      distanceToTarget = Math.max(distanceToTarget, Math.round(end - location.distance));
      const last = index ? index * stride : world.samples.length + world.finishSamples;
      if (location.sample + 2 < last) ahead = world.samples[(location.sample + 2) % world.samples.length];
    }
    const dx = ahead.x - pos.x, dz = ahead.z - pos.z;
    const facing = (-dx * Math.sin(p.mesh.rotation.y) - dz * Math.cos(p.mesh.rotation.y)) * (p.speed < -2 ? -1 : 1);
    if (distanceToTarget > 16 && facing < -0.55 * Math.hypot(dx, dz))
      return { label: "WRONG WAY", detail: "TURN BACK TOWARD THE GREEN GATE" };
    if (p.cut) {
      const merge = shortcutMergeCue(this.world, p);
      if (merge) return merge;
      const marker = p.cut.road.points[shortcutMarkerIndex(p.cut.road, p.cut.gate)];
      return { label: p.cut.road.label, detail: Math.round(Math.hypot(marker.x - pos.x, marker.z - pos.z)) + "M TO THE NEXT ARCH" };
    }
    if (fork) {
      const grip = 3.1 + p.spec.handling * .055;
      const targetSpeed = Math.sqrt(20 * grip / Math.max(.25, fork.angle));
      const slowdown = Math.max(0, (p.speed**2 - targetSpeed**2) / (2 * (5 + p.spec.braking * .12)));
      const braking = fork.angle > .45 && p.speed > targetSpeed + 2 && fork.distance < slowdown + p.speed*.55;
      const turn = (fork.arriving ? "FORK " : "TAKE ") + fork.side;
      const instruction = fork.arriving ? Math.round(fork.distance) + "M" : fork.road.elevated ? "CLIMB THE RAMP" : "FOLLOW THE SHORTCUT";
      return { label: (braking ? "BRAKE · " : "") + turn, braking, apex: fork.road.points[0],
        targetKph: Math.round(targetSpeed * 5.7), detail: fork.road.label + " · " + instruction };
    }
    if (!index && this.config.mode.id === "escape") return { label: "EXTRACTION", detail: distanceToTarget + "M TO ESCAPE THE PURSUIT" };
    if (!index) return { label: this.finalLap() ? "FINISH LINE" : "LAP LINE", detail: distanceToTarget + "M TO THE CHECKERED LINE" };
    const corner = approachingCorner(this.world.corners, courseDistance, this.world.courseLength, p.speed, p.spec);
    if (corner) {
      const distance = Math.round(corner.distance);
      return {label: corner.bend.label, braking: corner.braking, apex: corner.bend.point,
        targetKph: Math.round(corner.targetSpeed * 5.7), detail: (corner.braking ? "BRAKE · " : "") + distance + "M TO BEND · GATE " + index};
    }
    const incoming = here.clone().sub(prev).normalize();
    const outgoing = next.clone().sub(here).normalize();
    const cross = incoming.x * outgoing.z - incoming.z * outgoing.x;
    const dot = clamp(incoming.dot(outgoing), -1, 1);
    const angle = Math.acos(dot);

    let label = "KEEP STRAIGHT";

    if (angle > 2.25) {
      label = cross < 0 ? "HAIRPIN LEFT" : "HAIRPIN RIGHT";
    } else if (angle > 0.86) {
      label = cross < 0 ? "TURN LEFT" : "TURN RIGHT";
    } else if (angle > 0.34) {
      label = cross < 0 ? "EASY LEFT" : "EASY RIGHT";
    }

    return {
      label,
      detail: `${distanceToTarget}M TO CHECKPOINT ${index}`,
    };
  }

  patrolSide() {
    const p=this.player.mesh,yaw=p.rotation.y,c=Math.cos(yaw),s=Math.sin(yaw);
    let best=19*19,side="";
    for(const actor of this.actors){
      if(!actor.police || actor.disabledFor>0)continue;
      const pos=actor.mesh.position,dx=pos.x-p.position.x,dz=pos.z-p.position.z;
      const d=dx*dx+dz*dz;
      if(d>=best || Math.abs(pos.y-p.position.y)>1.65)continue;
      const forward=-dx*s-dz*c;
      if(forward>4.5)continue;
      best=d;
      const lateral=dx*c-dz*s;
      side=lateral< -1.25?"left":lateral>1.25?"right":"rear";
    }
    return side;
  }

  pursuitNote() {
    if (this.pursuitContact) return this.pinnedTime>.75 ? (this.player.spec.kind==="bike"?"HOLD BRAKE TO WALK BACK":"HOLD BRAKE TO REVERSE") : "CONTACT";
    if (this.pursuit.clearTime > 0) return "BREAKAWAY · " + Math.ceil(breakawaySeconds - this.pursuit.clearTime) + "S";
    if (this.pursuit.notice > 0) return "LOST A UNIT";
    const patrol=this.getaway?.drivers;
    if(patrol?.reacquiredUntil>this.time)return "VISUAL REGAINED";
    if(patrol?.lastSeen && this.time-patrol.lastSeen.time>=3.3)return "PATROL SEARCHING";
    if (this.player.roadBranch) {
      const following=this.actors.some(a=>a.police && !a.disabledFor && a.patrolCut?.route.road===this.player.roadBranch);
      return following ? "PATROL ON YOUR SHORTCUT" : "UNITS ON MAIN ROAD";
    }
    let nearest;
    for (const car of this.actors) {
      if (car.disabledFor > 0) continue;
      if (Number.isFinite(car.pursuitGap) && (nearest == null || Math.abs(car.pursuitGap) < Math.abs(nearest))) nearest = car.pursuitGap;
    }
    if (nearest == null) return this.actors.some(unit => unit.disabledFor > 0) ? "UNITS DISABLED" : "";
    return Math.round(Math.abs(nearest)) + " M " + (nearest >= 0 ? "BEHIND" : "AHEAD");
  }

  hudState() {
    const p = this.player;

    const pursuit = this.config.mode.id === "escape";

    const standings = this.standings();
    const rank = standings.findIndex(({ actor }) => actor === p) + 1;
    const courseProgress = standings[rank - 1].distance;
    let raceGap = null;
    if (this.raceTiming && this.phase === "play" && this.elapsed > 5 && p.finishedAt == null) {
      const other = standings[rank === 1 ? 1 : rank - 2];
      if (other && other.actor.finishedAt == null) {
        const metres = Math.abs(other.distance - courseProgress) * this.world.courseLength;
        raceGap = { metres: Math.round(metres / 5) * 5, leading: rank === 1 };
      }
    }
    const progress = this.getaway ? clamp((courseProgress-this.getaway.startFraction)/(1-this.getaway.startFraction),0,1) : courseProgress;

    return {
      speed: Math.round(Math.abs(p.speed) * 5.7),
      gearing: this.tachometer,

      boost: p.boost,

      health: p.health,
      airWound: !!this.getaway?.airHits && this.elapsed-this.getaway.lastAirHit<.78,
      falling: (p.fallUntil||0)>this.time,

      lap: p.lap + 1,
      lapGoal: this.lapGoal(),
      serviceRemaining: serviceRemaining(p.pit),

      next: p.next || this.world.route.length,

      targetIndex: p.next,

      total: this.world.route.length,

      time: this.elapsed,

      lookingBack: !!this.lookingBack,
      patrolSide: pursuit ? this.patrolSide() : "",
      wanted: pursuit ? this.heat : 0,
      pursuitNote: pursuit ? this.pursuitNote() : "",
      dispatch: this.getaway?.callout(this.elapsed) || "",
      pickupDistance: this.getaway ? Math.max(0,(1-courseProgress)*this.world.courseLength) : null,

      cue: this.routeCue(),

      rank,
      progress: this.config.mode.id === "cruise" ? progress - p.lap : clamp(progress / this.lapGoal(), 0, 1),
      fieldSize: standings.length,
      raceGap,
      winnerAhead: p.finishedAt == null && standings[0].actor.finishedAt != null,
      pace: this.pace,
      raceTiming: this.raceTiming,
      dare: this.crewDare,
      passengerCall: this.racePassenger?.call,
      ghost: this.ghost?.visible ? this.ghost.position : null,

      map: this.world.map,

      player: p,

      actors: this.actors,
    };
  }
}
