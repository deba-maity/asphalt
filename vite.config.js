import { defineConfig } from "vite";
import { readFile } from "node:fs/promises";
import { basename } from "node:path";
import { gzipSync } from "node:zlib";
import { packGLB } from "./scripts/pack-glb.mjs";

export default defineConfig({
  plugins: [{
    name: "lossless-race-models",
    apply: "build",
    enforce: "pre",
    async load(id) {
      const [path, search] = id.split("?");
      if (!path.endsWith(".glb") || !new URLSearchParams(search).has("race-model")) return;
      const source = await readFile(path);
      const original = gzipSync(source, {level:9});
      const packed = gzipSync(await packGLB(source), {level:9});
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
