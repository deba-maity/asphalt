// Start the dev server, then pass its URL and an output WebP file.
import {writeFile} from "node:fs/promises";
import {chromium} from "playwright";
const [base,output]=process.argv.slice(2);
if(!output)throw Error("Pass a development server URL and an output WebP path.");
const browser=await chromium.launch({headless:true,args:[
  ...(process.platform==="win32"?["--use-angle=d3d11"]:[]),"--num-raster-threads=1","--renderer-process-limit=1",
]});
try{
  const page=await browser.newPage({viewport:{width:400,height:230}}),errors=[];
  page.on("pageerror",e=>errors.push(e.message));
  await page.goto(new URL("scripts/asset-review.html",base).href);
  await page.waitForFunction(()=>window.ready,null,{timeout:60000});
  const image=await page.evaluate(async()=>{
    const {photograph,vehicles}=window.review,columns=6,w=216,h=126;
    const atlas=document.createElement("canvas");
    atlas.width=w*columns;atlas.height=h*Math.ceil(vehicles.length/columns);
    const sheet=atlas.getContext("2d"),scratch=document.createElement("canvas");
    scratch.width=400;scratch.height=230;
    const ctx=scratch.getContext("2d",{willReadFrequently:true});
    sheet.imageSmoothingQuality="high";
    for(let i=0;i<vehicles.length;i++){
      const rendered=photograph(i);
      // A transparent real studio render, including tyre contact shadows.
      ctx.clearRect(0,0,400,230);ctx.drawImage(rendered,0,0);
      const {data}=ctx.getImageData(0,0,400,230);
      let left=400,top=230,right=-1,bottom=-1;
      for(let y=0;y<230;y++)for(let x=0;x<400;x++){
        if(data[(y*400+x)*4+3]<105)continue;
        left=Math.min(left,x);right=Math.max(right,x);
        top=Math.min(top,y);bottom=Math.max(bottom,y);
      }
      if(right<=left || bottom<=top || left===0 || top===0 || right===399 || bottom===229)
        throw Error("Incomplete studio portrait for "+vehicles[i]);
      const sw=right-left+1,sh=bottom-top+1,scale=Math.min((w-12)/sw,(h-12)/sh);
      const width=sw*scale,height=sh*scale;
      sheet.drawImage(scratch,left,top,sw,sh,(i%columns)*w+(w-width)/2,
        Math.floor(i/columns)*h+(h-height)/2,width,height);
      await new Promise(resolve=>setTimeout(resolve,60));
    }
    return atlas.toDataURL("image/webp",.88).split(",")[1];
  });
  if(errors.length)throw Error(errors.join("\n"));
  await writeFile(output,Buffer.from(image,"base64"));
}finally{await browser.close();}
