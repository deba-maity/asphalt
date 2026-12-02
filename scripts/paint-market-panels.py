"""Letter the diegetic panels on the four street carts using the garage typefaces."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageOps

src = Path(__file__).resolve().parents[1] / "src"
bold = src / "fonts/barlow-condensed-800.woff2"
mono = src / "fonts/dm-mono-500.woff2"
width, height, panel = 704, 192, 512
atlas = Image.new("RGB", (width, height * 4))
grain = ImageOps.grayscale(Image.open(src / "architecture/party-wall.webp")).resize((width, height))
designs = [
    ("RED LANTERN", "NOODLES", "#a3342e", "#ffe7c4", "#efad65"),
    ("SALT BAY", "GELATO", "#c5e6d5", "#174f52", "#de8063"),
    ("PIER SEVEN", "COFFEE", "#203c49", "#f7e8c8", "#e9a861"),
    ("SUNDOWN", "CITRUS", "#d89948", "#3c4634", "#faebc8"),
]
def letter(d, xy, label, face, size, ink):
    d.text(xy, label, font=ImageFont.truetype(str(face), size), fill=ink, anchor="lm")

for i, (maker, product, base, ink, accent) in enumerate(designs):
    img = Image.new("RGB", (width, height), base)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((7, 8, panel-8, height-9), radius=8, outline=ink, width=3)
    d.line((27, 57, 280, 57), fill=accent, width=4)
    letter(d, (27, 36), maker, mono, 27, ink)
    letter(d, (24, 122), product, bold, 89, ink)
    def emblem(cx, cy, scale):
        def coords(points):
            return [(round(cx+x*scale), round(cy+y*scale)) for x,y in points]
        def line(points, color=ink, weight=5):
            d.line(coords(points), fill=color, width=max(1,round(weight*scale)), joint="curve")
        def ellipse(rect,color=ink,weight=5):
            d.ellipse(coords(rect),outline=color,width=max(1,round(weight*scale)))
        if i==0:
            line([(-52,3),(-43,23),(-22,40),(18,40),(39,27),(51,3),(-52,3)])
            line([(-23,46),(24,46)]);line([(15,0),(41,-49)],accent,4);line([(27,0),(55,-47)],accent,4)
            for x in [-31,-10]:line([(x,-5),(x+7,-17),(x,-27),(x+4,-39)],ink,4)
        elif i==1:
            line([(-29,1),(0,54),(29,1),(-29,1)])
            d.pieslice(coords([(-34,-52),(34,17)]),180,360,fill=accent,outline=ink,width=max(1,round(4*scale)))
            line([(-34,-17),(-34,0),(34,0),(34,-17)]);line([(-16,9),(10,32)],accent,3)
        elif i==2:
            line([(-36,-7),(-32,20),(-20,34),(16,34),(28,20),(31,-7),(-36,-7)])
            line([(31,-3),(46,-3),(48,8),(44,16),(31,17)]);line([(-46,43),(43,43)],accent,5)
            for x in [-17,5]:line([(x,-17),(x+6,-28),(x-1,-39),(x+3,-47)],accent,4)
        else:
            ellipse([(-40,-31),(39,47)],ink,5);ellipse([(-33,-25),(33,40)],accent,3)
            for dx,dy in [(0,-27),(26,-16),(25,18),(0,32),(-23,19),(-27,-10)]:line([(0,7),(dx,dy+5)],ink,3)
            d.polygon(coords([(2,-34),(11,-49),(37,-52),(24,-39)]),fill=ink)
    emblem(432,96,.75)
    d.rounded_rectangle((panel+8,8,width-9,height-9),radius=17,outline=ink,width=4)
    emblem(panel+96,96,1.15)
    # Very light paper/paint grain retains legibility at a steep viewing angle.
    tint=ImageOps.colorize(grain,black="#57534e",white="#eee6d4")
    atlas.paste(Image.blend(img,tint,.048),(0,i*height))
atlas.save(src/"landscape/market-panels.webp",quality=86,method=6)
