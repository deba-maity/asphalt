// Check the portable comparison directly from disk in the windowless browser.
const fs=require("node:fs"),path=require("node:path"),assert=require("node:assert/strict")
const {pathToFileURL}=require("node:url")
const {chromium}=require("../../qa/node_modules/playwright")
const cache=path.join(process.env.LOCALAPPDATA,"ms-playwright")
const shell=fs.readdirSync(cache).filter(k=>k.startsWith('chromium_headless_shell-')).sort().reverse().map(k=>path.join(cache,k,'chrome-headless-shell-win64','chrome-headless-shell.exe')).find(fs.existsSync)
const evidence=path.resolve(__dirname,"../../cache/cast16")
const release=!process.argv.includes("--draft")
const target=release?path.resolve(__dirname,"../../../exports/Mithila-Before-and-After.html"):path.join(evidence,"draft.html")
;(async()=>{
 const browser=await chromium.launch({headless:true,executablePath:shell,args:["--disable-gpu"]})
 try{
  const page=await browser.newPage({viewport:{width:1440,height:900},offline:true})
  const errors=[]
  page.on("pageerror",e=>errors.push(e.message))
  await page.goto(pathToFileURL(target).href,{timeout:60000})
  const size=await page.locator("option").count()
  assert.ok(size>=20)
  if(release)assert.equal(size,28)
  for(let i=0;i<size;i++){
    await page.selectOption("#scenes",String(i))
    const widths=await page.evaluate(async()=>Promise.all([...document.querySelectorAll("figure img")].map(async x=>{await x.decode();return x.naturalWidth})))
    assert.ok(widths.every(n=>n>=915))
  }
  await page.locator("#next").click()
  assert.equal(await page.inputValue("#scenes"),"0")
  await page.keyboard.press("ArrowLeft")
  assert.equal(await page.inputValue("#scenes"),String(size-1))
  await page.keyboard.press("ArrowRight")
  await page.locator("#late").click()
  assert.equal(await page.locator("dialog").isVisible(),true)
  await page.locator("#flip").click()
  assert.ok((await page.locator("#zoomed").innerText()).startsWith("Before"))
  await page.keyboard.press("Escape")
  assert.equal(await page.locator("dialog").isVisible(),false)
  for(const [w,h] of [[1440,900],[1280,720],[915,412],[390,844],[320,640]]){
    await page.setViewportSize({width:w,height:h})
    for(const mode of ["early","late","both"]){
      await page.locator('button[data-mode="'+mode+'"]').click()
      const obs=await page.evaluate(()=>[document.documentElement.scrollWidth,innerWidth,document.querySelectorAll("figure").length])
      assert.ok(obs[0]<=obs[1]+1,JSON.stringify(obs))
      assert.equal(await page.locator("figure:visible").count(),mode==="both"?2:1)
    }
    await page.evaluate(()=>scrollTo(0,0))
    if(w===1440||w===390)await page.screenshot({path:path.join(evidence,"review-"+w+".jpg"),type:"jpeg",quality:87,fullPage:true})
  }
  for(const item of await page.locator("#groups button").all()){
    await item.click()
    assert.equal(await item.getAttribute("aria-pressed"),"true")
  }
  assert.deepEqual(errors,[])
  console.log(size,"pairs at five viewport sizes. Navigation, grouping, enlarged frames, offline image decoding and keyboard controls passed.")
 }finally{await browser.close()}
})().catch(e=>{console.error(e.message);process.exitCode=1})
