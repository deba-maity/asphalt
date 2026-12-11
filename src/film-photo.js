import {ImageLoader,SRGBColorSpace,Texture} from "three";

export async function decodeFilmPhoto(url,flip=true){
  if(typeof createImageBitmap==="function"){
    const response=await fetch(url);
    if(!response.ok)throw Error("Scene image unavailable: "+response.status);
    const blob=await response.blob();
    try{
      const image=await createImageBitmap(blob,{imageOrientation:flip?"flipY":"none",premultiplyAlpha:"none",colorSpaceConversion:"none"});
      return {image,flipY:false};
    }catch{}
  }
  return {image:await new ImageLoader().loadAsync(url),flipY:flip};
}

// Opening and result stages use the same large location photographs. Keep the
// decoded pixels across the cut, with private UV transforms for every stage.
const plates = new Map();

// A set designer can position and repeat the texture immediately. Its
// pixels stay shared when the yard and boarding bay use the same facade.
export function stagedPhoto(url, pending) {
  const texture = new Texture();
  texture.colorSpace = SRGBColorSpace;
  let shared, disposed = false;
  function release() {
    texture.removeEventListener("dispose", release);
    disposed = true;
    shared?.dispose();
  }
  texture.addEventListener("dispose", release);
  pending.push(filmPhotoTexture(url).then(loaded => {
    if (disposed) { loaded.dispose(); return; }
    shared = loaded;
    texture.flipY = loaded.flipY;
    texture.needsUpdate = true;
    texture.source = loaded.source;
  }));
  return texture;
}

export async function filmPhotoTexture(url) {
  let entry = plates.get(url);
  if (!entry) {
    const ready = decodeFilmPhoto(url).then(({image, flipY}) => {
      const base = new Texture(image);
      base.flipY = flipY;
      base.needsUpdate = true;
      return base;
    });
    entry = {ready, users: 0, expiry: 0};
    plates.set(url, entry);
  }
  clearTimeout(entry.expiry);
  entry.users++;
  try {
    const base = await entry.ready;
    // A new view needs a binding. Mark its private source before attaching
    // the shared pixels so an existing GPU copy stays at the same version.
    const texture = new Texture();
    texture.flipY = base.flipY;
    texture.needsUpdate = true;
    texture.source = base.source;
    function release() {
      texture.removeEventListener("dispose", release);
      if (--entry.users) return;
      entry.expiry = setTimeout(() => {
        plates.delete(url);
        base.image.close?.();
        base.dispose();
      }, 15000);
    }
    texture.addEventListener("dispose", release);
    return texture;
  } catch (error) {
    if (--entry.users === 0) plates.delete(url);
    throw error;
  }
}
