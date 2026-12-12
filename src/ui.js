import { Career, vehiclePrice, raceEarnings, runId } from "./career.js";
import {dailyTrial,dailyBest,recordDaily} from "./daily-trial.js";
import {bindThumbSteering} from "./thumb-steering.js";
import {GetawayStory} from "./getaway-story.js";
import { warmDistrict } from "./district-images.js";
import { eventLaps, tankRange } from "./race-format.js";
import { lapChallengeLink, readLapChallenge } from "./lap-challenge.js";
import { shortcutMarkerIndex } from "./shortcut-guide.js";
import pubLines from "./cinematic/pub-lines.json" with {type:"json"};
import { gridPhoto, hasStreetMeet, passengerById, playCrewVoice, playVoice, warmVoice } from "./street-meet.js";
import { pullingIntoPit } from "./pit-lane.js";
import { openPitScene, warmPit } from "./event-cutscenes.js";
import {playStreetFilm,meetPoster,prepareStreetOpening,releaseStreetOpening,prepareStreetFinish,releaseStreetFinish} from "./street-film.js";
import { openPaddock } from "./paddock.js";
import { bindMenuGamepad } from "./menu-gamepad.js";
import { storage, useDriverRecords } from "./storage.js";
import { raceHundredths, raceTime as time } from "./timing.js";
import { captureFinishPhoto, saveFinishPhoto } from "./finish-photo.js";
import { coursePreview, mapOverpasses } from "./course-shape.js";
import { districtBest } from "./pace-lap.js";
import { raceRecord } from "./race-timing.js";
import { gatesPerSegment, maps, modes, vehicles, vehiclePaints } from "./data.js";

// Atlas order follows the complete roster even while the garage list is filtered.
const portraitPosition=new Map(vehicles.map((spec,index)=>[spec.id,
  "--fleet-x:"+(index%6)*20+"%;--fleet-y:"+Math.floor(index/6)*100/(Math.ceil(vehicles.length/6)-1)+"%"]));

const stat = (label, value, color = "cyan", pct = value) =>
  `<div class="stat"><span>${label}</span><i><b style="width:${Math.max(0, Math.min(100, pct))}%;--stat-color:${color}"></b></i><strong>${value}</strong></div>`;
const QUALITY_LABELS = {
  auto: "AUTOMATIC · DEVICE DEFAULT",
  battery: "BATTERY SAVER · 30 FPS",
  balanced: "BALANCED · 60 FPS",
  quality: "HIGH FIDELITY · 60 FPS",
};

function signedSeconds(value) { return (value < 0 ? "−" : "+") + Math.abs(value).toFixed(2) + "s"; }

