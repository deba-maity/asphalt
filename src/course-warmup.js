import * as THREE from "three";

const preparedPrograms = new WeakSet();

// A completed draw call may still be queued on the GPU. Poll a fence before
// starting the visible scene clock so its first gesture gets a full frame.
export async function waitForPicture(renderer, cancelled) {
  const gl=renderer.getContext();
  if(cancelled() || gl.isContextLost())return;
  const fence=gl.fenceSync(gl.SYNC_GPU_COMMANDS_COMPLETE,0);
  if(!fence)return;
  try{
    gl.flush();
    const until=performance.now()+1200;
    while(!cancelled() && !gl.isContextLost() && performance.now()<until &&
          gl.clientWaitSync(fence,0,0)===gl.TIMEOUT_EXPIRED){
      await new Promise(requestAnimationFrame);
    }
  }finally{if(!gl.isContextLost())gl.deleteSync(fence);}
}

// A quick showroom change can retire a material while ANGLE's shader
// compiler still owns its link job. Keep that instance alive through the
// queued work. The next selection can begin drawing immediately.
export function retireDraws(renderer,release){
  // Include the renderer's depth and post-process programs. Neither belongs
  // to a visible mesh in the retiring scene.
  const programs=new Set(renderer.info.programs),gl=renderer.getContext();
  if(!programs.size || gl.isContextLost()){release();return;}
  function drain(){
    if(!gl.isContextLost()){
      for(const program of programs)if(!program.program || program.isReady())programs.delete(program);
      if(programs.size){requestAnimationFrame(drain);return;}
    }
    waitForPicture(renderer,()=>false).finally(release);
  }
  requestAnimationFrame(drain);
}

// Assets can fetch concurrently. Give each CPU-heavy rig or vehicle its own
// frame even when every source model is already in the browser cache.
export function sceneBuildTurns(cancelled) {
  let previous = Promise.resolve();
  return () => {
    previous = previous.then(() => cancelled() ? false : new Promise(resolve =>
      requestAnimationFrame(() => resolve(!cancelled()))));
    return previous;
  };
}

// Texture uploads enqueue GPU work even when the JavaScript call is quick.
// Limit the number of texels submitted in one turn as well as CPU time.
export function warmTextures(renderer, textures, deadline = performance.now() + 2) {
  let texels = 0;
  for (const texture of textures) {
    if (performance.now() >= deadline || texels >= 512 * 512) break;
    textures.delete(texture);
    if (!texture?.image || texture.isRenderTargetTexture) continue;
    const uploaded=renderer.properties.get(texture);
    if (uploaded.__webglTexture && uploaded.__version===texture.version) continue;
    renderer.initTexture(texture);
    const image = texture.image;
    texels += (image.width || 1) * (image.height || 1);
  }
  return !textures.size;
}

// Compile against the lights, fog and output target of the upcoming shot.
// A mesh can itself parent lights or more meshes. A shallow view keeps each
// draw independent without reparenting anything in the live scene.
export function warmDraws(renderer, scene, camera, roots, compile, shaderTextures = [], individual = false) {
  const batch = new THREE.Group(), lights = Object.create(scene);
  const seen = new Set(), draws = [], programs = new Map(), textures = new Set(shaderTextures);
  lights.children = [];
  scene.traverseVisible(object => {
    if (object.isLight && object.layers.test(camera.layers)) lights.children.push(object);
  });
  function collect(object) {
    if (!object.isMesh && !object.isPoints && !object.isLine && !object.isSprite) return;
    const materials = Array.isArray(object.material) ? object.material : [object.material];
    const attributes = object.geometry?.attributes ?? {};
    const key = [materials.map(m => m.uuid).join(","), object.type, !!object.isInstancedMesh,
      !!object.instanceColor, !!attributes.tangent, attributes.color?.itemSize, !!object.geometry?.morphAttributes?.position].join("/");
    if (seen.has(key)) return;
    seen.add(key);
    const draw = Object.create(object);
    draw.children = [];
    draws.push(draw);
    for (const material of materials) {
      for (const map of Object.values(material)) {
        if (map?.isTexture && map.image && !map.isRenderTargetTexture) textures.add(map);
      }
      for (const uniform of Object.values(material.uniforms ?? {})) {
        const map = uniform.value;
        if (map?.isTexture && map.image && !map.isRenderTargetTexture) textures.add(map);
      }
    }
  }
  for (const root of roots) {
    if (individual) collect(root);
    else root.traverse(collect);
  }
  if (scene.environment?.image && !scene.environment.isRenderTargetTexture) textures.add(scene.environment);
  const deferredBindings = new Set();
  let index = 0;
  return (behindFilm = false) => {
    const now = performance.now(), until = now + (behindFilm ? 2 : 3);
    // Ask for bindings before issuing more uploads. On ANGLE the first
    // uniform query can otherwise wait behind the whole texture queue.
    for (const [program,submitted] of programs) {
      if (!program.program || preparedPrograms.has(program)) { programs.delete(program); continue; }
      if (now-submitted < 90 || !program.isReady()) continue;
      programs.delete(program);
      if (individual && behindFilm) {
        // The hotel can link in the background. Querying the finished program
        // here can still block the driver's road frame on integrated graphics.
        // The first covered hotel draw will ask Three for the bindings.
        deferredBindings.add(program);
      } else {
        program.getUniforms();
        program.getAttributes();
        preparedPrograms.add(program);
      }
      if (performance.now() >= until) return false;
    }
    // Keep the driver's compiler queue short while another context is
    // animating the pub. The remaining boarding time can finish a larger batch.
    if (index < draws.length && (!behindFilm || programs.size < 4)) {
      batch.children = draws.slice(index, index + (behindFilm ? 3 : 14));
      index += batch.children.length;
      const materials = compile ? compile(batch, camera, lights) : renderer.compile(batch, camera, lights);
      for (const material of materials) {
        for (const program of renderer.properties.get(material).programs?.values() ?? []) {
          if (!preparedPrograms.has(program) && !deferredBindings.has(program) && !programs.has(program)) programs.set(program,now);
        }
      }
      batch.children = [];
    }
    if (!behindFilm || !programs.size) warmTextures(renderer, textures, until);

    return index >= draws.length && !programs.size && !textures.size;
  };
}

