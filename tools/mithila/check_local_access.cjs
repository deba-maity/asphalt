// Run a real Web export on loopback using the game's existing input observer.
const fs = require("node:fs")
const http = require("node:http")
const path = require("node:path")
const assert = require("node:assert/strict")
const {chromium} = require("../qa/node_modules/playwright")
const root = path.resolve(process.argv[2])
const districts = process.argv.includes("--districts")
const terrain = districts || process.argv.includes("--terrain")
const gameplayOnly = process.argv.includes("--gameplay-only")
const pageSource = fs.readFileSync(path.join(root, "index.html"), "utf8")
  .replace('"args":[]', '"args":'+JSON.stringify(["--","--external-input","--mithila-preview","--label=web-options",
    ...(terrain?["--inspect-promise"]:[])]))
const server = http.createServer((req, res) => {
  const file = req.url.split("?")[0].slice(1) || "index.html"
  if (!/^index[.][a-z0-9.\-]+$/.test(file) || !fs.existsSync(path.join(root,file))) {
    res.writeHead(404).end()
    return
  }
  const mime = {".wasm":"application/wasm", ".html":"text/html", ".js":"application/javascript", ".png":"image/png"}
  res.writeHead(200, {"Content-Type":mime[path.extname(file)] || "application/octet-stream",
                      "Cross-Origin-Opener-Policy":"same-origin", "Cross-Origin-Embedder-Policy":"require-corp"})
  if (file === "index.html") res.end(pageSource)
  else fs.createReadStream(path.join(root,file)).pipe(res)
})

