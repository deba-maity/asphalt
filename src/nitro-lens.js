import {BufferGeometry,Camera,Float32BufferAttribute,FramebufferTexture,LinearFilter,MathUtils,Mesh,Scene,ShaderMaterial,Vector2,Vector3} from "three";

// Sample the road that was just rendered. The standard framebuffer has already
// been antialiased and tone mapped. The HUD lives above this canvas.
export function nitroLens(renderer){
  const size=new Vector2(),world=new Vector3(),pass=new Scene(),camera=new Camera();
  const uniforms={picture:{value:null},vanishing:{value:new Vector2()},rider:{value:new Vector2()},aspect:{value:1},strength:{value:0}};
  const geometry=new BufferGeometry();
  geometry.setAttribute("position",new Float32BufferAttribute([-1,-1,0,3,-1,0,-1,3,0],3));
  const material=new ShaderMaterial({
    uniforms,depthTest:false,depthWrite:false,toneMapped:false,
    vertexShader:`varying vec2 uvScreen;
      void main(){uvScreen=.5+.5*position.xy;gl_Position=vec4(position.xy,0.,1.);}`,
    fragmentShader:`uniform sampler2D picture;
      uniform vec2 vanishing,rider;
      uniform float aspect,strength;
      varying vec2 uvScreen;
      void main(){
        vec2 ray=uvScreen-vanishing;
        // The shoulders of the road still pass the sides of a phone.
        // A purely height-scaled mask would protect almost the entire width.
        float radius=length(ray*vec2(max(aspect,1.),1.));
        vec2 fromRider=(uvScreen-rider)*vec2(max(aspect,.88)/.25,1./.40);
        float edge=smoothstep(.23,.81,radius)*smoothstep(.76,1.36,length(fromRider));
        if(edge<.012)discard;
        vec2 stride=ray*(strength*edge*.0065);
        vec3 colour=texture2D(picture,uvScreen).rgb*.32;
        colour+=texture2D(picture,uvScreen-stride).rgb*.27;
        colour+=texture2D(picture,uvScreen-stride*2.).rgb*.20;
        colour+=texture2D(picture,uvScreen-stride*3.).rgb*.14;
        colour+=texture2D(picture,uvScreen-stride*4.).rgb*.07;
        gl_FragColor=vec4(colour,1.);
      }`
  });
  const mesh=new Mesh(geometry,material);mesh.frustumCulled=false;pass.add(mesh);
  let picture=null,compiled=false;
  function prepare(){
    renderer.getDrawingBufferSize(size);
    if(!picture || picture.image.width!==size.x || picture.image.height!==size.y){
      picture?.dispose();
      picture=new FramebufferTexture(size.x,size.y);
      picture.name="Nitro road exposure";picture.magFilter=picture.minFilter=LinearFilter;
      renderer.initTexture(picture);uniforms.picture.value=picture;
    }
    if(!compiled){renderer.compile(pass,camera);compiled=true;}
  }
  function render(player,view){
    const pressure=player.nitroPressure||0;
    const strength=MathUtils.smoothstep(pressure,.08,.91)*MathUtils.smoothstep(player.speed,6,29);
    if(strength<.009)return;
    prepare();
    const {position,rotation}=player.mesh;
    const travel=Math.hypot(player.velocityX||0,player.velocityZ||0);
    const dx=travel>6?player.velocityX/travel:-Math.sin(rotation.y),dz=travel>6?player.velocityZ/travel:-Math.cos(rotation.y);
    world.copy(position);world.x+=dx*95;world.z+=dz*95;
    world.y+=.8+95*(dx*(player.roadSlopeX||0)+dz*(player.roadSlopeZ||0));world.project(view);
    uniforms.vanishing.value.set(MathUtils.clamp(.5+.5*world.x,.28,.72),MathUtils.clamp(.5+.5*world.y,.40,.78));
    world.copy(position);world.y+=player.spec.kind==="bike"?1.08:.60;world.project(view);
    uniforms.rider.value.set(.5+.5*world.x,.5+.5*world.y);
    uniforms.aspect.value=size.x/size.y;uniforms.strength.value=strength;
    renderer.copyFramebufferToTexture(picture);
    const clear=renderer.autoClear;
    try{renderer.autoClear=false;renderer.render(pass,camera);}
    finally{renderer.autoClear=clear;}
  }
  return {prepare,render,dispose(){picture?.dispose();material.dispose();geometry.dispose();}};
}
