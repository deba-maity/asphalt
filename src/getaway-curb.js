import * as THREE from "three";
import {warmDraws,warmDirectionalShadows,waitForPicture} from "./course-warmup.js";
import {GroundedSkybox} from "three/addons/objects/GroundedSkybox.js";
import {filmLight} from "./film-light.js";
import {stagedPhoto} from "./film-photo.js";

const curbLayer=6;
const site=new URL("./cinematic/bank-garage.webp",import.meta.url).href;

// Project the photographic garage onto a flattened sphere. Its near floor
// has depth, so the parking lines stay under the tyres as the camera moves.
export class GetawayCurb {
  constructor(world){
    this.group=new THREE.Group();world.group.add(this.group);
    this.group.visible=false;this.dead=false;this.enabled=[];this.warmResources=[];this.noGeometry=new THREE.Group();
    this.oldViewport=new THREE.Vector4();this.size=new THREE.Vector2();
    this.toe=new THREE.Vector3();
    const photos=[];
    this.photo=stagedPhoto(site,photos);
    Promise.all(photos).then(()=>{if(!this.dead)this.loaded=true;}).catch(()=>{});
    this.site=new GroundedSkybox(this.photo,1.53,25,48);
    this.site.material.toneMapped=false;this.site.renderOrder=-5;
    this.site.position.set(2.93,1.53,-.59);this.site.rotation.y=1.37;this.group.add(this.site);
    filmLight("curb").then(texture=>{if(!this.dead)this.light=texture;});
    this.catcher=new THREE.Mesh(new THREE.PlaneGeometry(30,30),new THREE.ShadowMaterial({opacity:.39,depthWrite:false}));
    this.catcher.rotation.x=-Math.PI/2;this.catcher.position.y=.003;this.catcher.receiveShadow=true;this.group.add(this.catcher);
    const paper=document.createElement("canvas");paper.width=paper.height=96;const ctx=paper.getContext("2d");
    const shadow=ctx.createRadialGradient(48,48,0,48,48,47);
    shadow.addColorStop(0,"rgba(13,14,13,.84)");shadow.addColorStop(.43,"rgba(13,14,13,.61)");shadow.addColorStop(1,"rgba(14,15,14,0)");
    ctx.fillStyle=shadow;ctx.fillRect(0,0,96,96);
    this.blobTexture=new THREE.CanvasTexture(paper);
    this.blobMaterial=new THREE.MeshBasicMaterial({map:this.blobTexture,transparent:true,depthWrite:false,toneMapped:false});
    this.blobGeometry=new THREE.PlaneGeometry(1,1);
    this.blobs=Array.from({length:9},(_,i)=>{
      const m=new THREE.Mesh(this.blobGeometry,this.blobMaterial);m.rotation.order="YXZ";m.rotation.x=-Math.PI/2;m.renderOrder=i>4?3:2;m.visible=i===0;
      this.group.add(m);return m;
    });
    this.fill=new THREE.HemisphereLight(0xc0c8c0,0x343b38,.45);
    this.key=new THREE.DirectionalLight(0xffc182,1.45);this.key.position.set(-3.1,6.0,1.7);this.key.castShadow=true;
    Object.assign(this.key.shadow.camera,{left:-4.5,right:4.5,top:4.5,bottom:-4.5,near:.1,far:17});
    this.key.shadow.camera.layers.set(curbLayer);
    this.key.shadow.mapSize.setScalar(world.textureProfile==="balanced"?512:768);this.key.shadow.normalBias=.018;this.key.shadow.bias=-.0002;
    this.rim=new THREE.DirectionalLight(0xa7c7e9,1.13);this.rim.position.set(3.4,3.0,-4.0);
    this.group.add(this.fill,this.key,this.key.target,this.rim,this.rim.target);
    this.group.traverse(o=>o.layers.set(curbLayer));

  }

  include(root){
    root.traverse(object=>{
      const original=object.layers.mask;object.layers.enable(curbLayer);this.enabled.push([object,original]);
    });
  }

