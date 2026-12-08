"""Composite the spectator's phone and record its display corners for the game renderer."""
import json
import subprocess
import sys
from pathlib import Path

import cv2
import numpy as np

cache, target, ffmpeg = Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3]
root = Path(__file__).resolve().parents[1]
screen = np.float32([[628,309],[806,304],[817,413],[630,422]])
outline = np.float32([[592,316],[598,305],[619,299],[780,291],[785,280],[799,279],[814,291],[847,290],
                      [860,297],[863,330],[875,331],[881,325],[894,331],[903,343],[902,366],
                      [910,378],[916,385],[923,400],[932,422],[927,452],[918,476],[912,515],
                      [915,555],[910,594],[925,730],[743,730],[765,640],[777,614],[794,584],
                      [807,525],[815,497],[811,481],[796,455],[785,452],[776,442],[772,426],
                      [611,434],[597,428],[591,414]])

def source(ident):
    return cv2.VideoCapture(str(cache / f"{ident}.mp4"))

def read_at(cap, frame, last):
    if last < 0 or frame < last or frame-last > 6:
        cap.set(cv2.CAP_PROP_POS_FRAMES, frame)
        ok, image = cap.read()
    else:
        image = None
        for _ in range(frame-last):
            ok,image = cap.read()
    if image is None:
        raise ValueError("Source frame missing")
    return image

def transform(points, matrix):
    return cv2.perspectiveTransform(points.reshape(1,-1,2),matrix.astype(np.float64))[0]

hand, crowd, car = source(12719510), source(34676239), source(34676241)
out = subprocess.Popen([ffmpeg,"-loglevel","error","-y","-f","rawvideo","-pixel_format","bgr24",
    "-video_size","1280x720","-framerate","24","-i","pipe:0","-an","-c:v","libx264",
    "-preset","fast","-crf","15","-bf","0","-pix_fmt","yuv420p","-threads","3",
    "-color_primaries","bt709","-color_trc","bt709","-colorspace","bt709",str(target)], stdin=subprocess.PIPE)
track = []
# The live vehicle is photographed against this same moving crowd.
plates = np.zeros((4*216,8*384,3),np.uint8)
street=source(34676241)
last_street=-1
last = [-1,-1,-1]
motion = np.eye(3)
previous = None
try:
    for i in range(64):
        raw = []
        for n,(cap,at) in enumerate([(hand,.30), (crowd,3.08), (car,.38)]):
            rate = .40 if n == 0 else 1.0
            frame = round((at+rate*i/24)*cap.get(cv2.CAP_PROP_FPS))
            raw.append(read_at(cap,frame,last[n]));last[n]=frame
        fg,bg,display = raw
        gray = cv2.cvtColor(fg,cv2.COLOR_BGR2GRAY)
        if previous is not None:
            zone=np.zeros_like(previous)
            poly=transform(outline,motion).astype(np.int32)
            cv2.fillPoly(zone,[poly],255)
            zone=cv2.erode(zone,np.ones((3,3),np.uint8))
            # The image on the phone changes independently of the hand.
            cv2.fillPoly(zone,[transform(screen,motion).astype(np.int32)],0)
            points=cv2.goodFeaturesToTrack(previous,120,.003,3,mask=zone)
            new,status,_=cv2.calcOpticalFlowPyrLK(previous,gray,points,None,winSize=(19,19),maxLevel=3)
            usable=status.ravel()==1
            displacement=np.median(new[usable]-points[usable],axis=0)[0]
            motion[:2,2]+=displacement
        previous=gray
        corners=transform(screen,motion)
        # A nearby documentary camera tracks the raised hand. Retain some of
        # its natural movement inside the frame as the crowd shifts behind it.
        scale=2.47+i*.0017
        center=corners.mean(axis=0)
        x=547+(center[0]-screen.mean(axis=0)[0])*.27
        y=309+(center[1]-screen.mean(axis=0)[1])*.24
        crop=np.array([[scale,0,x-scale*center[0]],[0,scale,y-scale*center[1]],[0,0,1.]])
        in_frame=transform(corners,crop)
        mask=np.zeros_like(gray)
        cv2.fillPoly(mask,[transform(outline,motion).astype(np.int32)],255)
        # Feather the silhouette against the coloured street lamps.
        lum=gray.astype(np.float32)
        edge=np.clip((42-lum)/23,0,1)
        solid=cv2.erode(mask,np.ones((7,7),np.uint8)).astype(np.float32)/255
        mask=np.maximum(solid,edge*cv2.GaussianBlur(mask,(9,9),2)/255)
        mask=cv2.warpPerspective(mask,crop,(1280,720),flags=cv2.INTER_LINEAR)[:,:,None]
        foreground=cv2.warpPerspective(fg,crop,(1280,720),flags=cv2.INTER_CUBIC)
        # The wide is the same car meet as the preceding cut. Photograph the
        # screen in focus and let its real lights fall out of focus behind it.
        bg=cv2.resize(bg,(1280,720),interpolation=cv2.INTER_AREA)
        bg=cv2.GaussianBlur(bg,(0,0),8.2).astype(np.float32)*np.array([.81,.78,.83])
        composite=np.uint8(np.clip(bg*(1-mask)+foreground*mask,0,255))
        # Remove the concert picture under the bezel, including its lens bloom, before inserting the new display.
        bezel=np.zeros((720,1280),np.uint8)
        border=in_frame.mean(axis=0)+(in_frame-in_frame.mean(axis=0))*[1.105,1.12]
        cv2.fillPoly(bezel,[np.int32(border)],255)
        opacity=cv2.GaussianBlur(bezel,(9,9),1.7).astype(np.float32)[:,:,None]/255
        composite=np.uint8(composite*(1-opacity)+np.array([9,8,9])*opacity)
        if i%2==0:
            frame=round((5.10+i/24)*street.get(cv2.CAP_PROP_FPS))
            live=read_at(street,frame,last_street);last_street=frame
            plate=cv2.resize(live,(384,216),interpolation=cv2.INTER_AREA)
            plate=cv2.GaussianBlur(plate,(7,7),1.9).astype(np.float32)*np.array([.83,.80,.84])
            row,col=divmod(i//2,8)
            plates[row*216:(row+1)*216,col*384:(col+1)*384]=np.uint8(np.clip(plate,0,255))
        display=cv2.resize(display,(640,360),interpolation=cv2.INTER_AREA)
        surf=cv2.getPerspectiveTransform(np.float32([[0,0],[639,0],[639,359],[0,359]]),in_frame)
        pix=cv2.warpPerspective(display,surf,(1280,720),flags=cv2.INTER_LINEAR)
        alpha=cv2.warpPerspective(np.ones((360,640),np.float32),surf,(1280,720),flags=cv2.INTER_LINEAR)[:,:,None]
        composite=np.uint8(composite*(1-alpha)+pix*alpha)
        out.stdin.write(composite.tobytes())
        track.append([round(float(n),1) for n in in_frame.ravel()])
finally:
    out.stdin.close()
    status=out.wait()
    for cap in (hand,crowd,car,street):cap.release()
if status:raise RuntimeError("Phone shot encoding failed")
if not cv2.imwrite(str(root/"src/cinematic/grid-detail-backdrop.webp"),plates,[cv2.IMWRITE_WEBP_QUALITY,88]):
    raise ValueError("Could not write the moving street plate")
(root/"src/cinematic/grid-phone.json").write_text(json.dumps(track,separators=(",",":"))+"\n",encoding="utf8")
