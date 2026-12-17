// Lay out the original Godot renders and the corresponding gameplay frames.
// No retouching, recolouring or changes to the subjects.
"use strict"
const fs=require("node:fs")
const path=require("node:path")
const assert=require("node:assert/strict")
const {pathToFileURL}=require("node:url")
const {chromium}=require("../../qa/node_modules/playwright")
const root=path.resolve(__dirname,"../../..")
const cache=path.join(process.env.LOCALAPPDATA,"ms-playwright")
const shell=fs.readdirSync(cache).filter(k=>k.startsWith("chromium_headless_shell-")).sort().reverse()
  .map(k=>path.join(cache,k,"chrome-headless-shell-win64","chrome-headless-shell.exe")).find(fs.existsSync)
const base=path.join(root,"exports/ramayana-evidence")
const output=path.join(base,"mithila-portraits")
const studio=path.join(root,"tools/cache/mithila-portraits")
const templates=path.join(root,"tools/cache/figure17/preview")
const people=[
  ["Rama","r","road-2-walk-2310","The road to Mithila"],
  ["Lakshmana","l","road-0-walk-3480","The brothers’ conversation"],
  ["Sita","s","wedding-6","Beside the sacred fire"]
]
const styles=`
*{box-sizing:border-box}
body{width:1960px;margin:0;padding:30px 40px 26px;background:#0b1919;color:#f9f0de;font:23px/1.2 "Segoe UI",Arial,sans-serif}
header,footer,.strip{display:flex;align-items:center;justify-content:space-between}
header{border-bottom:1px solid #927954;padding-bottom:19px}
h1{font:64px/1 Georgia,serif;margin:0;letter-spacing:-.03em}
.label,.number,.tag{letter-spacing:.18em;text-transform:uppercase;font-size:21px;color:#ebc08a;font-weight:600}
.brand{display:flex;gap:17px;align-items:center}
svg{color:#eac089;width:53px;fill:none;stroke:currentColor;stroke-width:1.4}
.columns{display:grid;grid-template-columns:1fr 1fr;gap:24px}
.strip{padding:19px 0 15px}
.rule{width:80%;height:1px;background:#98856466}
.tag{color:#c3c8bf;font-size:19px}
figure{margin:0;min-width:0}
.portraits{display:grid;grid-template-columns:40fr 60fr;gap:4px;margin-bottom:6px;align-items:center}
img{width:100%;display:block}
.portraits img{height:524px;object-fit:cover;object-position:center}
.game{aspect-ratio:16 / 9;object-fit:contain}
footer{font-size:22px;color:#c6d1c8;letter-spacing:.025em;padding-top:19px}
.caption{font:italic 27px/1 Georgia,serif;color:#efd4ac}
.scene{margin-top:7px}
.scene figcaption{font:31px/1.35 Georgia,serif;letter-spacing:.01em;color:#ecd2a9;margin-bottom:10px}
.scene+.scene{margin-top:23px}
`
const header=name=>`<header><h1>${name}</h1><div class="brand"><svg viewBox="0 0 48 38"><path d="M24 2Q8 22 24 33Q40 22 24 2ZM24 33Q8 30 7 10Q14 12 18 18M24 33Q40 30 41 10Q34 12 30 18M4 34H44M16 31Q6 29 2 22L9 23M32 31Q42 29 46 22L39 23"/></svg><span class="label">Ramayana · Mithila</span></div></header>`
const label=i=>`<div class="strip"><span class="label">${i?"After":"Before"}</span><span class="rule"></span></div>`
const src=file=>{
  assert.ok(fs.existsSync(file),file)
  return pathToFileURL(file).href
}
const action=(i,shot,place="")=>{
  const folder=place?"figure-"+place+(i?"-current":"-original"):(i?"figure-release":"figure-baseline")
  return `<img class="game" src="${src(path.join(base,folder,shot+".jpg"))}">`
}
const model=(i,id,view)=>`<img src="${src(path.join(studio,"fig-"+id+(i?"-final":"-original"),view+".png"))}">`
async function pageShot(page,body,id,expected){
  const file=path.join(templates,id+".html")
  fs.writeFileSync(file,`<!doctype html><html lang="en"><head><meta charset="utf-8"><style>${styles}</style></head><body>${body}</body></html>`)
  await page.goto(pathToFileURL(file).href)
  const measures=await page.evaluate(async()=>{
    await document.fonts.ready
    await Promise.all([...document.images].map(i=>i.decode()))
    return [document.images.length,document.documentElement.scrollWidth,document.body.scrollHeight]
  })
  assert.equal(measures[0],expected)
  assert.equal(measures[1],1960)
  const dest=path.join(output,id+".jpg")
  await page.screenshot({type:"jpeg",quality:97,fullPage:true,path:dest})
  console.log(id,measures[1],measures[2],fs.statSync(dest).size)
}
async function run(){
  assert.ok(shell)
  for(const folder of [output,templates])fs.mkdirSync(folder,{recursive:true})
  const browser=await chromium.launch({headless:true,executablePath:shell,args:["--disable-gpu","--mute-audio"]})
  try{
    const page=await browser.newPage({viewport:{width:1960,height:720},offline:true})
    for(const [name,id,shot,where] of people){
      const sides=[0,1].map(i=>`<figure>${label(i)}<div class="portraits">${model(i,id,"front")}${model(i,id,"close")}</div>${action(i,shot)}</figure>`).join("")
      await pageShot(page,`${header(name)}<div class="columns">${sides}</div><footer><span>Fixed-pose renders above · In-game captures below</span><span class="caption">${where}</span></footer>`,name.toLowerCase(),6)
    }
    const scenes=[
      ["The gardeners’ sluice","ford-5-scene-1850","scene"],
      ["The potters’ stall","city-1-walk-1.8-270-14","scene"],
      ["The lotus pool","court-2-walk--6.81-225-19","garden"],
      ["The wedding road","vigil-9-walk-7-180-5","scene"],
      ["The pavilion","wedding-5-walk-4950",""]
    ]
    const compare=scenes.map(([name,id,set])=>`<figure class="scene"><figcaption>${name}</figcaption><div class="columns">${action(0,id,set)}${action(1,id,set)}</div></figure>`).join("")
    await pageShot(page,`${header("From the ford to the fire")}<div class="columns">${label(0)}${label(1)}</div>${compare}<footer><span>In-game captures · Chapter I</span><span class="caption">Mithila</span></footer>`,"places",scenes.length*2)
  }finally{await browser.close()}
}
run().catch(e=>{console.error(e);process.exitCode=1})
