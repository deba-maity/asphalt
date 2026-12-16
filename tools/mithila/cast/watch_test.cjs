// Load the review exactly as extracted, with networking disabled.
const path=require('node:path'),fs=require('node:fs'),assert=require('node:assert/strict')
const {pathToFileURL}=require('node:url')
const {chromium}=require('../../qa/node_modules/playwright')
const cache=path.join(process.env.LOCALAPPDATA,'ms-playwright')
const shell=fs.readdirSync(cache).filter(k=>k.startsWith('chromium_headless_shell-')).sort().reverse().map(k=>path.join(cache,k,'chrome-headless-shell-win64','chrome-headless-shell.exe')).find(fs.existsSync)
const store=path.resolve(__dirname,'../../cache/cast16')
const target=path.resolve(__dirname,process.argv.includes('--extracted')?'../../cache/cast16/review-unpacked':'../../../exports','Mithila-Review.html')
;(async()=>{
 const browser=await chromium.launch({headless:true,executablePath:shell,args:['--disable-gpu','--mute-audio']})
 const errors=[],results=[]
 let captions=0
 try{
   const page=await browser.newPage({offline:true,viewport:{width:1366,height:820}})
   page.on('pageerror',e=>errors.push(String(e)))
   page.on('request',r=>{if(/^https?:/i.test(r.url()))errors.push(r.url())})
   await page.goto(pathToFileURL(target).href)
   const video=page.locator('video')
   const loaded=()=>page.waitForFunction(()=>video.readyState>=2&&!video.seeking,null,{timeout:20000})
   await loaded()
   for(const [w,h] of [[1440,900],[1280,720],[915,412],[390,844],[320,640]]){
     await page.setViewportSize({width:w,height:h})
     const layout=await page.evaluate(()=>[innerWidth,document.documentElement.scrollWidth])
     assert.ok(layout[1]<=w+1,layout)
     if(w===1440||w===390)await page.screenshot({path:path.join(store,'watch-'+w+'.jpg'),type:'jpeg',quality:90,fullPage:true})
   }
   await page.setViewportSize({width:1280,height:820})
   for(const key of ['cast','pair','wedding','latest']){
     await page.locator('#'+key).click()
     await loaded()
     await page.evaluate(async()=>Promise.all([...document.images].map(im=>im.decode())))
     const chapters=page.locator('.jump')
     assert.equal(await chapters.count(),6)
     for(const i of [0,2,1,4,5,3]){
       await chapters.nth(i).click()
       await page.waitForFunction(i=>video.currentTime>scenes[i].start+.1 && video.currentTime<scenes[i].start+3&&video.readyState>=2&&selected===i&&!video.paused,i,{timeout:12000})
       await video.evaluate(v=>v.pause())
       assert.equal(await chapters.nth(i).getAttribute('aria-current'),'true')
     }
     const count=await page.evaluate(async()=>{
       for(const line of cues){
         const seeked=new Promise(r=>video.addEventListener('seeked',r,{once:true}))
         video.currentTime=(line[0]+line[1])*.5
         await seeked
         if(by('caption').hidden||by('speaker').textContent!==line[2]||by('words').textContent!==line[3])throw Error('Lost cue '+line[3])
       }
       return cues.length
     })
     captions+=count
     await page.locator('#dialogue').uncheck()
     assert.equal(await page.locator('#caption').isVisible(),false)
     await page.locator('#dialogue').check()
     assert.equal(await page.locator('#caption').isVisible(),true)
     const status=await video.evaluate(v=>[v.src.split('/').at(-1),v.duration,v.videoWidth,v.videoHeight,v.error?.message||null])
     assert.equal(status[4],null)
     assert.equal(await page.locator('#issue').isVisible(),false)
     console.log(...status)
     results.push(status)
   }
   assert.equal(captions,60)
   await page.locator('.jump').nth(3).click()
   await page.waitForFunction(()=>selected===3&&!video.seeking)
   await video.evaluate(v=>v.pause())
   assert.equal(new Set(results.map(r=>r[0])).size,4)
   await page.locator('#pair').click()
   await loaded()
   assert.equal(await page.locator('.jump').nth(3).getAttribute('aria-current'),'true')
   await page.locator('a[href$="After.html"]').click()
   await page.waitForSelector('figure img')
   assert.deepEqual(errors,[])
   fs.writeFileSync(path.resolve(__dirname,'../../../exports/ramayana-evidence/cast-player.json'),JSON.stringify({movies:results,chapters:24,captions,sizes:5,errors},null,2))
   console.log('Checked 24 chapter selections, 60 subtitle cues and offline gallery navigation')
 }finally{await browser.close()}
})().catch(err=>{console.error(err.message);process.exitCode=1})
