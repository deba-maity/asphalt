import {RGBELoader} from "three/addons/loaders/RGBELoader.js";

self.onmessage = async ({data:{id,url}}) => {
  try {
    const response = await fetch(url);
    if (!response.ok) throw Error("Lighting probe HTTP " + response.status);
    const {data,width,height} = new RGBELoader().parse(await response.arrayBuffer());
    self.postMessage({id,data,width,height}, [data.buffer]);
  } catch (error) {
    self.postMessage({id,error:String(error)});
  }
};
