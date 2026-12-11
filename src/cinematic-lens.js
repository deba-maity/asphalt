import * as THREE from "three";

// A single depth capture serves both the colour and the focus pass. The
// foreground-depth test keeps sharp faces from bleeding into distant lights.
export function createCinematicLens(renderer){
  if(!renderer.extensions.has("EXT_color_buffer_float"))return null;
  const target=new THREE.WebGLRenderTarget(1,1,{
    type:THREE.HalfFloatType,depthBuffer:true,stencilBuffer:false,
    minFilter:THREE.LinearFilter,magFilter:THREE.LinearFilter,
  });
  target.depthTexture=new THREE.DepthTexture(1,1,THREE.UnsignedIntType);
  target.texture.name="Cinematic colour";target.depthTexture.name="Cinematic depth";
  const viewport=new THREE.Vector4(),resolution=new THREE.Vector2();
  const uniforms={
    colour:{value:target.texture},depth:{value:target.depthTexture},texel:{value:new THREE.Vector2()},
    planes:{value:new THREE.Vector2()},focus:{value:2},aperture:{value:1},
  };
  const material=new THREE.ShaderMaterial({
    uniforms,depthTest:false,depthWrite:false,toneMapped:true,
    vertexShader:`varying vec2 coords;
      void main(){coords=position.xy*.5+.5;gl_Position=vec4(position.xy,0.,1.);}`,
    fragmentShader:`uniform sampler2D colour,depth;
      uniform vec2 texel,planes;
      uniform float focus,aperture;
      varying vec2 coords;
      float inverseDistance(vec2 uv){
        return mix(planes.x,planes.y,1.-texture2D(depth,uv).r);
      }
      void main(){
        vec3 original=texture2D(colour,coords).rgb;
        float centre=inverseDistance(coords);
        float radius=min(6.5,aperture*abs(focus-centre));
        vec3 sum=original*2.;float weight=2.;
        if(radius>.3){
          vec2 stepUV=radius*texel;
          for(int i=0;i<12;i++){
            float index=float(i)+.5,angle=index*2.399963;
            vec2 offset=vec2(cos(angle),sin(angle))*sqrt(index/12.);
            vec2 uv=clamp(coords+offset*stepUV,0.,1.);
            float w=smoothstep(.895,.975,centre/inverseDistance(uv));
            sum+=texture2D(colour,uv).rgb*w;weight+=w;
          }
        }
        gl_FragColor=vec4(sum/weight,1.);
        #include <tonemapping_fragment>
        #include <colorspace_fragment>
      }`,
  });
  const geometry=new THREE.BufferGeometry();
  geometry.setAttribute("position",new THREE.Float32BufferAttribute([-1,-1,0,3,-1,0,-1,3,0],3));
  const plate=new THREE.Mesh(geometry,material);plate.frustumCulled=false;
  const pass=new THREE.Scene(),projection=new THREE.Camera();pass.add(plate);
  return {
    compile(scene,camera,lights=scene){
      const previous=renderer.getRenderTarget();
      let materials;
      try{renderer.setRenderTarget(target);materials=renderer.compile(scene,camera,lights);}finally{renderer.setRenderTarget(previous);}
      for(const m of renderer.compile(pass,projection))materials.add(m);
      return materials;
    },
    render(scene,camera,focusDistance,stop,maxPixels=Infinity){
      const previous=renderer.getRenderTarget(),auto=renderer.autoClear;
      renderer.getViewport(viewport);
      resolution.set(viewport.z,viewport.w).multiplyScalar(renderer.getPixelRatio()).round();
      resolution.multiplyScalar(Math.min(1, Math.sqrt(maxPixels/Math.max(1,resolution.x*resolution.y)))).round();
      target.setSize(Math.max(1,resolution.x),Math.max(1,resolution.y));
      uniforms.texel.value.set(1/target.width,1/target.height);
      uniforms.planes.value.set(1/camera.far,1/camera.near);
      uniforms.focus.value=1/Math.max(.26,focusDistance);
      uniforms.aperture.value=stop*target.height/720;
      try{
        try{
          renderer.setRenderTarget(target);renderer.autoClear=true;renderer.render(scene,camera);
        }finally{
          renderer.setRenderTarget(previous);renderer.setViewport(viewport);
        }
        renderer.autoClear=false;renderer.render(pass,projection);
      }finally{renderer.autoClear=auto;}
    },
    dispose(){target.dispose();material.dispose();geometry.dispose();}
  };
}
