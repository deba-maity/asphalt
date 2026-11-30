"""Bake a looping, four-view emission volume. Runtime fire needs one small quad.

Run from the repository root with Python, NumPy and Pillow. Each direction has
32 frames. The rising, periodic density field is integrated back to front just
as a transparent gas volume, with warmer thin boundary sheets around each jet.
"""
from pathlib import Path
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parents[1]/"game/assets/court/brazier_fire.webp"
FRAMES, VIEWS, TILE = 32, 4, 128
TAU = 2*np.pi
rng = np.random.default_rng(2871)
lattice = rng.uniform(-1,1,(8,8,8)).astype("float32")


def noise(x,y,z):
    base = [np.floor(v).astype("int32") for v in (x,y,z)]
    f = [v-b for v,b in zip((x,y,z),base)]
    f = [v*v*(3-2*v) for v in f]
    i,j,k = base
    fx,fy,fz = f
    out = 0.
    for a in range(2):
        for b in range(2):
            lo = lattice[(i+a)%8,(j+b)%8,k%8]
            hi = lattice[(i+a)%8,(j+b)%8,(k+1)%8]
            out = out+(lo+(hi-lo)*fz)*(fx if a else 1-fx)*(fy if b else 1-fy)
    return out.astype("float32")


def volume(t):
    # Fixed coordinates make every spatial view agree, including the lean
    # of the core as a gust passes through the open basin.
    x=np.linspace(-.60,.60,74,dtype="float32")[None,None,:]
    z=np.linspace(-.60,.60,74,dtype="float32")[:,None,None]
    y=np.linspace(-.015,1.10,110,dtype="float32")[None,:,None]
    wave=TAU*t
    adv=y*5.6-8*t
    bend_x=noise(x*2.8+2,adv+.21,z*2.8)*.095
    bend_z=noise(x*2.8+4,adv+2.4,z*2.8+5)*.085
    xq=x-y*(.073+.056*np.sin(wave)+.11*np.sin(y*8-wave)+bend_x)
    zq=z-y*(.09*np.sin(y*6+wave)+bend_z)
    n=noise(xq*5.9,adv,zq*5.9)
    eddies=noise(xq*11.7+1.4,y*12-16*t,zq*11.7+.3)
    grain=.72*n+.28*eddies
    strongest=np.zeros_like(grain)
    heat=np.zeros_like(grain)
    # The off-centre jets separate and rejoin as air passes between fuel.
    for i,(cx,cz,rise,radius) in enumerate([
        (-.12,.065,.79,.14),(.11,.06,.63,.128),(.00,-.115,.84,.13),
        (-.19,-.07,.45,.096),(.18,-.082,.55,.09),(.005,.012,.91,.162)]):
        phase=i*2.384
        height=rise*(1+.105*np.sin(wave+phase)+.054*np.cos(2*wave-phase))
        v=y/height
        thickness=radius*(.36+.82*np.maximum(0,1-v))*(1+.18*np.sin(v*9+phase-wave))
        x0=cx*(1-.33*v)+v*(.090*np.sin(7*v-wave+phase)+bend_x)
        z0=cz*(1-.33*v)+v*(.077*np.cos(7*v-wave+phase)+bend_z)
        r=np.sqrt(((xq-x0)/np.maximum(.018,thickness))**2+((zq-z0)/np.maximum(.018,thickness*.83))**2)
        edge=1-r+.58*grain+.19*eddies-.2*np.maximum(0,v-.48)
        onset=np.clip((1-v)*5.3+.62*grain,0,1)*np.clip((y+.015)*35,0,1)
        sheet=np.exp(-((r-.66-.15*grain)/.36)**2)
        gaps=np.clip(.74+1.12*eddies+.45*n,0,1)
        fuel=np.clip(edge*3.7,0,1)*onset*(.29+.85*sheet)*(1-np.clip(v-.27,0,.80)*(1-gaps))
        strongest=np.maximum(strongest,fuel)
        hot=np.clip(.16+.85*(1-v)+.25*grain+.30*sheet-.13*(1-r)**2,0,1)
        heat=np.maximum(heat,fuel*hot)
    alpha=1-np.exp(-strongest*.26)
    temperature=np.clip(heat/np.maximum(strongest,.01),0,1)
    # Warm soot glows red first, then orange, then pale yellow at the core.
    rgb=np.stack((.68+.30*np.sqrt(temperature),.075+.88*temperature**1.64,.015+.66*temperature**3.80),axis=-1)
    return np.concatenate((rgb*alpha[...,None],alpha[...,None]),axis=-1)


def project(gas,view):
    # Four equally spaced azimuths of the same gas. A quarter-turn is an exact
    # grid rotation, so the orthographic projection requires no extra filtering.
    gas=np.rot90(gas,k=view,axes=(0,2))
    opacity=np.zeros(gas.shape[1:3],dtype="float32")
    rgb=np.zeros((*opacity.shape,3),dtype="float32")
    for row in gas:
        a=row[:,:,3]
        rgb=row[:,:,:3]+rgb*(1-a[:,:,None])
        opacity=a+opacity*(1-a)
    rgb/=np.maximum(opacity[:,:,None],1/255)
    rgba=np.concatenate((rgb,opacity[:,:,None]),axis=-1)
    img=Image.fromarray(np.rint(rgba[::-1]*255).clip(0,255).astype("uint8"),"RGBA")
    return img.resize((TILE-4,TILE-4),Image.Resampling.LANCZOS)


def bake():
    sheet=Image.new("RGBA",(8*TILE,VIEWS*4*TILE))
    for frame in range(FRAMES):
        gas=volume(frame/FRAMES)
        for view in range(VIEWS):
            sheet.paste(project(gas,view),(frame%8*TILE+2,(view*4+frame//8)*TILE+2))
    sheet.save(OUT,quality=84,method=6,exact=True)
    print(OUT.name,OUT.stat().st_size,"bytes,",FRAMES,"frames x",VIEWS,"views")


if __name__=="__main__":
    bake()
