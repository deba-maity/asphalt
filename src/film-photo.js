import {ImageLoader,Texture} from "three";

export async function decodeFilmPhoto(url){
  if(typeof createImageBitmap==="function"){
    const response=await fetch(url);
    if(!response.ok)throw Error("Scene image unavailable: "+response.status);
    const blob=await response.blob();
    try{
      const image=await createImageBitmap(blob,{imageOrientation:"flipY",premultiplyAlpha:"none",colorSpaceConversion:"none"});
      return {image,flipY:false};
    }catch{}
  }
  return {image:await new ImageLoader().loadAsync(url),flipY:true};
}

export async function filmPhotoTexture(url){
  const {image,flipY}=await decodeFilmPhoto(url);
  const texture=new Texture(image);
  texture.flipY=flipY;texture.needsUpdate=true;
  if(typeof image.close==="function")texture.addEventListener("dispose",()=>image.close());
  return texture;
}