// Three renders shadow casters with a packed-depth material in a linear
// target. Compiling the colour passes alone does not link the programs for
// skinned hair, clothing and opaque props in that pass.
export function warmDirectionalShadows(renderer, scene, camera, roots, resources, individual = false) {
  const lights = new THREE.Scene();
  scene.traverseVisible(object => {
    if (object.isLight && object.layers.test(camera.layers)) lights.children.push(object);
  });
  if (!renderer.shadowMap.enabled || !lights.children.some(light => light.castShadow && !light.isPointLight)) return () => true;
  const target = new THREE.WebGLRenderTarget(1, 1, {depthBuffer:false});
  resources.push(target);
  const variants = new Map(), proxies = [];
  const reverse = [THREE.BackSide, THREE.FrontSide, THREE.DoubleSide];
  function addCaster(mesh) {
    if (!mesh.isMesh || !mesh.castShadow) return;
    for (const source of [mesh.material].flat()) {
      if (!source.visible) continue;
      const side = source.shadowSide ?? reverse[source.side];
      const key = [side, source.map?.channel, source.alphaMap?.channel, !!source.alphaTest, source.displacementMap?.channel].join("/");
      let depth = mesh.customDepthMaterial ?? variants.get(key);
      if (!depth) {
        depth = new THREE.MeshDepthMaterial({depthPacking:THREE.RGBADepthPacking, side,
          map:source.map ?? null, alphaMap:source.alphaMap ?? null, alphaTest:source.alphaTest,
          displacementMap:source.displacementMap ?? null});
        resources.push(depth);variants.set(key,depth);
      }
      const proxy = Object.create(mesh);
      proxy.children = [];proxy.material = depth;
      proxies.push(proxy);
    }
  }
  for (const root of roots) {
    if (individual) addCaster(root);
    else root.traverse(addCaster);
  }
  return warmDraws(renderer, lights, camera, proxies, (batch, cam, lightList) => {
    const previous = renderer.getRenderTarget();
    try {
      renderer.setRenderTarget(target);
      return renderer.compile(batch, cam, lightList);
    } finally { renderer.setRenderTarget(previous); }
  });
}

// Bind the actual starting-grid vertex buffers a few at a time. Layers let
// children and lights keep their normal transforms, even under another mesh.
export async function warmGridGeometry({renderer,scene,camera,lowPower}, active) {
  scene.updateMatrixWorld();camera.updateWorldMatrix(true,false);
  const clip=new THREE.Frustum().setFromProjectionMatrix(
    new THREE.Matrix4().multiplyMatrices(camera.projectionMatrix,camera.matrixWorldInverse));
  const draws=[];
  scene.traverseVisible(object=>{
    if(!camera.layers.test(object.layers) || !object.geometry || !object.material)return;
    if(object.frustumCulled && !object.isSprite && !clip.intersectsObject(object))return;
    draws.push([object,object.layers.mask]);
  });
  const scissor=new THREE.Vector4();
  // Leave time for the live boarding camera on compact graphics.
  const batchSize=lowPower?3:8;
  for(let first=0;first<draws.length && active();first+=batchSize){
    const end=Math.min(first+batchSize,draws.length);
    const enabled=renderer.getScissorTest();renderer.getScissor(scissor);
    try{
      for(let i=0;i<draws.length;i++)if(i<first || i>=end)draws[i][0].layers.mask=0;
      renderer.setScissor(0,0,2,2);renderer.setScissorTest(true);
      renderer.render(scene,camera);
    }finally{
      for(const [object,mask] of draws)object.layers.mask=mask;
      renderer.setScissor(scissor);renderer.setScissorTest(enabled);
    }
    // The road and the pub have separate WebGL contexts on the same GPU.
    // Let this group finish before submitting another shadow and vertex batch.
    await waitForPicture(renderer,()=>!active());
    await new Promise(requestAnimationFrame);
  }
}

export function courseWarmup(game) {
  // The projected street lights are a custom shader uniform shared by the
  // wet road and the bodywork. Bind its full-size map before the curb cut.
  const irradiance=game.world.streetLighting?.irradiance;
  return warmDraws(game.renderer,game.scene,game.camera,[game.player.mesh,game.scene],undefined,irradiance?[irradiance]:[]);
}
