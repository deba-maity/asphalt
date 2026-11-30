"""Letter the four projecting signs using the same open fonts as the garage."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

root = Path(__file__).resolve().parents[1] / "src"
w, h = 216, 324
atlas = Image.new("RGB", (w*2, h*2))
bold = root / "fonts/barlow-condensed-800.woff2"
mono = root / "fonts/dm-mono-500.woff2"
grain = ImageOps.grayscale(Image.open(root / "architecture/party-wall.webp")).resize((w,h))
styles = [
    ("works", "#182529", "#ef8472", "#fff2cf"),
    ("coffee", "#282521", "#efa560", "#f8e9b7"),
    ("hotel", "#1a2d31", "#79d9cc", "#eef6dd"),
    ("parking", "#192b38", "#88aacc", "#ecf6e4"),
]
for index,(name,base,accent,cream) in enumerate(styles):
    cabinet = Image.blend(Image.new("RGB",(w,h),base), ImageOps.colorize(grain,"#101416","#52524b"), .32)
    face = ImageDraw.Draw(cabinet)
    for x in [5,w-8]:
        for y in [6,h-9]:face.ellipse((x,y,x+3,y+3),fill="#707572")
    tubes = Image.new("RGB",(w,h)); draw = ImageDraw.Draw(tubes)
    def label(text,y,size,color=cream,font=bold):
        draw.text((w/2,y),text,font=ImageFont.truetype(str(font),size),fill=color,anchor="mm",stroke_width=0)
    def line(points,color=accent,width=4):
        draw.line(points,fill=color,width=width,joint="curve")
    draw.rounded_rectangle((12,13,w-13,h-14),radius=10,outline=accent,width=3)
    if name=="works":
        label("RADIAL",57,58);label("MOTOR WORKS",102,22,accent,mono)
        for length,offset in [(53,0),(43,11),(31,22)]:
            line([(55,157+offset),(55-length+20,149+offset)],cream,4)
            line([(w-55,157+offset),(w-55+length-20,149+offset)],cream,4)
        draw.ellipse((69,128,147,206),outline=cream,width=5)
        draw.ellipse((77,136,139,198),outline=accent,width=2)
        draw.ellipse((99,158,117,176),outline=cream,width=3)
        label("SERVICE",242,45);label("EST. 1978",284,18,accent,mono)
    elif name=="coffee":
        label("NIGHT OWL",58,41);line([(48,89),(169,89)])
        draw.rounded_rectangle((51,141,146,198),radius=17,outline=cream,width=5)
        draw.arc((134,141,173,182),268,97,fill=cream,width=5)
        for x in [75,94,113]:line([(x,133),(x-3,124),(x+2,115),(x+2,109)],accent,3)
        line([(48,207),(157,207)],accent,5)
        label("COFFEE",249,49,accent);label("OPEN LATE",286,17,cream,mono)
    elif name=="hotel":
        label("MERIDIAN",34,18,accent,mono)
        for y,ch in zip([79,124,169,214,259],"HOTEL"): label(ch,y,53)
        line([(54,290),(159,290)],accent,4)
    else:
        label("CENTRAL",45,25,cream,mono)
        draw.rounded_rectangle((42,75,174,216),radius=16,outline=accent,width=5)
        label("P",143,145)
        label("PARKING",252,41);line([(67,289),(151,289),(133,277)],accent,5)
    mask=ImageOps.grayscale(tubes)
    for radius,opacity in [(9,.58),(3,.46)]:
        aura=tubes.filter(ImageFilter.GaussianBlur(radius))
        cabinet=Image.composite(aura,cabinet,ImageOps.grayscale(aura).point(lambda n: int(n*opacity)))
    cabinet.paste(tubes,mask=mask.point(lambda n:min(255,n*2)))
    atlas.paste(cabinet,((index%2)*w,(index//2)*h))
atlas.save(root / "architecture/shop-signs.webp",quality=88,method=6)
