"""Build the street-meet prelude from the shipped artwork. Pass an ffmpeg executable."""
import math
from pathlib import Path
import subprocess
import sys
import tempfile
import wave

import cv2
import numpy as np
from PIL import Image

cv2.setNumThreads(1)

folder = Path(__file__).resolve().parents[1] / "src" / "cinematic"
ffmpeg = sys.argv[1] if len(sys.argv) > 1 else "ffmpeg"
vertical = "--portrait" in sys.argv[2:]
width, height = (432,768) if vertical else (960,540)
fps, frames = 25, 365
duration = frames / fps
shoot = Image.open(folder.parents[1] / "scripts/art/meet-arrival.webp").convert("RGB")
shots = [shoot.crop((0,i*512+2,1024,(i+1)*512-2)) for i in range(3)]
garage=Image.open(folder/("paddock-portrait.webp" if vertical else "paddock.webp")).convert("RGB")
crowd=Image.open(folder.parents[1]/"scripts/art/meet-crowd.webp").convert("RGB")
people=[Image.open(folder/("walk-"+name+".webp")).convert("RGBA") for name in ("mira","vega","hana","sable","jules","noor")]
motion=[Image.open(folder/("gait-"+name+".webp")).convert("RGBA") for name in ("mira","vega","hana","sable","jules","noor")]
arrival=cv2.VideoCapture(str(folder.parents[1]/"artifacts/meet-roll-in.mp4"))
if not arrival.isOpened():
    raise RuntimeError("Capture the rolling cars with node scripts/meet-roll-in.mjs <ffmpeg> first")
bays=[(-2.16,.20,1.71),(.74,.22,1.73),(2.20,-.74,1.69),(-3.74,-.66,1.76),(-.74,-.92,1.67),(3.78,.12,1.71)]
wheel=np.asarray(shots[1])
wy,wx=np.mgrid[0:wheel.shape[0],0:wheel.shape[1]].astype(np.float32)
rx,ry=(wx-425)/95,(wy-245)/194
wheel_mask=np.clip((.97-np.hypot(rx,ry))*24,0,1)[...,None]
def smooth(t):
    t=max(0,min(1,t))
    return t*t*(3-2*t)

def crop(image,zoom,x,y):
    scale=max(width/image.width,height/image.height)*zoom
    sw,sh=width/scale,height/scale
    left,top=(image.width-sw)*x,(image.height-sh)*y
    return image.resize((width,height),Image.Resampling.BICUBIC,box=(left,top,left+sw,top+sh))

def paddock(t, pair=None):
    # Each pair gets its own shot, then pull back to the playable eye position.
    ease=smooth(t);home=6.25 if vertical else 7.8
    spread=.65 if vertical else 1
    if pair is None:
        z=home-2.2*(1-ease);x=1.12*(1-ease)
    else:
        x=sum(bays[i][0] for i in pair)*.5*spread + (ease-.5)*(.19 if vertical else .48)
        z=(2.7 if vertical else 3.35)-.18*ease
    focal=min(width*(1.08 if vertical else .94),height*1.46)
    horizon=height*(.445 if vertical else .42)
    iw,ih=garage.size;ref=min(iw*.75,ih*focal/height*.86)
    depth=z+13;scale=focal*(home+13)/(ref*depth);ref_y=ih*(.452 if vertical else .43)
    left=width/2-x*focal/depth-iw*scale/2;top=horizon-ref_y*scale
    image=crop(garage,1,.5,.5)
    room=garage.resize((round(iw*scale),round(ih*scale)),Image.Resampling.BICUBIC)
    image.paste(room,(round(left),round(top)))
    for i in sorted(range(len(people)),key=lambda i:bays[i][1]):
        p=people[i]
        bx,bz,actor_height=bays[i];bx*=spread;size=focal/(z-bz)
        if pair is not None and i==pair[0] and t<.70:
            cell=[0,1,2,1][int(t*8)%4]
            atlas=motion[i];cw=atlas.width//4
            p=atlas.crop((cell*cw,0,(cell+1)*cw,atlas.height))
            bx-=.46*(1-smooth(t/.70))
        h=round(actor_height*size);w=round(p.width*h/p.height)
        sprite=p.resize((w,h),Image.Resampling.LANCZOS)
        px=width*.5+(bx-x)*size;py=horizon+1.56*size
        image.paste(sprite,(round(px-w/2),round(py-h)),sprite)
    return image

