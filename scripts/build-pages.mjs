import {mkdir,readFile,writeFile} from "node:fs/promises";
import path from "node:path";
import {fileURLToPath} from "node:url";
import {build} from "vite";

const root=fileURLToPath(new URL("../",import.meta.url));
const output=path.resolve(root,process.argv[2] || "artifacts/pages");
const previous="/asphalt/nightshift/", current="/asphalt/apex-alibi/";
const oldDir=path.join(output,"nightshift"), newDir=path.join(output,"apex-alibi");
await build({root,base:previous,build:{outDir:oldDir}});
await mkdir(newDir,{recursive:true});

// Both entry points load the same immutable model and media URLs. Existing
// saves, shared challenge fragments and bookmarks still work from either.
for(const name of ["index.html","credits.html"]){
  const canonical=current+(name==="index.html"?"":name);
  const html=(await readFile(path.join(oldDir,name),"utf8")).replace("</head>",
    '<link rel="canonical" href="https://deba-maity.github.io'+canonical+'">\n</head>');
  await writeFile(path.join(oldDir,name),html);
  const alias=html.replaceAll('href="assets/', 'href="'+previous+'assets/');
  await writeFile(path.join(newDir,name),alias);
}
console.log("Apex Alibi Pages entries built in "+output);
