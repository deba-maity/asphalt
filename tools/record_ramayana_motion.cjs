// Record only frames produced by the game canvas. No desktop or microphone capture is involved.
const fs=require('node:fs');
const path=require('node:path');
module.exports=async function installRecorder(page,output) {
    await page.exposeFunction('saveRamayanaClip',(id,encoded)=>{
        if(!/^[a-z][a-z0-9-]*$/.test(id))throw new Error('Invalid motion clip name');
        fs.writeFileSync(path.join(output,id+'.webm'),Buffer.from(encoded,'base64'));
    });
    await page.addInitScript(()=>{
        let recording;
        const jobs=[];
        const taps=new Map();
        const connect=AudioNode.prototype.connect;
        AudioNode.prototype.connect=function(destination,...ports){
            const result=connect.call(this,destination,...ports);
            if(destination instanceof AudioDestinationNode && destination.context instanceof AudioContext){
                const context=destination.context;
                if(!taps.has(context))taps.set(context,context.createMediaStreamDestination());
                connect.call(this,taps.get(context),ports[0]||0,0);
            }
            return result;
        };
        window.ramayanaMotion=(name,start)=>{
            if(!start){
                if(recording?.name===name&&recording.writer.state==='recording')recording.writer.stop();
                return;
            }
            if(recording&&recording.writer.state==='recording')return;
            const canvas=document.getElementById('canvas');
            const stream=canvas.captureStream(30);
            // This track carries only the final game mix inside the test page.
            for(const [context,tap] of taps){
                if(context.state==='closed') continue;
                const track=tap.stream.getAudioTracks()[0];
                if(track){stream.addTrack(track.clone());break;}
            }
            const audio=stream.getAudioTracks().length>0;
            const types=audio?['video/webm;codecs=vp8,opus','video/webm;codecs=vp9,opus']:['video/webm;codecs=vp8','video/webm;codecs=vp9'];
            const type=types.find(x=>MediaRecorder.isTypeSupported(x));
            const writer=new MediaRecorder(stream,{mimeType:type,videoBitsPerSecond:6500000});
            const pieces=[];
            writer.ondataavailable=e=>{if(e.data.size)pieces.push(e.data);};
            jobs.push(new Promise((resolve,reject)=>{
                writer.onerror=e=>reject(e.error);
                writer.onstop=async()=>{
                    try{
                        stream.getTracks().forEach(t=>t.stop());
                        const bytes=new Uint8Array(await new Blob(pieces).arrayBuffer());
                        let binary='';
                        for(let i=0;i<bytes.length;i+=16384)binary+=String.fromCharCode(...bytes.subarray(i,i+16384));
                        await window.saveRamayanaClip(name,btoa(binary));
                        resolve();
                    }catch(err){reject(err);}
                };
            }));
            recording={writer,name};
            writer.start(250);
        };
        window.finishRamayanaMotion=async()=>{
            if(recording?.writer.state==='recording')recording.writer.stop();
            await Promise.all(jobs);
        };
    });
};
