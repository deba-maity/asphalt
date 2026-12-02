"""Make lightweight side liveries for the two playable-world aircraft from the film airframe."""
from pathlib import Path
from PIL import Image, ImageOps
import numpy as np

root=Path(__file__).resolve().parents[1]
raw=Image.open(root/"scripts/art/kite-airframe.webp").convert("RGBA")
raw.thumbnail((990,440),Image.Resampling.LANCZOS)
w,h=raw.size
def rect(x,y,xx,yy):return (round(x*w),round(y*h),round(xx*w),round(yy*h))
# Slide the photographed panel over its cabin opening for the patrol flight.
door=raw.crop(rect(.439,.342,.557,.755))
bounds=rect(.269,.341,.441,.769)
raw.paste(door.resize((bounds[2]-bounds[0],bounds[3]-bounds[1])),bounds[:2])
base=Image.new("RGB",raw.size,"#3c403a");base.paste(raw,mask=raw.getchannel("A"))
base.save(root/"src/cinematic/kite-skin.webp",quality=85)
pixels=np.asarray(base,dtype=np.float32)/255
luma=(pixels@np.array([.25,.61,.14]))[:,:,None]
blue=np.clip(luma*np.array([.68,.90,1.11])+.025,0,1)
# Keep the pale longitudinal cheatline, cabin glazing and their original reflections.
white=np.clip((luma-.49)*4,0,1)
paint=blue*(1-white)+pixels*white
Image.fromarray(np.uint8(paint*255)).save(root/"src/cinematic/patrol-skin.webp",quality=85)
