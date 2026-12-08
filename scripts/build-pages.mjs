import {mkdir,readFile,writeFile} from "node:fs/promises";
import path from "node:path";
import {fileURLToPath} from "node:url";
import {build} from "vite";

const root=fileURLToPath(new URL("../",import.meta.url));
const output=path.resolve(root,process.argv[2] || "artifacts/pages");
const previous="/asphalt/nightshift/", current="/asphalt/lets-race-baby/";
const oldDir=path.join(output,"nightshift"), newDir=path.join(output,"lets-race-baby"), aliasDir=path.join(output,"apex-alibi");
await build({root,base:previous,build:{outDir:oldDir}});
await mkdir(newDir,{recursive:true});
await mkdir(aliasDir,{recursive:true});

// Both entry points load the same immutable model and media URLs. Existing
// saves, shared challenge fragments and bookmarks still work from either.
for(const name of ["index.html","credits.html"]){
  const canonical=current+(name==="index.html"?"":name);
  const rootURL="https://deba-maity.github.io", pageURL=rootURL+canonical;
  const preview=name==="index.html" ? [
    '<meta property="og:url" content="'+pageURL+'">',
    '<meta property="og:image" content="'+rootURL+previous+'lets-race-baby-share.webp">',
    '<meta property="og:image:alt" content="A hatchback and sedan at the street meet in Let’s Race Baby">',
  ] : [];
  const html=(await readFile(path.join(oldDir,name),"utf8")).replace("</head>",
    [...preview,'<link rel="canonical" href="'+pageURL+'">',"</head>"].join("\n"));
  await writeFile(path.join(oldDir,name),html);
  const alias=html.replaceAll('href="assets/', 'href="'+previous+'assets/');
  await writeFile(path.join(newDir,name),alias);
  await writeFile(path.join(aliasDir,name),alias);
}
console.log("Let’s Race Baby Pages entries built in "+output);