function esc(value) {
  return String(value).replace(
    /[&<>"']/g,
    (c) =>
      ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[
        c
      ],
  );
}

const bankCard = new URL("./cinematic/bank-card.webp",import.meta.url).href;
const districtPhotos = {
  neon: new URL("./districts/neon.webp", import.meta.url).href,
  coast: new URL("./districts/coast.webp", import.meta.url).href,
  dock: new URL("./districts/dock.webp", import.meta.url).href,
  mesa: new URL("./districts/mesa.webp", import.meta.url).href,
};

// All arrows point towards screen-right in the artwork. Flip the geometry
// for a left call, keeping the instruction and advisory speed upright.
const maneuverPaths = {
  straight: "M20 34V7 M11 16l9-9 9 9",
  easy: "M12 34v-7c0-7 4-11 9-16l6-6 M16 5h11v11",
  turn: "M10 34V23c0-5 4-9 9-9h13 M24 6l8 8-8 8",
  hairpin: "M9 34V16a10 10 0 0 1 20 0v10 M22 19l7 7 7-7",
  fork: "M11 34V7 M11 26c0-5 3-8 7-11l12-8 M21 6l10 0-2 10",
  merge: "M28 34V6 M10 32v-4c0-8 18-8 18-19 M21 13l7-7 7 7",
  wrong: "M29 34V16a10 10 0 0 0-20 0v10 M2 19l7 7 7-7",
  finish: "M9 35V6 M10 7c8-6 14 6 23 0v15c-9 6-15-6-23 0 M17 6v15 M25 9v14 M10 14c8-6 14 6 23 0",
};
function maneuverIcon(label) {
  if (label.includes("WRONG")) return "wrong";
  if (label.includes("HAIRPIN")) return "hairpin";
  if (/FORK|TAKE /.test(label)) return "fork";
  if (/MERGE|JOIN MAIN/.test(label)) return "merge";
  if (label.includes("EASY")) return "easy";
  if (label.includes("TURN")) return "turn";
  if (/FINISH|LAP LINE|^EXTRACTION$/.test(label)) return "finish";
  return "straight";
}

function mapArt(map,pursuit=false) {
  const preview = coursePreview(map);
  return `<div class="map-art district-photo" aria-hidden="true">
    <img src="${districtPhotos[map.id]}" alt="" width="640" height="432" decoding="async">
    <svg class="district-plan" viewBox="12 14 276 150" preserveAspectRatio="xMidYMid meet">
      <defs><path id="circuit-${map.id}" d="${preview.circuit}"/></defs>
      <use href="#circuit-${map.id}" fill="none" stroke="#586976" stroke-width="3.5"/>
      ${preview.cuts.map(path => `<path d="${path}" fill="none" stroke="#ffbe77" stroke-width="2.5" stroke-dasharray="5 4"/>`).join("")}
      <g fill="none" stroke="#65ffcb" stroke-width="3.6" stroke-linejoin="round">
        ${pursuit ? `<path class="plan-main" d="${preview.getaway.circuit}"/>` : `<use class="plan-main" href="#circuit-${map.id}"/>`}
        <path class="plan-shortcuts" d="${pursuit ? preview.getaway.viaCuts : preview.viaCuts}"/>
      </g>
      ${preview.gravel.map(path => `<path class="plan-main" d="${path}" fill="none" stroke="#e6ac72" stroke-width="3.6"/>`).join("")}
      <circle cx="${preview.start[0]}" cy="${preview.start[1]}" r="${pursuit?6:4}" fill="white" stroke="#142326" stroke-width="1.5"/>
      ${pursuit?`<text x="${preview.start[0]}" y="${preview.start[1]}" dy=".35em" text-anchor="middle" fill="#163f38" font-family="sans-serif" font-size="8" font-weight="bold">H</text><circle cx="${preview.getaway.start[0]}" cy="${preview.getaway.start[1]}" r="4" fill="#ffae67" stroke="#30221c" stroke-width="1.5"/>`:""}
    </svg>
  </div>`;
}

export class UI {
  constructor(app, game, network) {
    this.root = document.createElement("div");
    this.root.id = "ui-root";
    app.append(this.root);
    this.game = game;
    this.network = network;
    this.mode = modes[0];
    this.map = maps[0];
    this.career = new Career();
    this.restoreDriver();
    this.networked = false;
    this.pagesHosted = location.hostname.endsWith(".github.io");
    this.lapTarget = null;
    this.raceLaps = 3;
    this.pitVignette = false;
    this.mapBack = "modes";
    this.meetBack = "modes";
    this.passenger = null;
    this.crewVoice = null;
    const savedDifficulty = storage.getItem("nightshift-difficulty");
    this.difficulty = ["easy", "medium", "hard"].includes(savedDifficulty) ? savedDifficulty : "medium";
    this.vehicleFilter = "all";
    this.root.innerHTML = `<main id="menu-layer"></main><section id="hud" hidden><div class="hud-vignette"></div><div class="hud-top"><div class="wordmark small">LET’S RACE <span>BABY</span></div><div class="objective-stack"><span id="objective">RACE // 3 LAPS</span><i class="route-progress"><b id="route-progress"></b></i></div><div class="race-tools"><div class="timing-stack"><div id="timer">00:00.00</div><span id="pace-note" hidden></span></div><button class="rear-view" data-drive="KeyC" aria-label="Hold to look behind" title="Hold to look behind (C)" aria-pressed="false"><svg viewBox="0 0 24 20" width="23" height="20" fill="none" stroke="currentColor" stroke-width="1.7" aria-hidden="true"><path d="M12 2v3M4.5 6h15l1.6 7.7a1.6 1.6 0 0 1-1.8 1.8A39 39 0 0 0 4.7 15.5a1.6 1.6 0 0 1-1.8-1.8z"/><path d="m8 12 2.2-2.6h3.6L16 12"/></svg></button><button class="pause-button" data-action="pause" aria-label="Pause race"><svg viewBox="0 0 20 20" aria-hidden="true" width="18" height="18" fill="currentColor"><path d="M5 3h3v14H5zM12 3h3v14h-3z"/></svg></button></div></div><div id="countdown"></div><span id="driving-feedback" hidden></span><div id="event-feed"><svg class="maneuver-icon" viewBox="0 0 40 40" aria-hidden="true"><path/></svg><div class="maneuver-copy"><small id="route-location"></small><b id="drive-state">HOLD THE LINE</b><span id="drive-detail">CHECKPOINT LINKED</span></div><strong id="corner-speed" hidden></strong></div><div class="hud-bottom"><div class="mini-wrap"><canvas id="minimap" width="170" height="170"></canvas><span>ROUTE LINK</span><b>MAP</b></div><div class="readouts"><div class="speed-pod"><div class="rev-row"><span class="gear-indicator">GEAR <b id="current-gear">N</b></span><span class="shift-lights" aria-hidden="true"><i></i></span></div><span class="sr-only">Speed</span><strong id="speed">000</strong><em>KM/H</em></div><div class="meter"><label><span id="nitro-label">NITRO</span> <b id="nitro-text">100</b></label><i><b id="nitro"></b></i><label class="armor">INTEGRITY <b id="health-text">100</b></label><i class="health"><b id="health"></b></i></div></div><div class="race-state"><b id="position">LAP 1 / 3</b><span id="checkpoint">CHECKPOINT 1</span><div id="wanted"></div></div></div><div class="touch-controls" aria-label="Driving controls"><div class="touch-steering"><label class="thumb-wheel"><input type="range" class="thumb-axis" min="-100" max="100" step="1" value="0" aria-label="Steering" aria-valuetext="Straight"></label><button data-drive="KeyA" aria-label="Steer left">❮</button><button data-drive="KeyD" aria-label="Steer right">❯</button></div><div class="touch-weapons"><button data-drive="KeyF" aria-label="Fire gun">FIRE</button><button data-drive="KeyR" aria-label="Launch rocket">ROCKET</button></div><div class="touch-pedals"><button class="touch-nitro" data-drive="ShiftLeft" aria-label="Use nitro">NITRO</button><button data-drive="Space" aria-label="Drift">DRIFT</button><button data-drive="KeyS" aria-label="Brake and reverse">BRAKE</button><button class="touch-gas" data-drive="KeyW" aria-label="Accelerate">GAS</button></div></div></section><div id="toast" role="status" aria-live="polite"></div>`;
    this.layer = this.root.querySelector("#menu-layer");
    this.hud = this.root.querySelector("#hud");
    this.getawayStory = new GetawayStory(this.hud);
    this.service = document.createElement("aside");
    this.service.className = "pit-service";
    this.service.hidden = true;
    this.service.innerHTML = '<div class="pit-clock"><span>Service stop</span><strong></strong><small>Refuelling</small></div>';
    this.hud.append(this.service);
    this.raceState = this.hud.querySelector(".race-state");
    this.driveNote = this.hud.querySelector("#driving-feedback");
    this.nitroLabel = this.hud.querySelector("#nitro-label");
    this.navigator = this.hud.querySelector("#event-feed");
    this.darePanel = document.createElement("aside");
    this.darePanel.className = "crew-dare";
    this.darePanel.hidden = true;
    this.darePanel.innerHTML = '<strong></strong><span></span><small class="sr-only" role="status"></small>';
    this.navigator.append(this.darePanel);
    this.passengerCaption=document.createElement("output");
    this.passengerCaption.className="passenger-caption";this.passengerCaption.hidden=true;
    this.hud.append(this.passengerCaption);
    this.navigatorIcon = this.navigator.querySelector("path");
    this.navigatorPlace = this.navigator.querySelector("#route-location");
    this.advisorySpeed = this.navigator.querySelector("#corner-speed");
    this.mini = this.root.querySelector("#minimap");
    this.bind();
    this.root.dataset.steering=storage.getItem("apex-alibi-touch-steering")==="analog"?"analog":"arrows";
    this.bindDriving();
    document.addEventListener("visibilitychange",()=>{
      if(document.hidden)clearTimeout(this.dailyRollover);else this.refreshDaily();
    });
    window.addEventListener("storage",event=>{
      if (event.key?.includes("apex-alibi-daily-")) this.refreshDaily();
      if (event.key?.startsWith("lets-race-baby.career.") && this.layer.querySelector(".start-page")) this.showHome();
    });
    this.openEntry();
    window.addEventListener("hashchange", () => {
      if (this.game.running) {
        if (readLapChallenge(location.hash)) this.toast("New challenge ready when you return to the menu");
      } else this.openEntry();
    });
    bindMenuGamepad(this.root, this.game, () => this.walk || this.pubFilm);
  }

  bind() {
    window.addEventListener("keydown", (event) => {
      if (event.key !== "Escape" || event.repeat || event.defaultPrevented) return;
      if (event.target?.matches?.("select, input, textarea")) return;
      const back = this.layer.querySelector(".back");
      if (back) { event.preventDefault(); back.click(); }
    });
    this.root.addEventListener("click", (e) => {
      const b = e.target.closest("[data-action]");
      if (!b) return;
      this.action(b.dataset.action, b.dataset);
    });
  }

  action(action, data) {
    if (["choose-mode","start","daily-trial","take-challenge","join","lobby-start","restart-solo"].includes(action)) this.game.audio.unlock();
    if (action === "pause") this.game.togglePause();
    if (action === "photo-mode" && this.game.paused && !this.networked) {
      import("./photo-mode.js").then(({openPhotoMode})=>{
        if(this.photoMode || !this.game.paused || !this.game.player || this.game.displayLost)return;
        this.photoMode=openPhotoMode(this.root,this.game,()=>{this.photoMode=null;});
      }).catch(()=>this.toast("Could not open the camera"));
    }
    if (action === "skip-getaway") this.game.skipGetawayScene();
    if (action === "skip-pit-scene") {this.pitScene?.close();this.pitScene=null;}
    if(action==="daily-trial" && this.layer.querySelector(".start-page") && this.offeredDaily){
      const daily=this.offeredDaily;
      if(daily.key!==dailyTrial().key){
        this.refreshDaily();this.toast("A new daily trial is ready");return;
      }
      this.dailyGarage={map:this.map,vehicle:this.vehicle,color:this.color,mode:this.mode};
      this.daily=daily;this.mode=modes.find(m=>m.id==="time");this.map=daily.map;
      this.vehicle=daily.vehicle;this.color=daily.vehicle.color;this.networked=false;
      this.start();return;
    }
    if (action === "take-challenge") {
      const invite = readLapChallenge(location.hash);
      if (!invite) { this.exitToHome(); return; }
      this.lapTarget = invite;
      this.mode = modes.find(mode => mode.id === "time");
      this.map = invite.map;
      this.vehicle = invite.vehicle;
      this.color = invite.vehicle.color;
      this.networked = false;
      this.start();
    }
    if (action === "copy-lap") this.copyChallenge();
    if (action === "save-photo") {
      const photo = this.layer.querySelector(".finish-photo canvas");
      if (photo) saveFinishPhoto(photo, this.map.id);
    }
    if (action === "quality") {
      this.game.applyQuality(data.id);
      this.showSettings();
    }
    if (action === "modes") this.showModes();
    if (action === "profile") this.showProfile();
    if (action === "local-signout") { this.career.signOut(); this.restoreDriver(); this.showHome(); }
    if (action === "use-driver") this.loginDriver(data.name);
    if (action === "buy-vehicle") this.buyVehicle(data.id);
    if (action === "garage") { this.previewSpec = null; this.showVehicle(true); }
    if (action === "engine-sample") {
      const button=this.layer.querySelector('[data-action="engine-sample"]');
      if(this.cancelEngineSample)this.cancelEngineSample();
      else if(button && this.game.audio.enabled){
        this.game.audio.unlock();
        this.cancelEngineSample=this.game.audio.audition(this.previewSpec || this.vehicle,()=>{
          button.textContent="Hear on track";button.setAttribute("aria-pressed","false");this.cancelEngineSample=null;
        });
        if(this.cancelEngineSample){button.textContent="Stop sound";button.setAttribute("aria-pressed","true");}
      }
    }
    if (action === "map") this.showMaps();
    if (action === "back-to-fleet") this.showVehicle();
    if (action === "garage-race-setup") {
      this.prepareEvent("garage");
    }
    if (action === "choose-mode") {
      this.mode = modes.find((m) => m.id === data.id) || modes[0];
      this.networked = false;
      this.prepareEvent("modes");
    }
    if (action === "meet") this.showMeet();
    if(action==="garage-yard"){this.meetBack="garage";this.showMeet(true);}
    if (action === "lobby-meet") { this.meetBack = "back"; this.showMeet(); }
    if (action === "skip-meet") this.leavePaddock(null);
    if (action === "choose-map") {
      this.map = maps.find((m) => m.id === data.id) || maps[0];
      const connection=navigator.connection;
      if(!connection?.saveData && !["slow-2g","2g","3g"].includes(connection?.effectiveType)) {
        if (this.mode.id === "escape" && !this.networked) this.getawayStory.warmOpening(this.game);
        if(hasStreetMeet(this.mode.id) && !this.networked)import("./getaway-cast.js").then(({warmStreetCast})=>warmStreetCast()).catch(()=>{});
        if(!this.networked)this.game.reserveDistrict(this.map,this.mode.id);
        else this.game.warmCourse(this.map,this.mode.id).catch(() => {});
        warmDistrict(this.map.id,this.game.qualityMode);
      }
      this.showVehicle();
    }
    if (action === "choose-vehicle") {
      const spec = vehicles.find(v => v.id === data.id);
      if (!spec) return;
      const owned=this.career.driver.owned.includes(spec.id);
      if(spec===(this.previewSpec || this.vehicle) && (!owned || spec===this.vehicle && this.color===spec.color))return;
      this.previewSpec = spec;
      if (owned) this.equipVehicle(spec);
      this.showVehicle(this.inGarage);
    }
    if (action === "filter-vehicles") {
      this.vehicleFilter = data.id || "all";
      this.showVehicle(data.garage === "true");
    }
    if (action === "color") {
      if ((this.previewSpec && this.previewSpec !== this.vehicle) || !vehiclePaints.includes(data.color)) return;
      this.color = data.color;
      this.career.equip(this.vehicle, this.color);
      this.syncSetup();
      this.game.preview?.recolor(this.color);
      for (const swatch of this.layer.querySelectorAll('[data-action="color"]')) {
        const selected = swatch.dataset.color === this.color;
        swatch.classList.toggle("active", selected);
        swatch.setAttribute("aria-pressed", String(selected));
      }
    }
    if (action === "difficulty" && ["easy", "medium", "hard"].includes(data.id)) {
      this.difficulty = data.id;
      storage.setItem("nightshift-difficulty", data.id);
      this.showSettings();
    }
    if (action === "start") this.launchSolo();
    if (action === "restart-solo" && this.game.paused && !this.networked) this.start();
    if (action === "home") this.exitToHome();
    if (action === "lobby") this.showLobby();
    if (action === "join") this.joinLobby();
    if (action === "lobby-start") this.start(true);
    if (action === "settings") this.showSettings();
    if (action === "back") {
      if (this.networked && this.network.id) this.showJoinedLobby();
      else this.showHome();
    }
    if (action === "rematch") {
      if(!this.networked && hasStreetMeet(this.mode?.id))this.launchSolo();else this.start();
    }
    if (action === "resume") this.game.togglePause();
    if (action === "recover") this.game.returnToCheckpoint();
  }

  shell(kicker, title, body, backAction = "home") {
    this.cancelEngineSample?.();
    this.closePaddock();
    this.crewVoice?.pause();
    this.layer.innerHTML = `<section class="screen panel-screen event-panel"><div class="panel-inner"><div class="panel-bar"><button class="back" data-action="${backAction}"><span aria-hidden="true">←</span> Back</button><span>${kicker}</span></div><header class="panel-head"><h1>${title}</h1></header>${body}</div></section>`;
  }

  openEntry() {
    this.afterDrive?.close();this.afterDrive=null;
    this.closePaddock();
    this.cancelIntro?.();this.cancelIntro=null;
    const invite = readLapChallenge(location.hash);
    if (!invite) { this.showHome(); return; }
    this.network.close();
    this.networked = false;
    this.game.clearPreview();
    this.hud.hidden = true;
    const instruction = invite.previousLayout ? "This target was set on the original circuit. Set a new time on the revised route." : "Cross the finish line before the target time.";
    this.shell("TIME TRIAL", invite.previousLayout ? "Race the revised circuit" : "Beat " + time(invite.ticks / 100),
      `<div class="lap-invite"><h2>${esc(invite.map.name)}</h2><p>One lap in the loaner ${esc(invite.vehicle.name)}. ${instruction}</p><button class="primary" data-action="take-challenge">RACE THIS LAP <i>→</i></button></div>`);
  }

  async copyChallenge() {
    const field = this.layer.querySelector("#lap-link");
    if (!field) return;
    try {
      await navigator.clipboard.writeText(field.value);
      if (field.isConnected) this.toast("Challenge link copied");
    } catch {
      if (!field.isConnected) return;
      field.hidden = false;
      field.focus();
      field.select();
      this.toast("Copy the selected challenge link");
    }
  }

  leaveDaily(){
    if(this.dailyGarage){Object.assign(this,this.dailyGarage);this.dailyGarage=null;}
    this.daily=null;
  }

  refreshDaily(){
    clearTimeout(this.dailyRollover);
    const card=this.layer.querySelector(".start-daily");
    if(!card || document.hidden)return;
    const daily=this.offeredDaily=dailyTrial(),best=dailyBest(daily),date=card.querySelector("time");
    card.setAttribute("aria-label","Drive the daily time trial in "+daily.map.name+" with the "+daily.vehicle.name);
    date.dateTime=daily.date;
    date.textContent=new Intl.DateTimeFormat("en",{month:"short",day:"numeric",timeZone:"UTC"}).format(new Date(daily.day*86400000));
    card.querySelector("path").setAttribute("d",coursePreview(daily.map).circuit);
    card.querySelector("strong").textContent=daily.map.name;
    card.querySelector("em").textContent=daily.vehicle.name+" · Loaner · "+(best?"Best "+time(best/100):"1 lap");
    this.dailyRollover=setTimeout(()=>this.refreshDaily(),Math.max(55,(daily.day+1)*86400000-Date.now()+40));
  }

  showHome() {
    this.game.releaseDistrict();releaseStreetFinish();releaseStreetOpening();this.getawayStory.leaveSetup();
    this.leaveDaily();
    this.restoreDriver();
    this.afterDrive?.close();this.afterDrive=null;
    this.closePaddock();
    this.cancelIntro?.();this.cancelIntro=null;
    this.lapTarget = null;
    this.network.close();
    this.networked=false;
    this.game.clearPreview();
    this.root.querySelector(".pause-overlay")?.remove();
    this.hud.hidden = true;
    this.crewVoice?.pause();
    this.layer.innerHTML = `<section class="start-page screen"><div class="start-inner">
      <header class="start-header"><h1 class="start-wordmark">Let’s Race <span>Baby</span></h1>
        <nav aria-label="Main menu"><button data-action="profile" class="driver-account">${this.career.driver.name ? esc(this.career.driver.name) : "Local login"} <small>${this.career.driver.coins} coins</small></button><button data-action="lobby">${this.pagesHosted ? "Race a friend" : "Crew lobby"}</button><button data-action="settings" aria-label="Open settings">Settings</button></nav></header>
      <div class="start-cover"><div class="start-photo"><img src="${meetPoster}" width="1152" height="648" alt="Friends dance beside the cars at a night-time street meet." fetchpriority="high"></div>
        <button class="start-daily" data-action="daily-trial">
          <svg class="daily-circuit" viewBox="12 14 276 150" aria-hidden="true"><path/></svg>
          <span><small>Daily time trial <time></time></small><strong></strong><em></em></span>
          <i aria-hidden="true">↗</i>
        </button></div>
      <div class="start-actions"><button class="primary start-racing" data-action="modes">HIT THE STREETS <span aria-hidden="true">↗</span></button>
        <button class="start-garage" data-action="garage"><span class="start-thumb vehicle-thumbnail ${this.vehicle.profile==="street" ? "thumb-"+this.vehicle.id : this.vehicle.id===vehicles[0].id ? "starting-car" : ""}" style="${portraitPosition.get(this.vehicle.id)}" aria-hidden="true"></span><span><small>Garage</small><strong>${esc(this.vehicle.name)}</strong></span><i aria-hidden="true">→</i></button></div>
    </div></section>`;
    this.refreshDaily();
  }

  restoreDriver() {
    const driver = this.career.driver;
    this.vehicle = vehicles.find(spec => spec.id === driver.vehicle);
    this.color = driver.paint;
    this.playerName = driver.name || "Driver";
    this.previewSpec = null;
    useDriverRecords(driver.id);
  }

  showProfile() {
    const driver = this.career.driver;
    const saved = this.career.drivers.filter(p => p.id !== driver.id).map(p =>
      `<button type="button" class="profile-switch" data-action="use-driver" data-name="${esc(p.name)}">Continue as ${esc(p.name)} →</button>`).join("");
    this.shell("Driver profile", driver.name ? esc(driver.name) : "Local login",
      `<div class="driver-profile"><div class="career-totals"><div><strong>${driver.coins}</strong> Coins</div><div><strong>${driver.finishes}</strong> Finishes</div><div><strong>${driver.wins}</strong> Wins</div></div>
      <p>${this.career.persisted ? "Your garage and race progress save automatically in this browser." : "Browser storage is unavailable. Progress lasts for this session."}</p>
      ${driver.name ? '<button type="button" class="secondary" data-action="local-signout">Sign out</button>' : ""}
      <form id="driver-login"><label for="local-name">Driver name</label><input id="local-name" maxlength="20" required autocomplete="off" placeholder="Enter a callsign"><button class="primary">Create or log in →</button></form>
      <p class="profile-note">Anyone using this browser can switch drivers by name.</p>${saved}</div>`);
    this.layer.querySelector("#driver-login").addEventListener("submit", event => {
      event.preventDefault();
      this.loginDriver(this.layer.querySelector("#local-name").value);
    });
  }

  async loginDriver(name) {
    try {
      await this.career.signIn(name);
      this.restoreDriver();
      this.showHome();
      this.toast(this.career.persisted ? "Welcome, " + this.playerName : "Browser storage is unavailable. This session is temporary.");
    } catch (error) { this.toast(error.message); }
  }

  equipVehicle(spec) {
    this.vehicle = spec;
    this.color = spec.color;
    this.career.equip(spec);
    this.syncSetup();
  }

  async buyVehicle(id) {
    const spec = vehicles.find(item => item.id === id);
    if (!spec || this.previewSpec !== spec) return;
    const button = this.layer.querySelector('[data-action="buy-vehicle"]');
    if (!button || button.disabled) return;
    button.disabled = true;
    const purchased = await this.career.purchase(spec);
    if (!button.isConnected) return;
    if (purchased) { this.restoreDriver(); this.syncSetup(); }
    this.showVehicle(this.inGarage);
    this.toast(purchased ? spec.name + " added to your garage" : "Earn more coins to buy this vehicle.");
  }

  showModes() {
    this.game.releaseDistrict();releaseStreetFinish();releaseStreetOpening();this.getawayStory.leaveSetup();
    this.game.clearPreview();
    const formats = {sprint: "1 lap", race: "Circuit", time: "Solo lap", escape: "Pursuit", cruise: "Open route"};
    const images = {sprint: gridPhoto, race: districtPhotos.neon, time: districtPhotos.mesa, escape: bankCard, cruise: districtPhotos.coast};
    const ordered = ["sprint", "race", "time", "escape", "cruise"].map(id => modes.find(m => m.id === id));
    const cards = ordered.map(mode => `<button class="event-card ${mode.id === "sprint" ? "event-featured" : ""}" data-action="choose-mode" data-id="${mode.id}">
      <img alt="" src="${images[mode.id]}" width="640" height="432"><span class="event-copy"><small>${formats[mode.id]}</small><strong>${esc(mode.title)}</strong><span>${esc(mode.detail)}</span></span><i aria-hidden="true">↗</i></button>`).join("");
    this.shell("Event selection", "Choose your run", `<div class="event-board">${cards}</div>`);
    for(const card of this.layer.querySelectorAll('[data-id="sprint"],[data-id="race"]')){
      const prepare=()=>this.warmMeet(card.dataset.id,null);
      card.addEventListener("pointerenter",prepare,{once:true});
      card.addEventListener("focus",prepare,{once:true});
    }
  }

  warmMeet(mode=this.mode.id,person=this.passenger){
    const c=navigator.connection;
    if(this.networked || !hasStreetMeet(mode) || c?.saveData || /^(slow-2g|2g|3g)$/.test(c?.effectiveType))return;
    prepareStreetOpening({spec:this.vehicle,color:this.color,person,compact:this.game.lowPower,balanced:this.game.qualityMode==="balanced",reducedMotion:this.game.reducedMotion});
  }
  prepareEvent(back) {
    this.previewSpec = null;
    this.pitVignette = false;
    this.passenger = null;
    this.meetBack = "back-to-fleet";
    this.mapBack = back;
    if(this.mode.id==="escape"){
      this.getawayStory.warmOpening(this.game);
      const connection=navigator.connection;
      if(this.map && !connection?.saveData && !/^(slow-2g|2g|3g)$/.test(connection?.effectiveType))this.game.reserveDistrict(this.map,this.mode.id);
    }else this.getawayStory.leaveSetup();
    if(hasStreetMeet(this.mode.id))this.warmMeet();else releaseStreetOpening();
    this.showMaps();
  }

  playMeet() { this.showMeet(true); }

  closePaddock() {
    this.walk?.close();
    this.walk=null;
  }

  leavePaddock(person) {
    this.crewVoice?.pause();
    this.passenger=person;
    this.closePaddock();
    if(this.meetBack==="garage"){storage.setItem("nightshift-co-driver",person?.id??"solo");if(person)this.showBoarding(person);else this.showVehicle(true);return;}
    if(this.meetBack==="back"){this.syncSetup();this.showJoinedLobby();return;}
    if(!person){this.launchGrid();return;}
    this.showBoarding(person);
  }

  showBoarding(person) {
    this.walk=this.game.openBoardingBay(this.layer,{spec:this.vehicle,color:this.color,person,
      back:()=>this.showMeet(),ready:()=>{this.closePaddock();if(this.meetBack==="garage")this.showVehicle(true);else this.launchGrid();}});
  }

  showMeet(opening = false, walkIn = false) {
    this.game.clearPreview();
    this.closePaddock();
    this.walk=openPaddock(this.layer,{
      game:this.game, map:this.map, opening, back:this.meetBack, returning:walkIn?null:this.passenger, reducedMotion:this.game.reducedMotion,
      audio:()=>this.game.audio.enabled, onRide:person=>this.leavePaddock(person),
      onExit:action=>{
        this.action(action);
        if(this.root.classList.contains("controller-nav"))this.layer.querySelector(".event-featured,.primary")?.focus({preventScroll:true});
      }, onSolo:()=>this.leavePaddock(null), replay:()=>this.playMeet(),
    });
  }

  lapSelector(id) {
    const laps = eventLaps("race",this.raceLaps);
    return `<label class="route-guide-choice">LAPS <select id="${id}">${[1,2,3,4,5].map(n=>
      `<option value="${n}" ${n===laps?"selected":""}>${n} ${n===1?"lap":"laps"}</option>`).join("")}</select></label>`;
  }

  showMaps() {
    this.game.clearPreview();
    const selected = this.map?.id || "neon";
    const pursuit = this.mode.id === "escape";
    const cards = maps
      .map(
        (m) => {
          const preview = coursePreview(m);
          const skipped = pursuit ? preview.getaway.skippedMetres : 0;
          const laps=eventLaps(this.mode.id,this.raceLaps);
          const isRace=this.mode.id==="sprint" || this.mode.id==="race";
          const eventFormat = (route) => {
            if (pursuit) return route === "main" ? "BANK TO PICKUP" : `${m.shortcuts.length} CUTS`;
            if (!isRace) return route === "main" ? `${m.route.length*gatesPerSegment} GATES` : `${m.shortcuts.length} CUTS`;
            const seconds = m.lapPace[route] * laps;
            const approx = Math.floor(seconds/60) + ":" + String(seconds%60).padStart(2,"0");
            return `${laps} ${laps===1?"LAP":"LAPS"} · ≈${approx}`;
          };
          const straight = Math.round(preview.straight / 10) * 10;
          const record = raceRecord(m.id, this.mode.id, this.difficulty, laps);
          const best = this.mode.id === "time" ? districtBest(m.id) : record ? record.at(-1) / 1000 : null;
          return `<button class="map-card map-${m.id} ${selected === m.id ? "selected" : ""}" data-action="choose-map" data-id="${m.id}">
            ${mapArt(m,pursuit)}
            <div class="map-card-copy">
              <span>${esc(m.tag)}</span><h2>${esc(m.name)}</h2>
              <div class="map-facts">
                <b class="plan-main">${((preview.metres-skipped)*laps/1000).toFixed(2)} KM</b>
                <b class="plan-shortcuts">${((preview.cutMetres-skipped)*laps/1000).toFixed(2)} KM</b>
                <span class="plan-main">${eventFormat("main")}</span>
                <span class="plan-shortcuts">${eventFormat("cuts")}</span>
              </div>
              <p class="course-character">${esc(m.character)}</p>
              <small class="course-spec plan-main">${pursuit?`Pickup at ${esc(m.getaway.pickup)}`:`${preview.corners} bends · ${straight} m longest straight`}</small>
              <small class="course-spec plan-shortcuts">${m.shortcuts.length} gravel cuts · ${((preview.metres-preview.cutMetres)/1000).toFixed(2)} km shorter</small>
              ${preview.gravelPercent ? `<small class="surface-note">${preview.gravelPercent}% gravel · Enduro or rally</small>` : ""}
              ${best ? `<small class="map-best">BEST ${time(best)}</small>` : ""}
            </div>
            <i class="map-arrow">↗</i>
          </button>`;
        },
      )
      .join("");
    this.shell(
      `${esc(this.mode.title).toUpperCase()} // ROUTE SELECT`,
      "Choose a district",
      `<div class="map-selector" data-guide="${this.game.guideShortcuts ? "cuts" : "main"}"><div class="map-selector-head"><div><div class="format-controls">${this.mode.id==="race"?this.lapSelector("race-laps"):""}<label class="route-guide-choice">ROUTE GUIDE <select id="route-guide"><option value="main" ${!this.game.guideShortcuts ? "selected" : ""}>Main circuit</option><option value="cuts" ${this.game.guideShortcuts ? "selected" : ""}>Via shortcuts</option></select></label></div><p>Follow the green line. Graded service roads cut distance. Loose desert sections reward dirt tyres.</p></div></div><div class="map-grid-premium">${cards}</div><div class="course-legend" aria-label="Course map legend"><span><i></i>Your route</span><span><i></i>Optional shortcut</span><span><i></i>${pursuit ? "Bank start / H pickup" : "Start / finish"}</span></div></div>`,
      this.mapBack,
    );
  }

  showVehicle(garage = false) {
    this.inGarage = garage;
    if(!garage)this.warmMeet();else{releaseStreetOpening();this.getawayStory.leaveSetup();}
    const driver = this.career.driver;
    const vehicle = this.previewSpec || this.vehicle;
    const owned = driver.owned.includes(vehicle.id);
    const price = vehiclePrice(vehicle);
    const visible = [...vehicles].sort((a,b) => Number(driver.owned.includes(b.id)) - Number(driver.owned.includes(a.id)) || vehiclePrice(a) - vehiclePrice(b)).filter(
      (v) =>
        this.vehicleFilter === "all" ||
        (this.vehicleFilter === "cars"
          ? v.kind === "car"
          : this.vehicleFilter === "bikes"
            ? v.kind === "bike"
            : this.vehicleFilter === "monster"
              ? v.kind === "monster"
              : v.kind === "heavy"),
    );
    const filters = [
      ["all", "ALL"],
      ["cars", "CARS"],
      ["bikes", "BIKES"],
      ["monster", "MONSTER"],
      ["heavy", "ARMORED"],
    ]
      .map(
        ([id, label]) =>
          `<button class="fleet-filter ${this.vehicleFilter === id ? "active" : ""}" data-action="filter-vehicles" data-id="${id}" data-garage="${garage}">${label}</button>`,
      )
      .join("");
    const options = visible
      .map(
        (v) =>
          `<button class="vehicle-chip-premium ${v.id === vehicle.id ? "selected" : ""}" data-action="choose-vehicle" data-id="${v.id}"><span class="vehicle-thumbnail ${v.kind} ${v.profile==="street" ? "thumb-"+v.id : ""}" style="${portraitPosition.get(v.id)}" aria-hidden="true"></span><div><b>${esc(v.name)}</b><small>${esc(v.type)} / ${v.maxSpeed || Math.round(v.top * 3.2)} KM/H</small></div><em>${driver.owned.includes(v.id) ? "Owned" : vehiclePrice(v) + " coins"}</em></button>`,
      )
      .join("");
    const palette = vehiclePaints
      .map(
        (c) =>
          `<button ${owned ? "" : "disabled"} class="swatch swatch-lg ${c === this.color ? "active" : ""}" data-action="color" data-color="${c}" aria-pressed="${c === this.color}" style="--color:${c}" aria-label="Paint ${c}"></button>`,
      )
      .join("");
    const rating = Math.round(
      (vehicle.top +
        vehicle.accel +
        vehicle.handling +
        vehicle.braking +
        vehicle.armor +
        vehicle.boost) /
        6,
    );
    const maxSpeed = vehicle.maxSpeed || Math.round(vehicle.top * 3.2);
    const laps = eventLaps(this.mode.id,this.raceLaps);
    const range = tankRange(vehicle,this.passenger?.id);
    const stops = Math.floor((laps-1)/range);
    const route = (this.map.id==="mesa" || this.game.guideShortcuts) ? (["dirt","rally","monster"].includes(vehicle.profile) ? "Loose-surface tyres" : "Road tyres · less grip on gravel") : "";
    const strategy = this.mode.id==="race" && laps>1 ? (stops ? `${stops} service stop${stops===1?"":"s"} · 5s each` : "Full distance on one tank") : "";
    const briefing = !garage ? [esc(this.map.name),hasStreetMeet(this.mode.id) ? laps+" "+(laps===1?"lap":"laps") : "", route,strategy].filter(Boolean).join(" · ") : esc(vehicle.type);
    const pitChoice = !garage && stops && this.mode.id==="race" ? `<label class="pit-choice"><input id="pit-vignette" type="checkbox" ${this.pitVignette?"checked":""}> Share a kiss at the pit stop</label>` : "";
    this.shell(
      (garage ? "Garage balance" : esc(this.map.name)) + " · " + driver.coins + " coins",
      garage ? "Garage" : "Choose your vehicle",
      `<div class="garage-modern"><div class="garage-hero"><div class="garage-hero-grid"></div><div class="preview-wrap premium-preview"><div id="vehicle-preview"></div><div class="preview-corner preview-corner-a">DRAG TO ROTATE</div><div class="vehicle-floor-lines"></div><div class="vehicle-type">${esc(vehicle.type).toUpperCase()}</div><div class="vehicle-hero-stamp"><small>RATING</small><b>${rating}</b><span>CLASS ${vehicle.kind === "heavy" ? "H" : vehicle.kind === "bike" ? "B" : "A"}</span></div></div></div><aside class="vehicle-info-modern"><div class="vehicle-id-row"><span>VEHICLE ${vehicles.indexOf(vehicle) + 1}/${vehicles.length}</span><b>${vehicle.kind === "heavy" ? "HEAVY" : vehicle.kind === "bike" ? "BIKE" : "CAR"}</b></div><div class="vehicle-name-row"><h2>${esc(vehicle.name)}</h2>${this.game.audio.enabled ? '<button type="button" class="engine-sample" data-action="engine-sample" aria-pressed="false">Hear on track</button>' : ""}</div><p class="vehicle-blurb">${briefing}</p>${!owned ? `<p class="purchase-hint">${driver.coins < price ? (price-driver.coins)+" more coins needed. " : ""}Finish a solo Sprint, Race or Time Trial to earn coins.</p>` : ""}${pitChoice || ""}<div class="stats stats-premium">${stat("MAX KM/H", maxSpeed, "cyan", vehicle.top)}${stat("ACCEL", vehicle.accel)}${stat("HANDLING", vehicle.handling)}${stat("BRAKING", vehicle.braking)}${stat("DURABILITY", vehicle.armor, "pink")}${stat("NITRO", vehicle.boost, "violet")}</div>${!garage ? `<p class="driving-brief">${this.drivingHelp()}</p>` : ""}<div class="garage-control-row"><div><span>PAINT</span><div class="colors-premium">${palette}</div></div>${owned ? `<button class="primary deploy-lg" data-action="${garage ? (this.networked ? "back" : "garage-race-setup") : "start"}">${garage ? (this.networked ? "RETURN TO CREW" : "RACE SETUP") : hasStreetMeet(this.mode.id) ? "START RACE" : "DEPLOY"} <i>→</i></button>` : `<button class="primary deploy-lg" data-action="buy-vehicle" data-id="${vehicle.id}" ${driver.coins < price ? "disabled" : ""}>Buy · ${price} coins</button>`}</div></aside><div class="fleet-dock"><div class="fleet-head"><div><span>FLEET</span><p>Swipe, drag or use the wheel to browse.</p></div><div class="fleet-filters">${garage && !this.networked?'<button data-action="garage-yard">Explore Mercer Yard</button>':""}${filters}</div></div><div class="vehicle-list-premium">${options}</div></div></div>`,
      garage ? (this.networked ? "back" : "home") : "map",
    );
    const host = this.root.querySelector("#vehicle-preview");
    requestAnimationFrame(() => this.game.mountPreview(host, vehicle, owned ? this.color : vehicle.color));
  }

  async joinLobby() {
    const code = this.root.querySelector("#room-code").value.trim() || "NIGHT";
    const name =
      this.root.querySelector("#driver-name").value.trim() || "Driver";
    this.playerName = name;
    this.passenger=passengerById(storage.getItem("nightshift-co-driver")??"mira")??null;
    this.networked = true;
    this.root.querySelector(".lobby-form")?.classList.add("loading");
    try {
      await this.network.connect({
        room: code,
        name,
        passengerId: this.passenger?.id??null,
        vehicle: this.vehicle.name,
        color: this.color,
      });
      this.showJoinedLobby();
    } catch (err) {
      this.toast(err.message);
      this.root.querySelector(".lobby-form")?.classList.remove("loading");
    }
  }

  showLobby() {
    this.game.clearPreview();
    if (this.pagesHosted) {
      this.shell("TIME TRIAL", "Race a friend",
        '<div class="lap-invite"><p>Finish one lap and copy the challenge link from your result. Your friend can open it to race the same district and vehicle.</p><button class="primary" data-action="choose-mode" data-id="time">SET A LAP TIME <i>→</i></button></div>');
      return;
    }
    this.shell(
      "LOCAL NETWORK // UP TO 4 DRIVERS",
      "Start a crew",
      `<div class="lobby-form"><label>DRIVER CALLSIGN<input id="driver-name" maxlength="14" value="${esc(this.playerName)}"></label><label>LOBBY CODE<input id="room-code" maxlength="8" value="NIGHT"></label><button class="primary" data-action="join">CONNECT <i>→</i></button><p>Share this code with drivers on the same network. The host machine runs the lobby server.</p></div>`,
      "home",
    );
  }

  crewSetup() {
    if (this.network.host !== this.network.id)
      return "<p>The host chooses the route and mode. You can change your vehicle while waiting.</p>";
    const options=(items,selected,label)=>items.map(item=>
      `<option value="${item.id}" ${item.id===selected?'selected':''}>${esc(item[label])}</option>`).join('');
    return `<label>ROUTE<select id="lobby-map">${options(maps,this.map.id,'name')}</select></label><label>MODE<select id="lobby-mode">${options(modes,this.mode.id,'title')}</select></label>${this.mode.id==='race'?this.lapSelector('lobby-laps'):''}`;
  }

  showJoinedLobby() {
    this.game.clearPreview();
    const players = this.network.players;
    this.shell(
      `LOBBY // ${this.network.room}`,
      "Crew assembled",
      `<div class="lobby-view"><div class="crew-lobby-party" aria-hidden="true" style="background-image:url('${meetPoster}')"></div><div id="player-slots">${this.playerSlots(players)}</div><div class="lobby-controls"><p>Connected drivers sync vehicle positions and race state over this local network. The first connected driver is the crew host.</p><div id="crew-setup" class="settings" data-host="${esc(this.network.host||'')}">${this.crewSetup()}</div><button class="secondary" data-action="lobby-meet">Street meet${this.passenger ? " · " + this.passenger.name : ""}</button><button class="secondary" data-action="garage">CHANGE VEHICLE</button><button class="primary" data-action="lobby-start" ${this.network.host===this.network.id?'':'disabled'}>${this.network.host===this.network.id?'START LAN RACE':'WAITING FOR HOST'} <i>→</i></button></div></div>`,
      "home",
    );
    this.network.on = (msg) => {
      if (msg.type === "players") {
        this.network.players = msg.players;
        const slots = this.root.querySelector("#player-slots");
        if (slots) slots.innerHTML = this.playerSlots(msg.players);
        const start=this.root.querySelector('[data-action="lobby-start"]');
        if(start) { start.disabled=this.network.host!==this.network.id; start.textContent=start.disabled?'WAITING FOR HOST':'START LAN RACE →'; }
        const setup=this.root.querySelector('#crew-setup');
        if(setup && setup.dataset.host!==this.network.host) {
          setup.innerHTML=this.crewSetup();setup.dataset.host=this.network.host;
        }
        if(this.game.running) this.game.setRemotePlayers(msg.players);
      }
      if (msg.type === "position") this.game.remotePosition(msg.id, msg.data);
      if (msg.type === "event" && msg.event?.type === "finish") {
        if (msg.id !== this.network.id) this.game.remoteFinish(msg.event, msg.id);
        this.toast(`${msg.event.title} — ${msg.event.time.toFixed(2)}s`);
      }
      if (
        msg.type === "start" &&
        msg.state.phase === "countdown" &&
        (!this.game.running || this.game.phase==="finished")
      ) {
        this.map = maps.find((m) => m.id === msg.state.map) || this.map;
        this.mode = modes.find((m) => m.id === msg.state.mode) || this.mode;
        this.raceLaps = eventLaps(this.mode.id,msg.state.laps);
        this.start(true, true);
      }
      if (msg.type === "error") this.toast(msg.message);
      if (msg.type === "closed") {
        this.networked=false;
        if(this.game.config) this.game.config.network=null;
        this.toast("Crew connection closed. You can continue offline or return home.");
      }
    };
  }

  playerSlots(players) {
    const filled = players.map(
      (p, i) =>
        `<div class="player-slot"><span>0${i + 1}</span><div class="player-dot" style="--color:${/^#[0-9a-f]{6}$/i.test(p.color)?p.color:'#ffffff'}"></div><b>${esc(p.name)}</b><small>${esc(p.vehicle)}</small></div>`,
    );
    while (filled.length < 4)
      filled.push(
        `<div class="player-slot empty"><span>0${filled.length + 1}</span><b>WAITING FOR DRIVER</b></div>`,
      );
    return filled.join("");
  }
  syncSetup() {
    if (this.networked)
      this.network.updateSetup({
        passengerId: this.passenger?.id??null,
        vehicle: this.vehicle.name,
        color: this.color,
        ready: true,
      });
  }
  launchSolo() {
    this.cancelEngineSample?.();
    if(this.cancelIntro) return;
    this.afterDrive?.close();this.afterDrive=null;
    if(this.networked || !hasStreetMeet(this.mode.id))return this.beginPreparedRace();
    this.game.clearPreview();
    this.game.warmCourse(this.map,this.mode.id).catch(()=>{});
    this.playRaceMeet();
  }
  playRaceMeet() {
    this.passenger=null;
    this.game.warmGrid(this.vehicle);
    const film=playStreetFilm(this.layer,{kind:"party",district:this.map,spec:this.vehicle,color:this.color,person:this.passenger,frameRate:this.game.targetFPS,
      compact:this.game.lowPower,balanced:this.game.qualityMode==="balanced",reducedMotion:this.game.reducedMotion,audio:()=>this.game.audio.enabled,
      onSetReady:()=>this.game.prepareGrid(this.raceConfig()),
      onDeparture:()=>this.game.prepareGrid(this.raceConfig(),true),
      onPassenger:chosen=>{this.passenger=chosen;storage.setItem("nightshift-co-driver",chosen?.id??"solo");},
      walkYard:(atPartner=false)=>{if(this.game.stagedGrid)this.game.stop();this.pubFilm=null;this.cancelIntro=null;this.showMeet(false,!atPartner);},
      done:()=>{this.pubFilm=null;this.cancelIntro=null;return this.beginPreparedRace();}});
    this.pubFilm=film;
    this.cancelIntro=()=>{film.close();this.pubFilm=null;if(this.game.stagedGrid)this.game.stop();};
  }
  raceConfig(flagDropped=false) {
    return {
      flagDropped,mode: this.mode,
      map: this.map,
      vehicle: this.vehicle,
      color: this.color,
      difficulty: this.difficulty,
      laps: eventLaps(this.mode.id,this.raceLaps),
      pitVignette: this.pitVignette,
      passengerId: hasStreetMeet(this.mode.id) ? this.passenger?.id : null,
      networked: this.networked,
      network: this.networked ? this.network : null,
    };
  }

  beginPreparedRace(flagDropped=false) {
    if(this.mode.id==="escape" && !this.networked)this.getawayStory.warmOpening(this.game);
    const compact=!this.networked && (this.game.qualityMode==="battery" || matchMedia("(pointer: coarse)").matches);
    if(compact && !this.game.stagedGrid && !(flagDropped && this.game.courseReady(this.map,this.mode.id)))return this.loadAndStart(false,false,flagDropped);
    return this.start(false,false,flagDropped);
  }
  launchGrid() {
    this.game.clearPreview();
    this.beginPreparedRace();
  }
  loadAndStart(lan=false,remoteStart=false,flagDropped=false) {
    this.hud.hidden=true;
    this.layer.innerHTML='<section class="boot-screen" aria-live="polite"><h1>LET’S RACE <span>BABY</span></h1><div class="boot-line"><i></i></div><small>Loading '+esc(this.map.name)+'</small><button data-action="home">MAIN MENU</button></section>';
    const loading=this.layer.firstElementChild;
    // Give the tap and the loading frame back to the browser before building a district or compiling shaders.
    const painted=new Promise(resolve=>requestAnimationFrame(()=>setTimeout(resolve,0)));
    return painted.then(()=>{
      if(!loading.isConnected)return;
      this.game.clearPreview();
      return this.game.warmCourse(this.map,this.mode.id);
    }).then(()=>{
      if(loading.isConnected)return this.start(lan,remoteStart,flagDropped);
    }).catch(()=>{
      if(loading.isConnected){this.exitToHome();this.toast("The course could not load. Check your connection and try again.");}
    });
  }
  start(lan = false, remoteStart = false, flagDropped = false) {
    this.cancelEngineSample?.();
    this.closePaddock();
    this.afterDrive?.close();this.afterDrive=null;
    this.crewVoice?.pause();
    lan=lan || (this.networked && !!this.network.id);
    if (lan) {
      this.networked = true;
      if (!remoteStart) {
        if(this.network.host!==this.network.id) { this.toast("The crew host starts the race."); return; }
        this.network.send({
          type: "start",
          mode: this.mode.id,
          map: this.map.id,
          laps: eventLaps(this.mode.id,this.raceLaps),
        });
        return; // All clients start from the same server acknowledgement.
      }
    }
    if (!this.game.courseReady(this.map,this.mode.id)) return this.loadAndStart(lan,remoteStart,flagDropped);
    this.releaseDriving?.();
    this.game.clearPreview();
    this.layer.innerHTML='<section class="boot-screen" role="status"><div class="boot-line"><i></i></div><small>Preparing '+esc(this.map.name)+'</small><button data-action="home">MAIN MENU</button></section>';
    const loading=this.layer.firstElementChild;
    this.root.querySelector(".pause-overlay")?.remove();
    this.updateService(0);
    this.stopsSeen=0;
    this.getawayStory.clear(this.mode.id==="escape" && !lan);
    if(eventLaps(this.mode.id,this.raceLaps)>tankRange(this.vehicle,this.passenger?.id))warmPit(this.vehicle.kind,this.pitVignette && this.passenger);
    this.announcedLap = 1;
    this.shownDare = null;
    this.lastPassengerCall=null;this.passengerCaption.hidden=true;
    if(this.passenger && hasStreetMeet(this.mode.id) && this.game.audio.enabled){
      warmVoice(this.passenger.id+"-pass-1");
      if(this.vehicle.kind==="bike")warmVoice(this.passenger.id+"-boost");
    }
    this.resumeDareVoice = false;
    this.darePanel.hidden = true;
    this.hud.dataset.district = this.map.id;
    this.hud.dataset.mode = this.mode.id;
    this.hud.dataset.racing = ["race", "sprint"].includes(this.mode.id);
    this.hud.querySelector(".touch-weapons").hidden=!this.vehicle.armed;
    this.hud.querySelector('[data-drive="KeyS"]').setAttribute("aria-label",this.vehicle.kind==="bike"?"Brake and walk the bike back":"Brake and reverse");
    this.hud.style.setProperty("--lap-step",(100/eventLaps(this.mode.id,this.raceLaps))+"%");
    const mapCaption=this.hud.querySelector(".mini-wrap > span");
    mapCaption.textContent=this.game.guideShortcuts?"VIA SHORTCUTS":"MAIN CIRCUIT";
    this.mini.setAttribute("aria-label",this.map.name+" course map, "+(this.game.guideShortcuts?"via shortcuts":"main circuit"));
    this.hud.querySelector(".objective-stack").append(this.raceState);
    this.hud.hidden = true;
    this.root.classList.toggle("manual-gas", !this.game.autoAccelerate);
    this.runTicket = runId();
    const started = this.game.start(this.raceConfig(flagDropped));
    this.game.touch.active = matchMedia("(pointer: coarse)").matches;
    return started.then(()=>{
      if(!loading.isConnected || !this.game.running)return;
      if(this.networked)this.game.setRemotePlayers(this.network.players);
      loading.remove();this.hud.hidden=false;
      this.updateHUD(this.game.hudState());
      this.warmFinishDuringRace=!this.networked && hasStreetMeet(this.mode.id);
    }).catch(error => {
      console.error("Let’s Race Baby course startup failed", error);
      this.exitToHome();
      this.toast("The course could not start. Please retry.");
    });
  }
  exitToHome() {
    releaseStreetFinish();
    this.getawayStory.clear();
    this.afterDrive?.close();this.afterDrive=null;
    this.updateService(0);
    this.leaveDaily();
    const leavingInvite = this.layer.querySelector('[data-action="take-challenge"]') || this.lapTarget?.hash === location.hash;
    if (leavingInvite) {
      try { history.replaceState(history.state, "", location.pathname + location.search); }
      catch { /* The menu still works in embeds that restrict browser history. */ }
    }
    this.lapTarget = null;
    this.routeMap = null;
    this.releaseDriving?.();
    this.game.stop();
    this.root.querySelector(".pause-overlay")?.remove();
    this.network.close();
    this.networked = false;
    document.exitFullscreen?.().catch(() => {});
    if (leavingInvite) this.showHome();
    else this.openEntry();
  }
  graphicsOptions() {
    return Object.entries(QUALITY_LABELS).map(([id,label]) =>
      `<option value="${id}" ${this.game.qualityChoice === id ? "selected" : ""}>${label}</option>`
    ).join("");
  }
  graphicsHelp() {
    const profile = QUALITY_LABELS[this.game.qualityMode].split(" · ")[0].toLowerCase();
    const prefix = this.game.qualityChoice === "auto" ? "This device starts on " + profile + ". " : "";
    return prefix + "Battery saver limits resolution and roadside density. High fidelity draws the full district to the longest distance.";
  }
  showSettings() {
    this.game.clearPreview();
    const levels = ["easy", "medium", "hard"]
      .map(
        (d) =>
          `<button class="${this.difficulty === d ? "active" : ""}" data-action="difficulty" data-id="${d}">${d.toUpperCase()}</button>`,
      )
      .join("");
    const profiles = this.graphicsOptions();
    this.shell(
      "Driving preferences",
      "Settings",
      `<div class="settings settings-modern"><label>GRAPHICS<select id="quality-mode" aria-describedby="graphics-help">${profiles}</select><small id="graphics-help">${this.graphicsHelp()}</small></label><label>AI DIFFICULTY<span class="difficulty-row">${levels}</span></label><label>PHONE STEERING<select id="touch-steering-mode"><option value="arrows" ${this.root.dataset.steering!=="analog"?"selected":""}>Left and right buttons</option><option value="analog" ${this.root.dataset.steering==="analog"?"selected":""}>Analog thumb slider</option></select><small>The slider centres when you lift your thumb.</small></label><label class="setting-toggle"><span>AUTO ACCELERATE<small>On touchscreens, focus on steering. Braking cuts the throttle. Drifting feathers it.</small></span><input type="checkbox" id="auto-accelerate" ${this.game.autoAccelerate ? "checked" : ""}></label><label class="setting-toggle"><span>TIME TRIAL GHOST<small>Race your fastest recorded lap in each district.</small></span><input type="checkbox" id="pace-ghost" ${storage.getItem("nightshift-ghost") !== "false" ? "checked" : ""}></label><label class="setting-toggle"><span>REDUCED CAMERA MOTION<small>Steady field of view and no impact shake.</small></span><input type="checkbox" id="reduced-motion" ${this.game.reducedMotion ? "checked" : ""}></label><label class="setting-toggle"><span>GAME AUDIO<small>Engines, effects and co-driver voices.</small></span><input type="checkbox" id="audio-enabled" ${this.game.audio.enabled ? "checked" : ""}></label><p><a href="credits.html" target="_blank" rel="noopener">Model credits &amp; licenses</a></p><div class="control-reference"><span>DESKTOP</span><p>WASD / arrows · steer & drive<br>Space · drift &nbsp; Shift · nitro<br>F · gun &nbsp; R · rocket &nbsp; C · look back &nbsp; Esc · pause</p><span>CONTROLLER</span><p>D-pad / left stick · navigate or steer<br>A · choose or cycle an option &nbsp; B · back<br>RT / LT · gas / brake &nbsp; X · drift &nbsp; RB · nitro<br>LB · gun &nbsp; Y · rocket &nbsp; right stick click · look back &nbsp; Start · pause</p><span>PHONE</span><p>Steer with your left thumb. Use drift, brake and nitro with your right. Hold the mirror to look behind.</p></div></div>`,
    );
  }

  bindDriving() {
    this.root.addEventListener("change", (e) => {
      if (this.network.host===this.network.id) {
        if(e.target.id==='lobby-map') this.map=maps.find(m=>m.id===e.target.value)||this.map;
        if(e.target.id==='lobby-mode') {
          this.mode=modes.find(m=>m.id===e.target.value)||this.mode;
          this.layer.querySelector("#crew-setup").innerHTML=this.crewSetup();
          this.layer.querySelector("#lobby-mode").focus();
        }
        if(e.target.id==="lobby-laps") this.raceLaps=eventLaps("race",Number(e.target.value));
      }
      if (e.target.id === "pit-vignette") this.pitVignette=e.target.checked;
      if (e.target.id === "race-laps") {
        this.raceLaps=eventLaps("race",Number(e.target.value)); this.showMaps();
        this.layer.querySelector("#race-laps").focus({preventScroll:true});
      }
      if (e.target.id === "route-guide") {
        this.game.guideShortcuts = e.target.value === "cuts";
        storage.setItem("nightshift-guide-cuts", String(this.game.guideShortcuts));
        this.layer.querySelector(".map-selector").dataset.guide = e.target.value;
      }
      if (e.target.id === "quality-mode" || e.target.id === "pause-graphics") {
        this.game.applyQuality(e.target.value);
        const help=this.layer.querySelector("#graphics-help");
        if (help) help.textContent = this.graphicsHelp();
        const summary=this.root.querySelector(".pause-graphics summary");
        if (summary) summary.textContent = "Graphics · " + QUALITY_LABELS[this.game.qualityMode].split(" · ")[0].toLowerCase();
        this.toast("Graphics setting saved");
      }
      if(e.target.id==="touch-steering-mode"){
        this.releaseDriving?.();
        this.root.dataset.steering=e.target.value==="analog"?"analog":"arrows";
        storage.setItem("apex-alibi-touch-steering",this.root.dataset.steering);
      }
      if (e.target.id === "auto-accelerate") {
        this.game.autoAccelerate = e.target.checked;
        storage.setItem("nightshift-auto", e.target.checked);
        this.root.classList.toggle("manual-gas", !e.target.checked);
      }
      if (e.target.id === "pace-ghost") storage.setItem("nightshift-ghost", e.target.checked);
      if (e.target.id === "reduced-motion") {
        this.game.setReducedMotion(e.target.checked);
        document.documentElement.classList.toggle('reduced-motion',e.target.checked);
        storage.setItem("nightshift-reduced-motion", e.target.checked);
      }
      if (e.target.id === "audio-enabled")
        this.game.audio.setEnabled(e.target.checked);
    });
    const centreThumb=bindThumbSteering(this.root.querySelector(".thumb-axis"),this.game);
    const held = new Map();
    const steeringPointers = new Set();
    const press = (pointerId, button) => {
      const previous = held.get(pointerId);
      if (previous === button) return;
      held.delete(pointerId);
      if (previous && ![...held.values()].includes(previous)) {
        previous.classList.remove("held");
        this.game.touch[previous.dataset.drive] = false;
      }
      if (button) {
        held.set(pointerId, button);
        button.classList.add("held");
        this.game.touch[button.dataset.drive] = true;
      }
    };
    const release = (event) => {
      steeringPointers.delete(event.pointerId);
      press(event.pointerId, null);
    };
    this.releaseDriving = () => {
      centreThumb();
      for (const button of held.values()) {
        button.classList.remove("held");
        this.game.touch[button.dataset.drive] = false;
      }
      held.clear();
      steeringPointers.clear();
    };
    addEventListener("blur", this.releaseDriving);
    document.addEventListener("visibilitychange", () => {
      if (document.hidden) { this.releaseDriving(); this.crewVoice?.pause(); }
    });
    this.root.addEventListener("pointerdown", (e) => {
      const button = e.target.closest("[data-drive]");
      if (!button || !this.game.running || this.game.paused) return;
      e.preventDefault();
      button.setPointerCapture(e.pointerId);
      if (e.pointerType === "touch" && button.closest(".touch-steering")) steeringPointers.add(e.pointerId);
      if(e.pointerType!=="mouse" || button.closest(".touch-controls"))this.game.touch.active=true;
      press(e.pointerId, button);
    });
    this.root.addEventListener("pointermove", (e) => {
      if (!steeringPointers.has(e.pointerId)) return;
      // Capture keeps the gesture alive when the thumb passes between arrows.
      const underThumb = document.elementFromPoint(e.clientX, e.clientY);
      press(e.pointerId, underThumb?.closest(".touch-steering [data-drive]") ?? null);
    });
    for (const type of ["pointerup", "pointercancel", "lostpointercapture"])
      this.root.addEventListener(type, release);
    this.root.addEventListener("contextmenu", (e) => {
      if (e.target.closest(".touch-controls")) e.preventDefault();
    });
  }

  showCountdown(value) {
    const node = this.root.querySelector("#countdown");
    this.hud.toggleAttribute("data-grid-start",!!this.game.startGrid && !!value);
    node.textContent = value;
    node.classList.toggle("visible", !!value);
    node.classList.toggle("go", value === "GO!");
  }
  drivingHelp() {
    if(this.game.readGamepad?.())return "Hold RB for nitro · Steer + X to drift and recharge";
    if(matchMedia("(pointer: coarse)").matches)return "Hold NITRO to boost · Steer + DRIFT to recharge";
    return "Hold Shift for nitro · Steer + Space to drift and recharge";
  }

  setRunning(running) {
    if(!running)this.photoMode?.close();
    if (!running) { this.hud.hidden = true; this.routeMap = null; this.updateService(0); }
  }
  updateService(seconds,player) {
    if (!seconds) {
      if (!this.service.hidden) {
        this.pitScene?.close();this.pitScene=null;this.service.hidden=true;
      }
      return;
    }
    const arriving=pullingIntoPit(player?.pit);
    const phase=arriving?"entry":"service";
    if (this.service.hidden || this.service.dataset.phase!==phase) {
      this.service.hidden=false;this.service.dataset.phase=phase;
      this.service.querySelector(".pit-clock span").textContent=arriving?"Pit lane":"Service stop";
      this.service.querySelector(".pit-clock small").textContent=arriving?"Pulling in":"Refuelling";
      if(!arriving){
        this.stopsSeen=(this.stopsSeen||0)+1;
        const live=player===this.game.player && player?.mesh?.userData.rider
          ?this.game.openBikeService(this.pitVignette && !!this.passenger,this.stopsSeen):null;
        this.pitScene=openPitScene(this.service,{live,vehicle:this.vehicle,health:player?.health??100,
          number:this.stopsSeen, passenger:this.passenger,kiss:this.pitVignette,reducedMotion:this.game.reducedMotion,audio:()=>this.game.audio.enabled});
      }
    }
    this.pitScene?.update(seconds);
    this.service.querySelector(".pit-clock strong").textContent=arriving?"":seconds.toFixed(1)+" s";
  }

  updateDare(dare, servicing) {
    this.darePanel.hidden = !dare || dare.state === "waiting" || servicing ||
      (dare.state !== "active" && dare.notice <= 0);
    if (this.darePanel.hidden) return;
    const person = passengerById(dare.id);
    if (this.shownDare !== dare || this.darePanel.dataset.state !== dare.state) {
      this.shownDare = dare;
      this.darePanel.dataset.state = dare.state;
      const label = dare.state === "active" ? "Dare" : dare.state === "made" ? "Dare made" : "Dare missed";
      this.darePanel.firstElementChild.textContent = person.name + " · " + label;
      this.darePanel.lastElementChild.textContent = person.name + ". " +
        (dare.state === "active" ? dare.script.prompt : label);
      if (dare.state === "active") this.crewVoice = playCrewVoice(person, "dare", this.game.audio.enabled, this.crewVoice);
    }
    const caption = this.darePanel.children[1], text = dare.progressLabel();
    if (caption.textContent !== text) caption.textContent = text;
  }
  updateHUD(s) {
    if (this.hud.hidden) return;
    if(this.warmFinishDuringRace && this.game.phase==="play" && this.game.elapsed>1.5){
      this.warmFinishDuringRace=false;
      prepareStreetFinish({spec:this.vehicle,color:this.color,person:this.passenger,district:this.map,
        compact:this.game.lowPower,balanced:this.game.qualityMode==="balanced",reducedMotion:this.game.reducedMotion});
    }
    if(this.game.getaway)this.getawayStory.update(this.game,s.dispatch);
    this.updateService(s.serviceRemaining,s.player);
    this.updateDare(s.dare, !!s.serviceRemaining);
    const call=s.passengerCall;
    if(call!==this.lastPassengerCall){
      this.lastPassengerCall=call;this.passengerCaption.hidden=!call;
      if(call){
        this.passengerCaption.textContent=(this.passenger?.name??"Passenger")+" — "+call.text;
        this.crewVoice=playVoice(call.stem,this.game.audio.enabled,this.crewVoice);
        if(this.game.audio.enabled)warmVoice(call.upcoming);
      }
    }
    const driver=s.player;
    this.nitroLabel.textContent=driver.boosting?"BOOSTING":"NITRO";
    const skill=driver.pickupNotice>0 ? (driver.lastRefill ? "NITRO +"+driver.lastRefill+"%" : "NITRO FULL") :
      driver.passNotice>0 ? (driver.passRefill?"CLEAN PASS +"+driver.passRefill+"%":"CLEAN PASS") :
      driver.driftMetres>=3 ? "DRIFT "+Math.round(driver.driftMetres)+" m" :
      driver.driftNotice>0 ? "DRIFT "+driver.lastDrift+" m" : driver.boosting ? "NITRO BOOST" : "";
    this.driveNote.hidden=!skill || !!s.serviceRemaining;
    if(this.driveNote.textContent!==skill)this.driveNote.textContent=skill;
    this.hud.classList.toggle("nitro-active",!!driver.boosting);
    const mirror=this.hud.querySelector(".rear-view");
    mirror.setAttribute("aria-pressed",String(!!s.lookingBack));
    mirror.dataset.proximity=s.patrolSide||"";
    const pursuit = this.mode.id === "escape";
    const racing = ["race", "sprint"].includes(this.mode.id);
    const laps = s.lapGoal ?? eventLaps(this.mode.id,this.raceLaps);
    if (this.mode.id==="race" && s.lap>this.announcedLap && s.lap<=laps) {
      this.announcedLap=s.lap;
      this.toast(s.lap===laps ? "Final lap · next time across the stripe is the finish" : `Lap ${s.lap} of ${laps}`);
    }
    this.root.querySelector("#speed").textContent = String(s.speed).padStart(
      3,
      "0",
    );
    const gauge = s.gearing;
    if (gauge) {
      this.root.querySelector("#current-gear").textContent = gauge.display;
      this.root.querySelector(".shift-lights").style.setProperty("--revs", Math.min(1, gauge.fraction) * 100 + "%");
    }
    this.root.querySelector("#nitro").style.width = `${s.boost}%`;
    this.root.querySelector("#nitro-text").textContent = Math.round(s.boost);
    this.root.querySelector("#health").style.width = `${s.health}%`;
    this.root.querySelector("#health-text").textContent = Math.round(s.health);
    this.hud.classList.toggle("low-integrity", s.health < 30);
    this.hud.classList.toggle("air-wound", !!s.airWound);
    this.hud.classList.toggle("bike-down", !!s.falling);
    this.root.querySelector("#timer").textContent = time(s.time);
    const pace = this.root.querySelector("#pace-note");
    const split = s.pace?.lastSplit;
    const showSplit = split && s.time - split.seconds < 4;
    pace.hidden = !s.pace?.best;
    pace.dataset.ahead = showSplit ? String(split.delta < 0) : "";
    pace.textContent = showSplit ? "G" + split.index + "  " + signedSeconds(split.delta) + " VS PACE"
      : s.pace?.reference ? "PACE " + time(s.pace.reference.duration / 1000)
      : s.pace?.best ? "BEST " + time(s.pace.best) : "";
    if (s.raceTiming) {
      const sector = s.raceTiming.latest;
      const recent = sector && s.time - sector.at < 5;
      pace.hidden = !recent && s.raceTiming.best == null;
      pace.dataset.ahead = recent && sector.delta != null ? String(sector.delta < 0) : "";
      pace.textContent = recent
        ? "S" + sector.sector + " " + time(sector.duration) + (sector.delta == null ? "" : " · " + signedSeconds(sector.delta))
        : s.raceTiming.best != null ? "BEST " + time(s.raceTiming.best / 1000) : "";
      if (!recent && s.raceGap && (s.raceTiming.best == null || Math.floor(s.time / 6) % 2 === 0)) {
        const {metres, leading} = s.raceGap;
        const distance = metres >= 1000 ? (metres / 1000).toFixed(1) + " KM" : metres + " M";
        pace.hidden = false;
        pace.dataset.ahead = String(leading);
        pace.textContent = metres < 5 ? "SIDE BY SIDE" : distance + (leading ? " LEAD" : " TO P" + (s.rank - 1));
      }
    }
    if (this.lapTarget && !this.lapTarget.previousLayout) {
      pace.hidden = false;
      if (showSplit) {
        pace.textContent = "G" + split.index + " " + signedSeconds(split.delta) + " VS YOUR BEST";
      } else {
        pace.dataset.ahead = "";
        pace.textContent = "TARGET " + time(this.lapTarget.ticks / 100);
      }
    }
    this.root.querySelector("#position").textContent =
      racing
        ? `${s.rank} / ${s.fieldSize} • LAP ${Math.min(s.lap, laps)} / ${laps}`
        : pursuit
          ? "ESCAPE RUN"
          : this.mode.id === "cruise" ? "FREE DRIVE" : "TIME TRIAL";
    this.root.querySelector("#checkpoint").textContent = pursuit
      ? (s.pickupDistance >= 1000 ? (s.pickupDistance/1000).toFixed(1)+" KM" : 5*Math.ceil(s.pickupDistance/5)+" M")+" TO PICKUP"
      : `CHECKPOINT ${s.next} / ${s.total}`;
    const instruction = this.root.querySelector("#drive-state");
    instruction.textContent = s.cue?.label || "HOLD THE LINE";
    instruction.classList.toggle("braking-cue", Boolean(s.cue?.braking));
    const braking = Boolean(s.cue?.braking);
    const detail = s.cue?.detail || `CHECKPOINT ${s.next} / ${s.total}`;
    this.root.querySelector("#drive-detail").textContent=detail.replace(/ · GATE \d+$/, "").replace(/(\d+)M\b/g,"$1 m");
    const section = s.player.courseSection ?? 0;
    const street = s.player.roadBranch?.label || s.map.streets.findLast(([first])=>section >= first)?.[1] || s.map.name;
    const label = instruction.textContent;
    const direction = maneuverIcon(label);
    if (this.navigator.dataset.maneuver !== direction) {
      this.navigator.dataset.maneuver = direction;
      this.navigatorIcon.setAttribute("d", maneuverPaths[direction]);
    }
    this.navigator.classList.toggle("turn-left", label.includes("LEFT"));
    this.navigator.classList.toggle("caution", braking || direction === "wrong");
    this.navigatorPlace.textContent = street;
    this.advisorySpeed.hidden = !(braking && s.cue.targetKph);
    if (!this.advisorySpeed.hidden) this.advisorySpeed.textContent = "Entry " + s.cue.targetKph + " km/h";
    this.root.querySelector("#objective").textContent=s.winnerAhead?"LEADER FINISHED":pursuit?"REACH EXTRACTION":
      this.daily?"DAILY TIME TRIAL":s.map.name.toUpperCase();
    if (this.lastWanted !== s.wanted) {
      this.root.querySelector("#wanted").innerHTML = s.wanted
        ? `<small aria-label="Wanted level ${s.wanted} of 5">WANTED</small>${"<i>★</i>".repeat(s.wanted)}<small class="pursuit-gap"></small>`
        : "";
      this.lastWanted = s.wanted;
    }
    if (s.wanted) this.root.querySelector(".pursuit-gap").textContent = s.pursuitNote;
    const routeProgress = this.root.querySelector("#route-progress");
    if (routeProgress)
      routeProgress.style.width = `${s.progress * 100}%`;
    this.drawMap(s);
  }
  mapBackground(world, width, height) {
    if (this.routeMap?.world === world && this.routeMap.canvas.width === width && this.routeMap.canvas.height === height) return this.routeMap;
    const paths = [world.samples, ...world.shortcutRoads.map((road) => road.points)];
    let left=Infinity,right=-Infinity,top=Infinity,bottom=-Infinity;
    for (const path of paths) for (const p of path) {
      left=Math.min(left,p.x); right=Math.max(right,p.x);
      top=Math.min(top,p.z); bottom=Math.max(bottom,p.z);
    }
    const scale=Math.min((width-16)/(right-left),(height-16)/(bottom-top));
    const ox=(width-(right+left)*scale)/2, oy=(height-(bottom+top)*scale)/2;
    const canvas = document.createElement("canvas");
    canvas.width = width; canvas.height = height;
    const ctx = canvas.getContext("2d");
    ctx.fillStyle = "rgba(7,11,19,.82)";
    ctx.fillRect(0, 0, width, height);
    ctx.lineJoin = "round";
    paths.forEach((path, index) => {
      ctx.beginPath();
      path.forEach((p, i) => {
        const x = ox + p.x * scale, y = oy + p.z * scale;
        if (!i) ctx.moveTo(x, y); else ctx.lineTo(x, y);
      });
      if (!index) ctx.closePath();
      ctx.setLineDash(index ? [2, 3] : []);
      ctx.lineWidth = index ? 1.2 : 3; ctx.strokeStyle = index ? "#a6adba" : "#63788b"; ctx.stroke();
    });
    // A short cased span breaks the lower road on the map. Flat junctions
    // retain their connected lines, so a crossing never advertises a turn.
    ctx.setLineDash([]);
    for (const bridge of mapOverpasses(world.samples, world.shortcutRoads)) {
      ctx.save();
      ctx.translate(ox + bridge.x * scale, oy + bridge.z * scale);
      ctx.rotate(bridge.angle);
      ctx.fillStyle = "#101720";
      ctx.fillRect(-3.5,-2.5,7,5);
      ctx.fillStyle = "#b3bfcb";
      ctx.fillRect(-3.5,-1.25,7,2.5);
      ctx.restore();
    }
    this.routeMap = { world, canvas, scale, ox, oy };
    return this.routeMap;
  }
  drawMap(s) {
    const c = this.mini, ctx = c.getContext("2d"), world = this.game.world;
    const { canvas, scale, ox, oy } = this.mapBackground(world, c.width, c.height);
    ctx.clearRect(0, 0, c.width, c.height);
    ctx.drawImage(canvas, 0, 0);
    const cut = s.player.cut;
    const fork = !cut && s.player.guidedFork;
    const entering = fork && !fork.arriving;
    const branch = cut || (entering ? fork : null);
    const target = branch ? branch.road.points[shortcutMarkerIndex(branch.road, branch.gate)] : world.gatePosition(s.targetIndex);
    const car = s.player.mesh.position;
    ctx.beginPath(); ctx.moveTo(ox + car.x * scale, oy + car.z * scale);
    const trace = (p) => ctx.lineTo(ox + p.x * scale, oy + p.z * scale);
    const samples = world.samples;
    const stride = samples.length / world.route.length;
    const traceBranch = (road, first) => {
      for (let i = first; i < road.points.length; i++) trace(road.points[i]);
      const merge = world.authorSegmentToRouteIndex(road.to) * stride;
      for (let i = 1; i <= stride * 2; i++) trace(samples[(merge + i) % samples.length]);
    };
    if (branch) {
      traceBranch(branch.road, branch.gate);
    } else {
      const end = (s.targetIndex || world.route.length) * stride;
      let closest = end, best = Infinity;
      const last = s.targetIndex === 0 ? end + world.finishSamples : end;
      for (let i = end - stride; i <= last; i++) {
        const distance = car.distanceToSquared(samples[i % samples.length]);
        if (distance < best) { best = distance; closest = i; }
      }
      const limit = fork?.arriving ? fork.entry * stride : s.targetIndex === 0 && this.game.finalLap() ? last - 1 : end + 3 * stride;
      for (let i = closest; i <= limit; i++) trace(samples[i % samples.length]);
      if (s.targetIndex === 0 && this.game.finalLap()) trace(world.finishLine);
      if (fork?.arriving) traceBranch(fork.road, 1);
    }
    ctx.strokeStyle = "#65ffcb"; ctx.lineWidth = 3.5; ctx.lineJoin = "round"; ctx.stroke();
    const start = world.finishLine;
    ctx.fillStyle = "#fff"; ctx.fillRect(ox + start.x * scale - 2, oy + start.z * scale - 2, 4, 4);
    ctx.beginPath(); ctx.arc(ox + target.x * scale, oy + target.z * scale, 4, 0, Math.PI * 2);
    ctx.fillStyle = "#fff"; ctx.fill(); ctx.strokeStyle = "#43e5ae"; ctx.lineWidth = 1.5; ctx.stroke();
    if (s.cue?.braking && s.cue.apex) {
      const bend = s.cue.apex;
      ctx.beginPath(); ctx.arc(ox + bend.x * scale, oy + bend.z * scale, 6, 0, Math.PI * 2);
      ctx.strokeStyle = "#ffbd62"; ctx.lineWidth = 2; ctx.stroke();
    }
    ctx.fillStyle="#76f4ff";
    for(const cell of this.game.bottles?.items||[]) {
      if(cell.lap===s.player.lap)continue;
      const x=ox+cell.x*scale,y=oy+cell.z*scale;
      ctx.fillRect(Math.round(x)-1,Math.round(y)-1,3,3);
    }
    if (this.game.getaway) {
      ctx.fillStyle="#ffac50";
      for(const block of this.game.getaway.blocks) if(!block.passed) {
        const x=ox+block.x*scale,y=oy+block.z*scale;
        ctx.fillRect(Math.round(x)-2,Math.round(y)-1,5,2);
      }
      const pickup=this.game.getaway.pad.position;
      ctx.save();ctx.font="bold 10px sans-serif";ctx.fillStyle="#a2ffd7";ctx.textAlign="center";
      ctx.fillText("H",ox+pickup.x*scale,oy+pickup.z*scale-4);ctx.restore();
    }
    if (s.ghost) {
      const x = ox + s.ghost.x * scale, y = oy + s.ghost.z * scale;
      ctx.strokeStyle = "#d3b3ff"; ctx.lineWidth = 2;
      ctx.strokeRect(x - 3, y - 3, 6, 6);
    }
    for (const a of s.actors) {
      if (!a.mesh.visible) continue;
      const x = ox + a.mesh.position.x * scale,
        y = oy + a.mesh.position.z * scale;
      ctx.fillStyle =
        a === s.player ? "#d4ff6a" : a.disabledFor > 0 ? "#ffbf61" : a.police ? "#ff4861" : "#8898ae";
      ctx.save();
      ctx.translate(x, y);
      if (a === s.player) {
        ctx.rotate(-a.mesh.rotation.y);
        ctx.beginPath();
        ctx.moveTo(0, -6);
        ctx.lineTo(4, 5);
        ctx.lineTo(0, 3);
        ctx.lineTo(-4, 5);
        ctx.closePath();
      } else {
        ctx.beginPath();
        ctx.arc(0, 0, 2.3, 0, Math.PI * 2);
      }
      ctx.fill();
      ctx.restore();
    }
  }
  result(data) {
    const earnings = raceEarnings(this.mode.id, data, this.networked);
    const payout = this.career.award(this.runTicket, earnings);
    this.runTicket = null;
    this.afterDrive?.close();this.afterDrive=null;
    this.getawayStory.clear();
    this.updateService(0);
    this.releaseDriving?.();
    this.root.querySelector(".pause-overlay")?.remove();
    this.hud.hidden = true;
    const standings = data.standings ? `<ol class="classification" aria-label="Race standings">${data.standings.map((entry, index) =>
      `<li class="${entry.me ? "your-finish" : ""}"><span>${index + 1}</span><b>${esc(entry.name)}${passengerById(entry.passengerId) ? `<small class="classified-crew">${passengerById(entry.passengerId).name}</small>` : ""}</b><span>${entry.time === null
        ? "LAP " + entry.lap : index === 0 ? time(entry.time) : "+" + (entry.time - data.standings[0].time).toFixed(2) + "s"}</span></li>`).join("")}</ol>` : "";
    const laps = !data.race && data.laps?.length > 1 ? `<div class="lap-breakdown" aria-label="Lap times">${data.laps.map((value, i) =>
      `<span>LAP ${i + 1} <b>${time(value)}</b></span>`).join("")}</div>` : "";
    const completedTrial = this.mode.id === "time" && !this.networked && data.laps?.length === 1;
    const link = completedTrial ? lapChallengeLink(location.href, this.map.id, this.vehicle.id, data.time) : null;
    const copyButton = link ? '<button data-action="copy-lap">COPY CHALLENGE LINK</button>' : "";
    const copyField = link ? `<input id="lap-link" aria-label="Lap challenge link" readonly hidden value="${esc(link)}">` : "";
    let challengeResult = "";
    if(completedTrial && this.daily?.map===this.map && this.daily.vehicle===this.vehicle){
      const best=recordDaily(this.daily,data.time);
      if(best)challengeResult=`<strong class="challenge-margin">DAILY BEST ${time(best/100)} · ${esc(this.daily.date)} UTC</strong>`;
    }
    if (completedTrial && this.lapTarget && !this.lapTarget.previousLayout) {
      const delta = raceHundredths(data.time) - this.lapTarget.ticks;
      const result = delta === 0 ? "TARGET MATCHED" : time(Math.abs(delta) / 100) + (delta < 0 ? " UNDER TARGET" : " OVER TARGET");
      challengeResult = `<strong class="challenge-margin">${result} · TARGET ${time(this.lapTarget.ticks / 100)}</strong>`;
    }
    const pursuit = data.pursuit ? `<dl class="pursuit-result"><div><dt>Peak heat</dt><dd>${data.pursuit.peak} / 5</dd></div><div><dt>Breakaways</dt><dd>${data.pursuit.breakaways}</dd></div><div><dt>Clean passes</dt><dd>${data.pursuit.passes || 0}</dd></div><div><dt>${this.vehicle.kind==="bike"?"Bike":"Vehicle"} condition</dt><dd>${data.pursuit.health}%</dd></div><div><dt>Roadblocks cleared</dt><dd>${data.pursuit.cleared} / ${data.pursuit.barriers}</dd></div></dl>` : "";
    let sectorSheet = "";
    if (data.race) {
      const rows = data.race.rows.map((sectors, lap) => {
        const total = sectors.reduce((sum, seconds) => sum + seconds, 0);
        return `<tr><th scope="row">${lap + 1}</th>${sectors.map(seconds => `<td>${time(seconds)}</td>`).join("")}<td>${time(total)}</td></tr>`;
      });
      sectorSheet = `<details class="sector-sheet"><summary>Sector times</summary><table aria-label="Sector and lap times"><thead><tr><th>Lap</th><th>S1</th><th>S2</th><th>S3</th><th>Total</th></tr></thead><tbody>${rows.join("")}</tbody></table></details>`;
    }
    const hasPhoto = this.game.player?.finishedAt != null && !this.networked;
    const photo = hasPhoto ? '<details class="finish-photo" hidden><summary>Finish photo</summary><figure></figure><button data-action="save-photo">SAVE PHOTO</button></details>' : '';
    const partner = hasStreetMeet(this.mode.id) ? this.passenger : null;
    const outcome = data.standings?.[0]?.me ? "win" : "loss";
    const dare = partner && data.dare?.id === partner.id ? data.dare : null;
    const dareResult = dare ? `<p class="dare-result"><b>${esc(partner.name)} · Dare ${dare.state === "made" ? "made" : "missed"}</b> ${esc(dare.goal)}</p>` : "";
    const reaction = partner && data.standings ? `<aside class="crew-reaction"><img src="${partner.portrait}" alt="" width="68" height="76"><div><small>${partner.name} · Your co-driver</small><p>“${outcome==="win"?pubLines[partner.id+"-victory"]:partner.loss}”</p></div></aside>` : "";
    this.crewVoice?.pause();
    this.layer.innerHTML = `<section class="result screen finish-page"><div class="finish-layout">
      <header class="finish-summary"><p>${esc(this.map.name)}</p><h1>${esc(data.title)}</h1><div class="result-time">${time(data.time)}</div>
        <span>${data.best ? `${data.race?.improved ? "NEW BEST" : "BEST"} ${time(data.best)} · ` : ""}${esc(data.mode).toUpperCase()}${data.delta != null ? " · " + signedSeconds(data.delta) + " VS BEST" : ""}</span>${challengeResult}
        ${earnings ? '<p class="career-payout" role="status"></p>' : ""}
        <div class="finish-actions"><button class="primary" data-action="rematch">RUN IT BACK <i>→</i></button>${copyButton}<button data-action="home">MAIN MENU</button></div>${copyField}
      </header>
      <article class="finish-sheet">${standings}${laps}${sectorSheet}${pursuit}${reaction}${dareResult}${photo}</article>
    </div></section>`;
    const receipt = this.layer.querySelector(".career-payout");
    if (receipt) payout.then(coins => {
      receipt.textContent = "+" + coins + " coins · Balance " + this.career.driver.coins + (this.career.persisted ? "" : " · Session only");
    });
    this.layer.querySelector('[data-action="rematch"]')?.focus({preventScroll:true});
    const queuePhoto = (releaseRoad = false) => {
      if (!hasPhoto) return;
      const holder = this.layer.querySelector(".finish-photo");
      const finishedWorld = this.game.world;
      requestAnimationFrame(() => {
        if (!holder?.isConnected || !finishedWorld || finishedWorld !== this.game.world) return;
        try {
          const image = captureFinishPhoto(this.game, data.title, data.time);
          if (!image) return;
          holder.querySelector("figure").append(image);
          holder.hidden = false;
          holder.open = matchMedia("(min-width: 1040px) and (min-height: 490px)").matches;
        } finally {
          if (releaseRoad && this.game.phase === "finished") this.game.stop();
        }
      });
    };
    if(hasStreetMeet(this.mode.id) && (data.standings || (this.networked && /PLACE|WINS|FINISHED/.test(data.title)))){
      this.afterDrive=playStreetFilm(this.layer,{kind:"finish",district:this.map,spec:this.vehicle,color:this.color,person:partner,frameRate:this.game.targetFPS,
        won:data.standings?!!data.standings[0]?.me:data.title==="FIRST PLACE",compact:this.game.lowPower,balanced:this.game.qualityMode==="balanced",
        reducedMotion:this.game.reducedMotion,audio:()=>this.game.audio.enabled,
        done:()=>{this.afterDrive=null;this.layer.querySelector('[data-action="rematch"]')?.focus({preventScroll:true});}});
      // Photograph the actual crossing under the finish cover. The race's
      // three-second cleanup runs long before the hotel scene ends.
      queuePhoto(!this.networked);
    } else queuePhoto();
  }
  pause(paused) {
    if(!paused)this.photoMode?.close();
    this.getawayStory.pause(paused);this.game.startGrid?.pause(paused);
    this.game.getaway?.arrest?.pause(paused);
    this.game.getaway?.crew?.pause(paused);
    this.pitScene?.pause(paused);
    if (paused && this.crewVoice && !this.crewVoice.paused) {
      this.resumeDareVoice = true;
      this.crewVoice.pause();
    } else if (!paused && this.resumeDareVoice) {
      this.resumeDareVoice = false;
      if (this.game.audio.enabled && !document.hidden) this.crewVoice?.play().catch(() => {});
    }
    this.releaseDriving?.();
    if (!paused) {
      this.root.querySelector(".pause-overlay")?.remove();
      return;
    }
    this.root.insertAdjacentHTML(
      "beforeend",
      `<div class="pause-overlay"><p>PAUSED</p><small class="pause-driving">${this.drivingHelp()}</small><button class="primary" data-action="resume">RESUME</button>${this.game.phase === "play" ? '<button data-action="recover">RETURN TO LAST GATE</button>' : ""}${this.game.phase==="play" && !this.networked && !this.game.player?.pit ? '<button data-action="photo-mode">PHOTO MODE</button>' : ""}${!this.networked ? '<button data-action="restart-solo">RESTART RUN</button>' : ""}<button data-action="home">QUIT TO MENU</button><details class="pause-graphics"><summary>Graphics · ${QUALITY_LABELS[this.game.qualityMode].split(" · ")[0].toLowerCase()}</summary><label>Graphics profile<select id="pause-graphics">${this.graphicsOptions()}</select></label><small>Resolution changes now. Roadside density changes on the next run.</small></details></div>`,
    );
    if(this.game.displayLost)this.displayStatus(true);
  }
  displayStatus(lost) {
    if(lost)this.photoMode?.close();
    const panel=this.root.querySelector(".pause-overlay");
    if (!panel) {
      if (lost && this.game.preview) this.toast("Restoring the vehicle preview…");
      return;
    }
    panel.querySelector(".pause-driving").textContent=lost ?
      "Restoring the display. The race is paused." : this.drivingHelp();
    for(const button of panel.querySelectorAll('[data-action="photo-mode"],[data-action="resume"],[data-action="recover"],[data-action="restart-solo"]')) button.disabled=lost;
  }
  toast(message) {
    const n = this.root.querySelector("#toast");
    n.textContent = message;
    n.classList.add("show");
    clearTimeout(this.toastTimer);
    this.toastTimer=setTimeout(() => n.classList.remove("show"), 3200);
  }
}
