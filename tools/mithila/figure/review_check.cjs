// Test the file in a disconnected profile. Only an explicit click on Play
// should ever take the reader to the public release.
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
const target=path.join(root,"exports/Mithila-Character-Review.html")
const evidence=path.join(root,"tools/cache/figure17/preview")
async function run(){
  assert.ok(shell)
  fs.mkdirSync(evidence,{recursive:true})
  const browser=await chromium.launch({headless:true,executablePath:shell,args:["--disable-gpu","--mute-audio"]})
  try{
    const page=await browser.newPage({viewport:{width:1440,height:900},offline:true,hasTouch:true})
    const errors=[],external=[]
    page.on("pageerror",e=>errors.push(e.message))
    page.on("request",req=>{if(/^https?:/.test(req.url()))external.push(req.url())})
    await page.goto(pathToFileURL(target).href,{timeout:90000})
    const count=await page.locator("option").count()
    assert.equal(count,67)
    const choose=i=>page.selectOption("#list",String(i))
    const decode=()=>page.evaluate(async()=>Promise.all(Array.from(document.querySelectorAll("figure img"),async img=>{
      await img.decode()
      return [img.naturalWidth,img.naturalHeight]
    })))
    for(let i=0;i<count;i++){
      await choose(i)
      const portrait=await page.getAttribute("#stage","data-model")==="yes"
      const size=portrait?[1024,944]:[1920,1080]
      assert.deepEqual(await decode(),[size,size],String(i))
    }
    await page.locator("#next").click()
    assert.equal(await page.inputValue("#list"),"0")
    await page.keyboard.press("ArrowLeft")
    assert.equal(await page.inputValue("#list"),String(count-1))
    await page.keyboard.press("ArrowRight")
    await page.locator(".new button").click()
    assert.equal(await page.locator("#zoom").isVisible(),true)
    assert.match(await page.getAttribute("#save","download"),/after\.png$/)
    await page.locator("#flip").click()
    assert.match(await page.innerText("#zoomTitle"),/Before$/)
    await page.keyboard.press("b")
    assert.match(await page.innerText("#zoomTitle"),/After$/)
    await page.keyboard.press("Escape")
    assert.equal(await page.locator("#zoom").isVisible(),false)
    for(const btn of await page.locator("#groups button").all()){
      await btn.click()
      assert.equal(await btn.getAttribute("aria-pressed"),"true")
    }
    for(const [width,height] of [[1440,900],[1280,720],[915,412],[768,1024],[390,844],[320,640]]){
      await page.setViewportSize({width,height})
      for(const i of [0,5]){
        await choose(i)
        await decode()
        for(const mode of ["old","new","pair","wipe"]){
          await page.locator('[data-view="'+mode+'"]').click()
          const status=await page.evaluate(()=>[document.documentElement.scrollWidth,innerWidth,document.querySelectorAll("figure").length])
          assert.ok(status[0]<=status[1]+1,JSON.stringify({width,height,i,mode,status}))
          assert.equal(await page.locator("figure:visible").count(),["old","new"].includes(mode)?1:2)
          if(mode==="wipe"){
            const box=await page.locator("#slider").boundingBox()
            await page.touchscreen.tap(box.x+box.width*.73,box.y+box.height*.4)
            assert.ok(+await page.inputValue("#slider")>60)
            const positions=await page.evaluate(()=>Array.from(document.querySelectorAll("figure img"),x=>{
              const r=x.getBoundingClientRect()
              return [r.x,r.y,r.width,r.height]
            }))
            assert.deepEqual(positions[0],positions[1])
          }
          if((width===1440||width===390)&&["pair","wipe"].includes(mode)){
            await page.evaluate(()=>scrollTo(0,0))
            await page.screenshot({path:path.join(evidence,"review-"+width+"-"+i+"-"+mode+".jpg"),type:"jpeg",quality:88,fullPage:true})
          }
        }
      }
    }
    assert.deepEqual(errors,[])
    assert.deepEqual(external,[])
    console.log(count+" pairs, "+(2*count)+" frames, 6 viewports, 4 modes, touch, zoom, keyboard and groups passed offline.")
  }finally{
    await browser.close()
  }
}
run().catch(e=>{console.error(e.message.slice(0,700),e.stack.split("\n").slice(-2));process.exitCode=1})
