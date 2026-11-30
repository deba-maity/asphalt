import { defineConfig } from "vite";

export default defineConfig({
  optimizeDeps: { entries: ["index.html", "scripts/asset-review.html", "scripts/grid-film.html"] },
  build: {
    target: "es2020",
    rollupOptions: {
      output: {
        manualChunks(id) {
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