  show(car,crew){
    this.group.visible=true;this.color=new THREE.Color(0x111317);
    this.include(car);this.include(crew.group);
    this.group.position.copy(car.position);this.group.rotation.y=car.rotation.y;
    const hull=car.userData.footprint;
    this.blobs[0].scale.set(hull.radius*1.17,hull.radius*2.32,1);
    this.blobs[0].position.set(0,.008,0);
  }

  warm(game,crew){
    if(!this.loaded || !this.light || !crew.actors[0] || !crew.actors[1])return;
    const car=crew.hero||game.player.mesh;
    if(this.readyShaders && this.warmCar===car)return;
    crew.prepareDoors(car);
    const renderer=game.renderer,previous=renderer.shadowMap.enabled;
    try{
      renderer.shadowMap.enabled=!game.lowPower;
      if(!this.shaderStep || this.warmCar!==car){
        this.readyShaders=false;
        const room=new THREE.Scene(),cam=new THREE.PerspectiveCamera();cam.layers.enableAll();
        room.environment=this.light;room.children=[this.key,this.rim,this.fill,crew.reflector];
        const props=[car,this.group,crew.props.bag,...crew.actors.map(a=>a.root)];
        for(const resource of this.warmResources)resource.dispose();
        this.warmResources.length=0;
        const shadows=warmDirectionalShadows(renderer,room,cam,props,this.warmResources);
        const colour=warmDraws(renderer,room,cam,props);
        this.shaderStep=()=>shadows(true) && colour(true);this.warmCar=car;
      }
      if(this.shaderStep()){this.shaderStep=null;this.readyShaders=true;}
    }finally{renderer.shadowMap.enabled=previous;}
  }

  preparePicture(game,crew){
    if(this.pictureReady || this.pendingPicture || !this.readyShaders)return;
    const renderer=game.renderer;
    if(!this.picture){
      const draws=[];
      for(const root of [this.group,crew.rigCar,crew.group])root.traverseVisible(mesh=>{
        if(mesh.geometry && mesh.material)draws.push([mesh,mesh.layers.mask]);
      });
      this.picture={draws,first:0,scissor:new THREE.Vector4()};
    }
    const work=this.picture,{draws,first}=work;
    if(first>=draws.length){
      this.render(game,crew);this.pendingPicture=work;
      waitForPicture(renderer,()=>this.dead || this.picture!==work).finally(()=>{
        if(this.pendingPicture!==work)return;
        this.pendingPicture=null;
        if(!this.dead && this.picture===work){this.pictureReady=true;this.picture=null;}
      });
      return;
    }
    // The native bank shot covers the canvas. Bind a few real getaway
    // meshes at a time, then leave a complete garage frame under the cut.
    const end=Math.min(first+6,draws.length),clipped=renderer.getScissorTest();
    renderer.getScissor(work.scissor);
    try{
      for(let i=0;i<draws.length;i++)if(i<first || i>=end)draws[i][0].layers.disable(curbLayer);
      renderer.setScissor(0,0,2,2);renderer.setScissorTest(true);
      this.render(game,crew);
    }finally{
      for(const [mesh,mask] of draws)mesh.layers.mask=mask;
      renderer.setScissor(work.scissor);renderer.setScissorTest(clipped);
    }
    work.first=end;this.pendingPicture=work;
    waitForPicture(renderer,()=>this.dead || this.picture!==work).finally(()=>{
      if(this.pendingPicture===work)this.pendingPicture=null;
    });
  }

