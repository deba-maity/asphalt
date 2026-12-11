// Keep at most one unused movie context between the meet and the finish.
// Actor geometry, shared wardrobe textures and linked GPU programs can then
// survive the camera cut. Capture canvases still own their entire lifetime.
const managed = new WeakSet();
const reserved = new WeakMap();
let idle = null;
let expiry = 0;

function destroy(renderer) {
  renderer.dispose();
  renderer.forceContextLoss();
}

function evict() {
  clearTimeout(expiry);
  if (idle) destroy(idle);
  idle = null;
}

export function filmCanvas() {
  clearTimeout(expiry);
  if (idle?.getContext().isContextLost()) evict();
  const canvas = idle?.domElement ?? document.createElement("canvas");
  managed.add(canvas);
  if (idle) {
    reserved.set(canvas, idle);
    idle = null;
  }
  return canvas;
}

export function filmRenderer(canvas, create) {
  const renderer = reserved.get(canvas);
  reserved.delete(canvas);
  if (renderer && !renderer.getContext().isContextLost()) return renderer;
  if (renderer) destroy(renderer);
  return create();
}

export function releaseFilmRenderer(renderer) {
  if (!managed.has(renderer.domElement) || renderer.getContext().isContextLost()) {
    destroy(renderer);
    return;
  }
  evict();
  renderer.setRenderTarget(null);
  renderer.setScissorTest(false);
  renderer.shadowMap.enabled = false;
  renderer.renderLists.dispose();
  idle = renderer;
  expiry = setTimeout(evict, 15000);
}

// A player can change cars or skip before the stage module has even loaded.
export function cancelFilmCanvas(canvas) {
  const renderer = reserved.get(canvas);
  if (!renderer) return;
  reserved.delete(canvas);
  releaseFilmRenderer(renderer);
}
