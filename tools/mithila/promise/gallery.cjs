// Render a local proof sheet from actual engine captures. The images are linked as shot.
const fs=require('node:fs'),path=require('node:path');
const {pathToFileURL}=require('node:url');
const {chromium}=require('../../qa/node_modules/playwright');
const root=path.resolve(__dirname,'../../..');
const opt=(key,def='')=>process.argv.find(a=>a.startsWith('--'+key+'='))?.split('=')[1]||def;
const folder=path.join(root,'exports','ramayana-evidence',opt('label'));
const images=opt('shots')?opt('shots').split(',').map(f=>f+'.jpg'):fs.readdirSync(folder).filter(x=>/\.jpg$/i.test(x)&&!x.includes('sheet'));
const columns=Number(opt('columns','3')),w=Number(opt('width','384'));
const key=opt('name','proof-sheet');
const cache=path.join(process.env.LOCALAPPDATA,'ms-playwright');
const shell=fs.readdirSync(cache).filter(k=>k.startsWith('chromium_headless_shell-')).sort().reverse().map(k=>path.join(cache,k,'chrome-headless-shell-win64','chrome-headless-shell.exe')).find(fs.existsSync);
if(!shell) throw Error('A headless shell is required');
(async()=>{
 const title=opt('title','Mithila');
 const html='<!doctype html><meta charset="utf-8"><title>'+title+'</title>'+
  '<style>body{font:15px system-ui;background:#0f1919;color:#f3e1b7;margin:0}section{display:grid;grid-template-columns:repeat('+columns+',1fr);gap:4px}img{display:block;width:100%}div{padding:5px 10px 10px}a{color:inherit;text-decoration:none}</style>'+
  '<section>'+images.map(file=>'<a href="'+file+'"><img src="'+file+'"><div>'+file.replace(/\.jpg$/i,'')+'</div></a>').join('')+'</section>';
 const dest=path.join(folder,key+'.html');
 fs.writeFileSync(dest,html);
 const b=await chromium.launch({headless:true,executablePath:shell,args:['--disable-gpu']});
 try{
   const p=await b.newPage({viewport:{width:w*columns,height:125}});
   await p.goto(pathToFileURL(dest).href);
   await p.evaluate(()=>Promise.all(Array.from(document.images).map(img=>img.decode())));
   await p.screenshot({path:path.join(folder,key+'.jpg'),type:'jpeg',quality:93,fullPage:true});
 }finally{await b.close();}
})().catch(e=>{console.error(String(e));process.exitCode=1;});