async function run() {
  await new Promise(resolve => server.listen(0, "127.0.0.1", resolve))
  const cache = path.join(process.env.LOCALAPPDATA || "", "ms-playwright")
  const executablePath = fs.existsSync(cache) ? fs.readdirSync(cache)
    .filter(k => k.startsWith("chromium_headless_shell-")).sort().reverse()
    .map(k => path.join(cache,k,"chrome-headless-shell-win64","chrome-headless-shell.exe"))
    .find(p => fs.existsSync(p)) : undefined
  const gpu = process.platform === "win32" && !process.argv.includes("--software")
  const browser = await chromium.launch({executablePath, headless:true, args:["--mute-audio",
    ...(gpu ? ["--enable-webgl","--enable-gpu","--use-angle=d3d11"] : ["--enable-unsafe-swiftshader"])]})
  try {
    const page = await browser.newPage({viewport:{width:1280,height:720}, locale:"en-US",timezoneId:"Asia/Kolkata"})
    // Observe the actual Web Audio mix upstream of Chromium's muted output.
    // Keep all of the game's original Web Audio connections in place.
    await page.addInitScript(()=>{
      const connect=AudioNode.prototype.connect
      const outputs=new WeakSet()
      const meters=[]
      window.mixProbe={peak:0,windows:0}
      AudioNode.prototype.connect=function(target,...args) {
        const link=connect.call(this,target,...args)
        if(target===this.context.destination && !outputs.has(this)) {
          const meter=this.context.createAnalyser()
          meter.fftSize=1024
          connect.call(this,meter)
          meters.push([meter,new Float32Array(meter.fftSize)])
          outputs.add(this)
        }
        return link
      }
      setInterval(()=>{
        if(!window.ramayanaInputState?.presentation?.playing)return
        for(const [meter,samples] of meters) {
          meter.getFloatTimeDomainData(samples)
          const peak=Math.max(...samples)
          if(peak>.0001)window.mixProbe.windows++
          window.mixProbe.peak=Math.max(window.mixProbe.peak,peak)
        }
      },60)
    })
    const errors = []
    page.on("pageerror", e=>errors.push(String(e)))
    page.on("console", m=>{
      const line=m.text()
      if (/SCRIPT ERROR|ERROR:|shader error/i.test(line)) errors.push(line.slice(0,220))
      if (/RAMAYANA_TITLE_READY/.test(line)) console.log(line)
    })
    page.setDefaultTimeout(60000)
    const read = ()=>page.evaluate(()=>window.ramayanaInputState)
    const find = async text=>{
      await page.waitForFunction(label => Object.keys(window.ramayanaInputState?.buttons || {}).some(k=>k.includes(label)),text)
      const state=await read()
      const name=Object.keys(state.buttons).find(k=>k.includes(text))
      return state.buttons[name]
    }
    const click = async label=>{
      const [x,y]=await find(label)
      console.log("Select",label)
      await page.mouse.click(1280*x,720*y)
      await page.waitForTimeout(380)
    }
    const capture = async name=>{
      if (process.env.GAME_QA_DIR) await page.screenshot({path:path.join(process.env.GAME_QA_DIR,name+".png")})
    }
    try {
      await page.goto("http://127.0.0.1:"+server.address().port+"/")
      await click("Settings and access")
      await click("Difficulty, speech")
      assert.equal((await read()).speech_language,"hi")
      assert.equal((await read()).difficulty,2,"First run should select Medium")
      await click("Very Easy")
      await click("English")
      assert.equal((await read()).speech_language,"en")
      assert.equal((await read()).difficulty,0)
      if (!gameplayOnly) {
        await click("Campaign access and prices")
        await capture("game-access")
        for (const price of ["INR 25","INR 200"]) {
          await click(price)
          await click("Cancel")
          await click(price)
          await click("Confirm test order")
          await find("INR 25")
        }
        await click("Back")
      }
      const save=await page.evaluate(()=>Object.values(localStorage).find(v=>v.includes("[sound]")))
      assert.match(save,/difficulty=0/)
      assert.match(save,/speech="en"/)
      await click("Hindi")
      assert.equal((await read()).speech_language,"hi")
      await click("Back")
      await click("Back")
      await page.evaluate(()=>{
        window.gameDialogueProbe={seen:[],actual:false,loading:[]}
        const timer=setInterval(()=>{
          const s=window.ramayanaInputState
          if(s?.mode!=="story")return
          const p=s.presentation
          const probe=window.gameDialogueProbe
          if(s.opening_load && probe.loading.at(-1)?.stage!==s.opening_load.stage){
            probe.loading.push({...s.opening_load,buttons:Object.keys(s.buttons),line:s.line})
          }
          if(p?.playing && p.bank==="hi" && p.pose_seconds>.05) {
            probe.actual={...p}
            clearInterval(timer)
          }
          if(probe.seen.length<16 && probe.seen.at(-1)?.voice!==p?.voice)probe.seen.push({...p})
        },60)
      })
      await click("Begin in Mithila")
      await page.waitForFunction(()=>window.ramayanaInputState?.mode==="story")
      if((await read()).opening_load)await capture("road-loading")
      await page.waitForFunction(()=>window.gameDialogueProbe.actual,null,{timeout:155000})
      const phases=await page.evaluate(()=>window.gameDialogueProbe.loading)
      for (const phase of phases) {
        assert.ok(phase.buttons.includes("Pause"))
        assert.ok(!phase.buttons.some(key=>["Next","Forward","Back","Skip scene"].includes(key)))
        assert.equal(phase.line,0)
        assert.ok(phase.progress>=0 && phase.progress<=1)
      }
      console.log("Road loading",phases.map(x=>x.stage))
      assert.ok(!(await read()).opening_load)
      console.log("Playing Hindi", await page.evaluate(()=>window.gameDialogueProbe.actual.voice))
      await page.waitForTimeout(3000)
      await capture("road")
      if (process.argv.includes("--approach")) {
        // Check the reverse angle and the first unobstructed view of the river.
        await page.waitForFunction(()=>window.ramayanaInputState.line===1,null,{timeout:35000})
        await page.waitForTimeout(950)
        await capture("far-bank")
        await page.waitForTimeout(3600)
        await capture("approach")
        const view=await read()
        console.log("Approach",view.line,view.render_sample)
      }
      assert.equal((await read()).scene,"road")
      const mix=await page.evaluate(()=>window.mixProbe)
      console.log("Web audio during dialogue",mix)
      assert.ok(mix.peak>.001 && mix.windows>1,"Silent Web Audio output during opening")
      if (terrain) {
        const extra=districts?["city","ayodhya","openwater","highlanes","himalaya","suvela","pushpaka"]:[]
        for (const area of ["ford", "chitrakuta",...extra]) {
          const start=Date.now()
          await page.evaluate(area=>{window.mithilaInspection={area,leg:0}},area)
          await page.waitForFunction(area=>window.ramayanaInputState?.scene===area && window.ramayanaInputState.ready,area, {timeout:155000})
          const ready=await read()
          const loadingMs=Date.now()-start
          // Ready can be published by the frame which starts a synchronous import.
          // Report the transition separately from sustained rendering in the new area.
          if(ready.render_sample) {
            await page.waitForFunction(({area,frame})=>{
              const state=window.ramayanaInputState
              return state?.scene===area && state.ready && state.render_sample?.frames>=frame+3
            },{area,frame:ready.render_sample.frames},{timeout:60000})
          }
          const first=await read()
          const transitionMs=Date.now()-start
          await page.waitForTimeout(2500)
          const last=await read()
          await capture(area)
          console.log("Loaded",area,last.part)
          if (first.render_sample && last.render_sample) {
            const frames=last.render_sample.frames-first.render_sample.frames
            const elapsed=last.presentation.now_us-first.presentation.now_us
            assert.ok(frames>0 && elapsed>0,"No new rendered frame in "+area)
            console.log("DRAW",area,JSON.stringify({loadingMs,transitionMs,frames,elapsed_ms:Math.round(elapsed/1000),
              fps:Number((frames*1e6/elapsed).toFixed(1)),calls:last.render_sample.calls,
              primitives:last.render_sample.primitives,static_MiB:last.resources[3]?Math.round(last.resources[3]/1048576):null}))
          }
        }
      }
      assert.deepEqual(errors.slice(0,8),[])
      console.log("PASS loopback Web build, settings, save and opening scene",
        gameplayOnly ? "(gameplay only)" : "and both preview purchase flows")
    } catch (error) {
      const data=await read()
      const probe=await page.evaluate(()=>window.gameDialogueProbe)
      console.error(errors.slice(0,8),data?.mode,data?.scene,Object.keys(data?.buttons||{}),JSON.stringify([data?.presentation,probe]).slice(0,1000))
      await capture("blocked")
      throw error
    }
  } finally {await browser.close()}
}
run().catch(e=>{console.error(e);process.exitCode=1}).finally(()=>server.close())