def frame(t):
    if t<1.48:
        k=smooth(t/1.48)
        return crop(shots[0],1.14-.09*k,.30+.2*k,.52)
    if t<2.68:
        k=(t-1.48)/1.20;angle=3.3*(1-k)**2
        sx=425+(rx*math.cos(angle)+ry*math.sin(angle))*95
        sy=245+(-rx*math.sin(angle)+ry*math.cos(angle))*194
        rim=cv2.remap(wheel,sx,sy,cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)
        rotating=Image.fromarray(np.uint8(rim*wheel_mask+wheel*(1-wheel_mask)))
        return crop(rotating,1.08+.055*k,.40,.53)
    if t<3.88:
        k=smooth((t-2.68)/1.20)
        return crop(shots[2],1.18-.075*k,.42+.03*k,.30+.5*k)
    if t<5.36:
        k=smooth((t-3.88)/1.48)
        return crop(crowd,1.20-.12*k,.36+.15*k,.39)
    if t<8.36:
        wanted=min(74,round((t-5.36)*fps))
        if int(arrival.get(cv2.CAP_PROP_POS_FRAMES))!=wanted:arrival.set(cv2.CAP_PROP_POS_FRAMES,wanted)
        ok,bgr=arrival.read()
        if not ok:raise RuntimeError("Incomplete rolling-car film at frame "+str(wanted))
        return crop(Image.fromarray(cv2.cvtColor(bgr,cv2.COLOR_BGR2RGB)),1,.52,.50)
    for start,pair in [(8.36,(3,0)),(9.56,(4,1)),(10.76,(2,5))]:
        if t<start+1.20:
            return paddock((t-start)/1.20,pair)
    return paddock((t-11.96)/(duration-11.96-.04))

with tempfile.TemporaryDirectory() as tmp:
    tmp = Path(tmp)
    # A downshift, a tyre chirp, the door latch, then two steps into the meet.
    rate=44100
    t=np.arange(round(rate*duration))/rate
    rng=np.random.default_rng(268)
    wash=np.convolve(rng.standard_normal(len(t)),np.ones(15)/15,mode="same")
    hz=31+37*np.exp(-((t-.65)/.49)**2)+18*np.exp(-((t-1.46)/.19)**2)
    phase=2*np.pi*np.cumsum(hz)/rate
    growl=(.14*np.sin(phase)+.048*np.sin(phase*2)+.033*np.sin(phase*4))*(.78-.45*np.minimum(1,t/3))
    wash=wash*(.032+.14*np.exp(-((t-1.89)/.44)**2))
    for when in [2.71,3.64,4.38,5.09]:
        age=np.maximum(0,t-when);decay=(t>=when)*np.exp(-age*(36 if when<3 else 25))
        growl+=decay*(.11*np.sin(2*np.pi*(92 if when<3 else 61)*age)+.19*wash)
    # A real recorded engine blips outside the bay. Reflections trail the cut
    # inside, where the pressure and level both drop.
    raw=subprocess.check_output([ffmpeg,"-v","error","-i",str(folder.parent/"engines/gt.mp3"),
        "-ac","1","-ar",str(rate),"-f","f32le","-"])
    bank=np.frombuffer(raw,dtype="<f4")
    for when,band,gain in [(0,2,.63),(1.46,1,.38),(4.12,2,.46),(5.36,2,.75),(6.60,1,.46),(8.02,0,.25)]:
        age=np.maximum(0,t-when)
        rev=bank[(int(rate*1.5*band)+(rate*(age*.82+.25*age**2)).astype(int)%int(rate*1.5))%len(bank)]
        growl+=gain*rev*(t>=when)*(1-np.exp(-age*20))*np.exp(-age*2.1)
    fade=np.minimum(1,np.minimum(t/.12,(duration-t)/.17))
    stereo = np.stack(((growl+wash)*fade,(growl*.91+.031*np.sin(phase*.82)+wash)*fade),axis=1)
    wav = tmp / "engines.wav"
    with wave.open(str(wav),"wb") as output:
        output.setparams((2,2,rate,0,"NONE","not compressed"))
        output.writeframes((stereo*32767).astype("<i2").tobytes())
    mp4 = tmp / "lineup.mp4"
    command = [ffmpeg,"-hide_banner","-loglevel","error","-threads","1","-f","rawvideo","-pixel_format","rgb24",
               "-video_size",f"{width}x{height}","-framerate",str(fps),"-i","pipe:0","-i",str(wav),
               "-filter_threads","1","-c:v","libx264","-preset","medium","-crf","22","-threads","1","-pix_fmt","yuv420p",
               "-c:a","aac","-b:a","80k","-movflags","+faststart","-shortest","-y",str(mp4)]
    with subprocess.Popen(command,stdin=subprocess.PIPE) as encoder:
        for number in range(frames):
            encoder.stdin.write(frame(number/fps).tobytes())
        encoder.stdin.close()
        if encoder.wait():
            raise RuntimeError("Street-meet MP4 encoder failed")
    webm = tmp / "lineup.webm"
    subprocess.run([ffmpeg,"-hide_banner","-loglevel","error","-threads","1","-i",str(mp4),"-filter_threads","1",
                    "-c:v","libvpx-vp9","-cpu-used","5","-crf","34","-b:v","0","-threads","1","-c:a","libopus","-b:a","64k","-y",str(webm)],check=True)
    stem = "grid-lineup-portrait" if vertical else "grid-lineup"
    if not vertical:
        frame(.5).resize((720,405),Image.Resampling.LANCZOS).save(folder/"lineup-poster.webp", quality=82)
    else:
        frame(.5).save(folder/"arrival-portrait.webp",quality=82)
    (folder/(stem+".mp4")).write_bytes(mp4.read_bytes())
    (folder/(stem+".webm")).write_bytes(webm.read_bytes())
