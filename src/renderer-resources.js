// Three registers GPU disposal callbacks on shared geometry, textures and
// materials. Their JS source survives rematches. Retire the previous GPU's
// registrations before destroying the context when antialiasing changes.
export class RendererResources {
  constructor(){
    this.refs=new Set();this.seen=new WeakMap();
    this.released=({target})=>{
      target.removeEventListener("dispose",this.released);
      this.refs.delete(this.seen.get(target));this.seen.delete(target);
    };
  }

  watch(resource){
    if(!resource || this.seen.has(resource))return false;
    const ref=new WeakRef(resource);
    this.seen.set(resource,ref);this.refs.add(ref);
    resource.addEventListener("dispose",this.released);return true;
  }

  remember(root){
    if(!root || typeof WeakRef!=="function")return;
    for(const ref of this.refs)if(!ref.deref())this.refs.delete(ref);
    if(root.environment?.isTexture)this.watch(root.environment);
    if(root.background?.isTexture)this.watch(root.background);
    const materials=new Set();
    const texture=value=>{if(value?.isTexture)this.watch(value);};
    const material=surface=>{
      if(!surface || materials.has(surface))return;
      materials.add(surface);this.watch(surface);
      for(const value of Object.values(surface))texture(value);
      for(const uniform of Object.values(surface.uniforms || {})){
        if(Array.isArray(uniform.value))uniform.value.forEach(texture);else texture(uniform.value);
      }
    };
    root.traverse(object=>{
      if(!object.isMesh && !object.isPoints && !object.isLine && !object.isSprite)return;
      if(object.isInstancedMesh){
        this.watch(object);texture(object.morphTexture);
      }
      this.watch(object.geometry);
      texture(object.skeleton?.boneTexture);
      if(Array.isArray(object.material))object.material.forEach(material);else material(object.material);
    });
  }

  retire(){
    for(const ref of this.refs)ref.deref()?.dispose();
    this.refs.clear();
  }
}
