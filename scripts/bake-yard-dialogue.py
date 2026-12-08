"""Bake the recorded dialogue onto the illustrated cast. Offline: MediaPipe 0.10, OpenCV, NumPy, FFmpeg."""
import argparse
import subprocess
from pathlib import Path
import cv2
import mediapipe as mp
import numpy as np

ART = Path(__file__).resolve().parents[1] / "src/cinematic"
RATE = 24
CUES = ("intro", "brief", "ride", "win", "loss", "invite")
CAST = ("mira", "vega", "hana", "sable", "jules", "noor")

def render(person, ffmpeg, detector):
    photo = cv2.imread(str(ART / f"yard-{person}.webp"))
    h,w = photo.shape[:2]
    detected = detector.process(cv2.cvtColor(photo, cv2.COLOR_BGR2RGB))
    if not detected.multi_face_landmarks:
        raise RuntimeError("Missing face on " + person)
    faces = [np.array([(p.x*w,p.y*h) for p in face.landmark]) for face in detected.multi_face_landmarks]
    face = min(faces,key=lambda p: abs(p[1,0]-w*.52))
    nose = face[1]
    left,right = face[61],face[291]
    mouth = (face[13]+face[14])*.5
    span = np.linalg.norm(right-left)
    axis = (right-left)/span
    if axis[0] < 0: axis=-axis
    down = np.array([-axis[1],axis[0]])
    yy,xx = np.mgrid[0:h,0:w].astype("float32")
    def coordinates(center):
        return (xx-center[0])*axis[0]+(yy-center[1])*axis[1],(xx-center[0])*down[0]+(yy-center[1])*down[1]
    u,v=coordinates(mouth)
    lip = np.exp(-((u/(span*.50))**4+(v/(span*.23))**2))
    jaw = np.exp(-((u/(span*.73))**4+((v-span*.30)/(span*.36))**2))
    # Displace about the recorded lip seam along the actor's own tilted face plane.
    opening = lip*(.56+.44*np.tanh(v/max(1,span*.029))) + jaw*.38
    shape = lip*u*.035
    blinkfield = np.zeros_like(xx)
    for a,b,upper,lower in [(33,133,159,145),(362,263,386,374)]:
        center=(face[upper]+face[lower])*.5;eu,ev=coordinates(center)
        wide=np.linalg.norm(face[a]-face[b]);height=max(2,np.linalg.norm(face[upper]-face[lower]))
        blinkfield += np.exp(-((eu/(wide*.49))**4+(ev/(height*.98))**2))*height*.82
    hu,hv=coordinates(nose);head=np.exp(-((hu/(span*1.45))**4+(hv/(span*1.92))**4))
    folder=ART/"yard-talk";folder.mkdir(exist_ok=True)
    for cue in CUES:
        voice=ART/"voices"/f"{person}-yard-{cue}.mp3"
        raw=subprocess.check_output([ffmpeg,"-v","error","-i",str(voice),"-ac","1","-ar","16000","-f","f32le","pipe:1"])
        samples=np.frombuffer(raw,dtype="<f4")
        slices=[samples[round(i*16000/RATE):round((i+1)*16000/RATE)] for i in range(int(np.ceil(len(samples)*RATE/16000)))]
        db=np.array([np.sqrt(np.mean(bit**2)) for bit in slices])
        energy=np.clip((db-.006)/max(.035,np.quantile(db,.88)),0,1)
        energy=np.convolve(energy,[.18,.55,.27],"same")
        out=folder/f"{person}-{cue}.mp4"
        cmd=[ffmpeg,"-hide_banner","-loglevel","error","-y","-f","rawvideo","-pixel_format","bgr24","-video_size",f"{w}x{h}","-framerate",str(RATE),"-i","pipe:0","-i",str(voice),"-map","0:v","-map","1:a","-c:a","aac","-b:a","64k","-vf","scale=trunc(iw/2)*2:trunc(ih/2)*2","-c:v","libx264","-threads","2","-preset","veryfast","-crf","21","-pix_fmt","yuv420p","-movflags","+faststart",str(out)]
        proc=subprocess.Popen(cmd,stdin=subprocess.PIPE)
        try:
            for i,level in enumerate(energy):
                t=i/RATE
                blink=np.exp(-((t-1.31)/.070)**2)+np.exp(-((t-4.78)/.082)**2)
                nod=.54*np.sin(2.3*t+.18)*min(1,t*2)+.3*level
                dv=opening*span*.115*level+blinkfield*blink+nod*head
                du=shape*level*np.cos(17*t)+.32*np.sin(t*1.3)*head
                mx=(xx-down[0]*dv-axis[0]*du).astype("float32");my=(yy-down[1]*dv-axis[1]*du).astype("float32")
                frame=cv2.remap(photo,mx,my,cv2.INTER_LINEAR,borderMode=cv2.BORDER_REFLECT)
                proc.stdin.write(frame.tobytes())
        finally:
            proc.stdin.close()
        if proc.wait(): raise RuntimeError("FFmpeg failed for "+out.name)
    print(person,"dialogue rendered",flush=True)

if __name__ == "__main__":
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument("ffmpeg");parser.add_argument("people",nargs="*")
    args=parser.parse_args();cv2.setNumThreads(1)
    with mp.solutions.face_mesh.FaceMesh(static_image_mode=True,max_num_faces=3,refine_landmarks=True,min_detection_confidence=.38) as face_mesh:
        for name in args.people or CAST: render(name,args.ffmpeg,face_mesh)
