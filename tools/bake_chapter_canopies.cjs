// Bake eight calibrated views of each original tree. Chromium headless shell has no desktop surface.
const fs = require('node:fs');
const path = require('node:path');
const http = require('node:http');
const { chromium } = require('./qa/node_modules/playwright');
const root = path.resolve(__dirname,'..');
const project = path.join(root,'ramayana');
const engine = path.join(__dirname,'qa/node_modules/three');
const cache = path.join(root,'tools/cache/chapter-canopy');
fs.mkdirSync(cache,{recursive:true});

const server = http.createServer((req,res)=>{
    const url = new URL(req.url,'http://localhost');
    if(url.pathname==='/'){
        res.setHeader('Content-Type','text/html');
        return res.end('<script type="importmap">{"imports":{"three":"/three/build/three.module.js"}}</script>');
    }
    const directory = url.pathname.startsWith('/three/') ? engine : project;
    const rel = decodeURIComponent(url.pathname.slice(directory===engine ? '/three/'.length : 1));
    const name = path.resolve(directory,rel);
    if(!name.startsWith(directory+path.sep)||!fs.existsSync(name)){res.writeHead(404);return res.end();}
    res.setHeader('Content-Type',({'.js':'text/javascript','.glb':'model/gltf-binary','.webp':'image/webp'})[path.extname(name)]||'application/octet-stream');
    fs.createReadStream(name).pipe(res);
});

(async()=>{
    await new Promise(resolve=>server.listen(0,'127.0.0.1',resolve));
    const browserDir=path.join(process.env.LOCALAPPDATA,'ms-playwright');
    const shell=fs.readdirSync(browserDir).filter(n=>n.startsWith('chromium_headless_shell-')).sort().reverse()
        .map(n=>path.join(browserDir,n,'chrome-headless-shell-win64','chrome-headless-shell.exe')).find(n=>fs.existsSync(n));
    if(!shell)throw new Error('Dedicated headless shell is required');
    let browser;
    try{
        browser=await chromium.launch({executablePath:shell,headless:true,args:['--use-angle=d3d11','--enable-gpu','--disable-software-rasterizer']});
        const page=await browser.newPage();
        await page.goto('http://127.0.0.1:'+server.address().port+'/');
        await page.exposeFunction('saveTreeView',(name,view,b64)=>{
            if(!['banyan','sapling'].includes(name)||!Number.isInteger(view)||view<0||view>7)throw new Error('Invalid view');
            fs.writeFileSync(path.join(cache,name+'-'+view+'.png'),Buffer.from(b64,'base64'));
        });
        const framing=await page.evaluate(async()=>{
            const T=await import('three');
            const {GLTFLoader}=await import('/three/examples/jsm/loaders/GLTFLoader.js');
            const renderer=new T.WebGLRenderer({alpha:true,antialias:true,preserveDrawingBuffer:true});
            renderer.setSize(512,512,false);
            renderer.setClearColor(0,0);
            renderer.outputColorSpace=T.SRGBColorSpace;
            const scene=new T.Scene();
            scene.add(new T.HemisphereLight(0xfff8d4,0x8ca5a5,2.05));
            const sun=new T.DirectionalLight(0xffe8a7,2.1);
            sun.position.set(4,7,3);scene.add(sun);
            const result={};
            for(const name of ['banyan','sapling']){
                const model=(await new GLTFLoader().loadAsync('/sets/'+name+'.glb')).scene;
                scene.add(model);model.updateMatrixWorld(true);
                const box=new T.Box3().setFromObject(model);
                const halfWidth=Math.max(Math.hypot(box.min.x,box.min.z),Math.hypot(box.max.x,box.max.z),
                    Math.hypot(box.min.x,box.max.z),Math.hypot(box.max.x,box.min.z))*1.027;
                const bottom=box.min.y-.055;
                const top=box.max.y+.07;
                const halfHeight=(top-bottom)*.5;
                const mid=(top+bottom)*.5;
                const cam=new T.OrthographicCamera(-halfWidth,halfWidth,halfHeight,-halfHeight,.02,120);
                result[name]={width:2*halfWidth,height:2*halfHeight,mid};
                for(let j=0;j<8;j++){
                    const a=j*Math.PI/4.;
                    cam.position.set(Math.sin(a)*31,mid,Math.cos(a)*31);
                    cam.lookAt(0,mid,0);cam.updateMatrixWorld();
                    renderer.render(scene,cam);
                    await window.saveTreeView(name,j,renderer.domElement.toDataURL('image/png').split(',')[1]);
                }
                scene.remove(model);
            }
            renderer.dispose();
            return result;
        });
        fs.writeFileSync(path.join(cache,'framing.json'),JSON.stringify(framing,null,2));
        console.log(framing);
    }finally{
        if(browser)await browser.close();
        await new Promise(r=>server.close(r));
    }
})().catch(reason=>{console.error(reason);process.exitCode=1;server.close();});
