import {BackSide,BoxGeometry,Mesh,ShaderLib,ShaderMaterial} from "three";

// The lighting probe is separate. Sampling the original 2D panorama at
// infinity avoids rendering and uploading six intermediate cube faces.
export function panorama(texture) {
  const material = new ShaderMaterial({
    name: "Panoramic sky",
    uniforms: {tEquirect: {value: texture}},
    vertexShader: `varying vec3 vWorldDirection;
      void main() {
        vWorldDirection = position;
        gl_Position = projectionMatrix * vec4(mat3(viewMatrix) * position, 1.);
        gl_Position.z = gl_Position.w;
      }`,
    fragmentShader: ShaderLib.equirect.fragmentShader,
    depthWrite: false, side: BackSide, toneMapped: false,
  });
  const sky = new Mesh(new BoxGeometry(2, 2, 2), material);
  sky.name = "District panorama";
  sky.frustumCulled = false;
  sky.renderOrder = -1000;
  return sky;
}
