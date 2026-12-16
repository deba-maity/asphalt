// Local review only. The public game package does not include source evidence.
const fs=require('node:fs'),path=require('node:path');
const {pathToFileURL}=require('node:url');
const {chromium}=require('../../qa/node_modules/playwright');
const evidence=path.resolve(__dirname,'../../../exports/ramayana-evidence');
const destination=path.join(evidence,'mithila-review');
fs.mkdirSync(destination,{recursive:true});
const post='promise-newfilm02/',pre='promise-history01/',walk='promise-shots-final/';
const images={
 'before-arrival':pre+'line-0','before-sita':pre+'line-1','before-rama':pre+'line-2','before-vow':pre+'vow',
 'after-arrival':post+'line-0','after-sita':post+'line-6','after-rama':post+'line-7','after-vow':post+'vow',
 'ford':'promise-flock03/frame-4','festival':'promise-clip-market02/frame-4',
 'wheel':walk+'city-4-1-act-1600','pool':walk+'court-1-act','assembly':walk+'court-8-scene',
 'vigil':walk+'vigil-3-use-2500','circle':post+'line-5','fire':post+'line-9'
};
for(const [key,name] of Object.entries(images)){
    const src=path.join(evidence,name+'.jpg');
    if(!fs.existsSync(src))throw Error('Missing '+src);
    fs.copyFileSync(src,path.join(destination,key+'.jpg'));
}
const index=path.join(destination,'index.html');
fs.copyFileSync(path.join(__dirname,'review.html'),index);
const cache=path.join(process.env.LOCALAPPDATA,'ms-playwright');
const shell=fs.readdirSync(cache).filter(k=>k.startsWith('chromium_headless_shell-')).sort().reverse().map(k=>path.join(cache,k,'chrome-headless-shell-win64','chrome-headless-shell.exe')).find(fs.existsSync);
if(!shell)throw Error('Missing headless browser');
(async()=>{
 const browser=await chromium.launch({headless:true,executablePath:shell,args:['--disable-gpu','--mute-audio']});
 try {
   const page=await browser.newPage({viewport:{width:1600,height:1150}});
   const errors=[];
   page.on('pageerror',e=>errors.push(e.message));
   page.on('requestfailed',r=>{if(!r.failure()?.errorText?.includes('ERR_ABORTED'))errors.push(r.url());});
   await page.goto(pathToFileURL(index).href);
   const settle=()=>page.evaluate(()=>Promise.all([...document.images].map(i=>i.decode())));
   await settle();
   const width=await page.evaluate(()=>document.documentElement.scrollWidth);
   if(width>1600)throw Error('Horizontal overflow');
   await page.screenshot({path:path.join(destination,'before-and-after.jpg'),type:'jpeg',quality:96,clip:{x:0,y:0,width:1600,height:Math.ceil(await page.locator('#stills').evaluate(s=>s.getBoundingClientRect().bottom+12))}});
   for(const tag of ['arrival','sita','rama','vow']){
      await page.click('button[data-key="'+tag+'"]');
      await settle();
      const digest=await page.evaluate(()=>[document.getElementById('old').alt,document.getElementById('new').alt,document.getElementById('old').src,document.getElementById('new').src]);
      if(!digest.slice(2).every(x=>x.endsWith('-'+tag+'.jpg')))throw Error('Mismatched shot');
   }
   const videos=await page.evaluate(()=>[...document.querySelectorAll('video')].map(v=>[v.currentSrc.split('/').pop(),v.duration,v.videoWidth,v.videoHeight,v.error?.message]));
   console.log(videos);
   if(videos.some(v=>v[4]||!v[1]))throw Error('Video unavailable');
   await page.click('#playBoth');
   await page.waitForTimeout(1700);
   const timing=await page.evaluate(()=>[document.getElementById('early').currentTime,document.getElementById('late').currentTime]);
   console.log('Matched playback',timing);
   if(timing[0]<=13.08||timing[1]<=44.93||Math.abs(timing[1]-timing[0]-31.85)>.16)throw Error('Vow playback did not advance');
   await page.click('#pause');
   await page.click('#all');
   await page.waitForTimeout(650);
   await page.click('#pause');
   for(const w of [412,735,960]){
      await page.setViewportSize({width:w,height:820});
      await settle();
      if(await page.evaluate(()=>document.documentElement.scrollWidth>innerWidth))throw Error('Overflow at width '+w);
   }
   if(errors.length)throw Error(errors.join(','));
   fs.writeFileSync(path.join(evidence,'promise-delivery02','review.json'),JSON.stringify({videos,timing,errors},null,2));
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1});