  render(game,crew){
    const t=crew.lastT;
    // Boarding owns the set until it stows the cast. A motorcycle takes
    // longer than a car for two people to get both feet on the pegs.
    if(!this.group.visible || !this.loaded || t<0)return false;
    const car=game.player.mesh,renderer=game.renderer,cam=game.camera;
    this.group.position.set(car.position.x,game.player.surfaceY??car.position.y,car.position.z);
    this.group.rotation.y=car.rotation.y;this.group.updateWorldMatrix(true,false);
    for(const [i,actor] of crew.actors.entries()){
      if(!actor)continue;
      for(const [foot,side] of ["L","R"].entries()){
        const index=i*2+foot,blob=this.blobs[1+index],sole=this.blobs[5+index];
        blob.visible=actor.root.visible;sole.visible=false;
        if(!blob.visible)continue;
        const boot=actor.bones["Bip01"+side+"Foot"];
        boot.getWorldPosition(blob.position);this.group.worldToLocal(blob.position);
        const toes=actor.bones["Bip01"+side+"Toe0"];
        const ankleY=blob.position.y;
        if(toes){
          toes.getWorldPosition(this.toe);this.group.worldToLocal(this.toe);
          blob.position.lerp(this.toe,.46);
        }
        const lift=THREE.MathUtils.clamp(Math.min(ankleY-.08,toes?this.toe.y-.04:1),0,.30);
        blob.rotation.y=actor.root.rotation.y-this.group.rotation.y;
        blob.scale.set(.36+lift*.72,.53+lift*.68,1);blob.position.y=.011;
        // The toe and heel share a dense contact patch only while the shoe
        // carries weight. The softer footprint remains through a lifted stride.
        if(lift<.07){
          sole.visible=true;sole.position.copy(blob.position);sole.position.y=.014;
          sole.rotation.y=blob.rotation.y;sole.scale.set(.19,.34,1);
        }
      }
    }
    const scene=game.scene,background=scene.background,fog=scene.fog,env=scene.environmentIntensity,reflection=scene.environment,rotation=scene.environmentRotation.y;
    const mask=cam.layers.mask,aspect=cam.aspect,exposure=renderer.toneMappingExposure,shadows=renderer.shadowMap.enabled;
    const oldClear=renderer.autoClear;
    renderer.getViewport(this.oldViewport);renderer.getSize(this.size);
    const portrait=this.size.x<this.size.y;
    const h=Math.min(this.size.y,this.size.x*(portrait?1.70:9/16)),w=portrait?this.size.x:h*16/9;
    const fov=cam.fov;
    try{
      cam.layers.set(curbLayer);cam.aspect=w/h;if(portrait)cam.fov+=17;cam.updateProjectionMatrix();
      scene.background=this.color;scene.fog=null;scene.environmentIntensity=this.light?.isTexture?1.10:.35;
      if(this.light){scene.environment=this.light;scene.environmentRotation.y=this.group.rotation.y+this.site.rotation.y;}
      renderer.toneMappingExposure=.81;renderer.shadowMap.enabled=!game.lowPower;
      renderer.autoClear=true;
      renderer.setViewport((this.size.x-w)/2,(this.size.y-h)/2,w,h);
      if(!this.shadowViewReady && renderer.shadowMap.enabled){
        renderer.compile(this.noGeometry,cam,scene);this.shadowViewReady=true;
      }
      renderer.render(scene,cam);
    }finally{
      renderer.setViewport(this.oldViewport);renderer.autoClear=oldClear;
      cam.layers.mask=mask;cam.aspect=aspect;cam.fov=fov;cam.updateProjectionMatrix();
      renderer.toneMappingExposure=exposure;renderer.shadowMap.enabled=shadows;
      scene.background=background;scene.fog=fog;scene.environmentIntensity=env;scene.environment=reflection;scene.environmentRotation.y=rotation;
    }
    return true;
  }
  hide(){
    this.picture=null;this.pendingPicture=null;this.pictureReady=false;
    this.group.visible=false;
    for(const [obj,mask] of this.enabled)obj.layers.mask=mask;
    this.enabled.length=0;
  }
  dispose(){
    this.dead=true;this.hide();this.group.removeFromParent();
    for(const resource of this.warmResources)resource.dispose();
    this.photo.dispose();this.site.geometry.dispose();this.site.material.dispose();this.catcher.material.dispose();this.catcher.geometry.dispose();
    this.blobTexture.dispose();this.blobMaterial.dispose();this.blobGeometry.dispose();this.key.shadow.dispose();
  }
}
