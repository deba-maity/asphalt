import { defineConfig } from "vite";
import { readFile, readdir } from "node:fs/promises";
import { basename } from "node:path";
import { gzipSync } from "node:zlib";
import { packGLB, sharedModelTextures } from "./scripts/pack-glb.mjs";

let sharedTextures=new Map();
export default defineConfig({
  plugins: [{
    name: "lossless-race-models",
    apply: "build",
    enforce: "pre",
    async buildStart(){
      const dir=new URL("./src/models/fleet/",import.meta.url);
      const paths=(await readdir(dir)).filter(name=>name.endsWith(".glb")).map(name=>new URL(name,dir));
      sharedTextures=await sharedModelTextures(paths);
      for(const file of sharedTextures.values())this.emitFile({type:"asset",fileName:"assets/"+file.name,source:file.bytes});
    },
    async load(id) {
      const [path, search] = id.split("?");
      if (!path.endsWith(".glb") || !new URLSearchParams(search).has("race-model")) return;
      const source = await readFile(path);
      const original = gzipSync(source, {level:9});
      const packed = gzipSync(await packGLB(source,sharedTextures), {level:9});
      const ref = this.emitFile({type:"asset", name:basename(path)+".gz", source:packed.length < original.length ? packed : original});
      return "export default import.meta.ROLLUP_FILE_URL_" + ref + ";";
    },
  }],
  optimizeDeps: { entries: ["index.html", "scripts/asset-review.html", "scripts/grid-film.html"] },
  build: {
    target: "es2020",
    rollupOptions: {
      input: ["index.html", "credits.html"],
      output: {
        manualChunks(id) {
          if (id.includes("meshopt_decoder_reference")) return "mesh-decoder-js";
          if (id.includes("meshopt_decoder.module")) return "mesh-decoder";
          if (id.includes("fflate.module")) return "inflate";
          if (id.includes("three/examples/jsm/postprocessing")) {
            return "postprocessing";
          }

          if (id.includes("node_modules/three")) {
            return "three";
          }

          if (id.includes("node_modules")) {
            return "vendor";
          }
        },
      },
    },
  },
});
