import { preview } from "vite";
import { installLobby } from "../server/lobby.js";

const port = Number(process.env.PORT || 5173);
const server = await preview({
  preview: { host: "127.0.0.1", port, strictPort: true },
  plugins: [{
    name: "local-racing-build",
    configurePreviewServer(app) {
      app.middlewares.use((req, res, next) => {
        res.setHeader("X-Local-Game", "lets-race-baby");
        res.setHeader("X-Content-Type-Options", "nosniff");
        if (req.url === "/__game") {
          res.setHeader("Content-Type", "text/plain");
          res.end("lets-race-baby");
          return;
        }
        // Vite fingerprints the packaged media and code. Its HTML entry point
        // stays fresh while repeat visits can reuse the large files from disk.
        if (/^\/assets\/[^/?]+-[\w-]{8}\.[^/?]+(?:\?|$)/.test(req.url))
          res.setHeader("Cache-Control", "public, max-age=31536000, immutable");
        next();
      });
    },
  }],
});
installLobby(server.httpServer);
console.log("Let's Race Baby is ready on http://127.0.0.1:" + port + "/");
