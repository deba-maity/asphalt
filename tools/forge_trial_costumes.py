"""Build Ashen Vow's original fitted leather, scarf and funerary plate meshes.

Coordinates are metres in the existing Knight's bind space (+Y up, +Z face).
Each object attaches to one named bone. Every finish shares a single material
and each attachment becomes one draw surface, including its buckles and rivets.
"""
from math import cos, pi, sin
import numpy as np

from compile_performance_assets import Builder, OUT

TAU = 2*pi
WOOL, HIDE, IRON, BRONZE = .05, .36, .66, .98


def unit(vector):
    return vector / max(np.linalg.norm(vector), 1e-10)


class Part:
    def __init__(self):
        self.verts = []
        self.normals = []
        self.uv = []
        self.finish = []
        self.indices = []

    def grid(self, rows, kind, sheen=.47, along=1, across=1, closed=False, outward=None):
        points = np.asarray(rows)
        height, width = points.shape[:2]
        start = len(self.verts)
        # Find winding once. Keep sculpted folds continuous across the UV seam.
        i, j = min(1, height-2), 0
        n = np.cross(points[i,j+1]-points[i,j], points[i+1,j]-points[i,j])
        if outward is None:
            outward = points[i,j] - points[i,:-1].mean(axis=0)
        reverse = np.dot(n, outward) < 0
        for r in range(height):
            for c in range(width):
                u, v = c/(width-1), r/(height-1)
                a, b = max(0,c-1), min(width-1,c+1)
                if closed and c in (0,width-1):
                    a,b = width-2,1
                tangent = points[r,b] - points[r,a]
                vertical = points[min(height-1,r+1),c] - points[max(0,r-1),c]
                self.verts.append(points[r,c])
                normal = unit(np.cross(tangent, vertical))
                self.normals.append(-normal if reverse else normal)
                self.uv.append((u*along,v*across))
                shine = sheen(r,c,u,v) if callable(sheen) else sheen
                self.finish.append((kind,shine,.52+.11*sin(u*17+v*2.3),1))
        for r in range(height-1):
            for c in range(width-1):
                a = start+r*width+c
                for tri in [(a,a+1,a+width), (a+1,a+width+1,a+width)]:
                    self.indices.extend(reversed(tri) if reverse else tri)

    def tube(self, path, radius, kind, sheen=.65, sides=6):
        pts = np.asarray(path)
        rows = []
        basis = np.array((0.,0.,1.))
        for i, p in enumerate(pts):
            tangent = unit(pts[min(i+1,len(pts)-1)]-pts[max(0,i-1)])
            if abs(np.dot(basis,tangent)) > .95:
                basis = np.array((0.,1.,0.))
            basis = unit(basis-tangent*np.dot(basis,tangent))
            other = unit(np.cross(tangent,basis))
            rows.append([p+radius*(cos(TAU*j/sides)*basis+sin(TAU*j/sides)*other) for j in range(sides+1)])
        self.grid(rows,kind,sheen,across=4,closed=True)

    def stud(self, center, radii, finish=BRONZE):
        x,y,z = center
        rx,ry,rz = radii
        rows=[]
        for j in range(6):
            pitch=-pi*.497+pi*.994*j/5
            rows.append([(x+rx*cos(pitch)*sin(TAU*k/9),y+ry*sin(pitch),z+rz*cos(pitch)*cos(TAU*k/9)) for k in range(10)])
        self.grid(rows,finish,.8,closed=True)

    def emit(self,b,name):
        mesh = {"name":name,"primitives":[{"attributes":{
            "POSITION":b.array(self.verts),"NORMAL":b.array(self.normals),
            "TEXCOORD_0":b.array(self.uv),"COLOR_0":b.array(self.finish)},
            "indices":b.array(self.indices,"SCALAR",5123)}]}
        b.doc["nodes"].append({"name":name,"mesh":len(b.doc["meshes"])})
        b.doc["meshes"].append(mesh)


def cuff_ring(rx,front,back,y,dip,roll=0,steps=48):
    result=[]
    for i in range(steps+1):
        a=TAU*i/steps
        facing=cos(a)
        height=y-dip*(.5+.5*facing)**3
        height+=roll*sin(2*a+.6)+roll*.5*cos(3*a-.3)
        result.append((rx*sin(a),height,(front if facing>=0 else back)*facing-.012))
    return np.asarray(result)


def traveler():
    part=Part()
    # Gathered wool forms a continuous padded neck opening above the cuirass.
    # Deeper outer folds cross the chest, with a high broken line at the nape.
    scarf=[
        (.202,.204,.209,1.518,.113,.004),
        (.200,.204,.213,1.529,.109,.007),
        (.183,.192,.202,1.550,.091,.010),
        (.176,.182,.189,1.555,.079,.009),
        (.162,.172,.178,1.571,.068,.008),
        (.147,.158,.163,1.573,.054,.007),
        (.128,.137,.148,1.597,.052,.007),
        (.115,.124,.135,1.592,.043,.006),
        (.099,.108,.115,1.620,.041,.004),
        (.085,.092,.097,1.613,.034,.003)]
    rings=[]
    for step,(rx,front,back,y,dip,roll) in enumerate(scarf):
        ring=cuff_ring(rx*.96,front,back*.91,y-.012,dip*.78,roll)
        for j,point in enumerate(ring):
            angle=TAU*j/(len(ring)-1)
            # The folded ends cross lower on the sword side instead of making
            # concentric rings about the neck.
            twist=.012*sin(angle+.29*step)*cos(angle*.5)**4
            point[1]+=twist-.032*max(0.,cos(angle-.39))**4*(1-step/(len(scarf)-1))
            point[2]+=.008*sin(3*angle+.77*step)*max(0.,cos(angle))
        rings.append(ring)
    part.grid(rings,WOOL,lambda r,c,u,v: .41+.14*cos(r*2.5),along=1.7,across=.79,closed=True)
    part.tube(rings[1],.0028,HIDE,.61)
    return {"TravelCollar":part}


def tutor():
    # A duelist's linen shoulder wrap has one falling point on the sword side.
    # The clasp pins its folds above the upper breastplate, clear of both hands.
    linen = Part()
    rows = []
    for radius, front, back, height, dip, taper in [
        (.221,.192,.221,1.522,.078,1.),(.222,.195,.221,1.532,.079,.96),
        (.205,.179,.199,1.555,.075,.81),(.189,.179,.193,1.554,.068,.67),
        (.177,.157,.171,1.584,.062,.49),(.158,.151,.158,1.578,.047,.32),
        (.139,.139,.145,1.596,.038,.16),(.119,.127,.127,1.607,.032,0.)]:
        course = cuff_ring(min(radius,.167),front+.010,back,height,dip,steps=48)
        for j,point in enumerate(course):
            angle = TAU*j/(len(course)-1)
            fold = .5+.5*cos(angle+.62)
            point[1] -= taper*.125*fold**7
            point[1] += .009*sin(angle*3.0+taper*5.6)
            point[2] += .008*fold*cos(angle*4.0+taper*5.0)
        rows.append(course)
    linen.grid(rows,.145,lambda r,c,u,v:.35+.16*cos(2.3*r),along=2.1,across=.78,closed=True)
    linen.tube(rows[1],.0022,HIDE,.62,5)
    # The same shallow, engraved bronze disk identifies the instructor from
    # both the waiting and drawn poses. Two small studs retain the cross-pin.
    clasp=.54*rows[1][47]+.46*rows[2][47]+np.array([0,.002,.013])
    linen.stud(clasp,(.021,.025,.006))
    for offset in [-.013,.013]:
        linen.stud(clasp+[offset,0,.005],(.003,.004,.003),IRON)
    linen.tube([clasp+[-.014,-.008,.006],clasp+[.014,.008,.006]],.0023,BRONZE,.93,6)
    return {"TutorWrap":linen}

def add_travel_baldric(part, front):
    # The cross-body baldric lies over the curved breastplate and tapers at
    # the waist. A narrow sewn welt catches light, even from across the court.
    p0,p1,p2,p3=np.array([[-.105,1.545,0],[-.134,1.451,0],[.078,1.309,0],[.143,1.163,0]])
    rows=[]
    for i in range(29):
        t=i/28
        pos=(1-t)**3*p0+3*(1-t)**2*t*p1+3*(1-t)*t*t*p2+t**3*p3
        vel=3*(1-t)**2*(p1-p0)+6*(1-t)*t*(p2-p1)+3*t*t*(p3-p2)
        across=unit(np.array([-vel[1],vel[0],0.]))
        width=.023+.007*sin(pi*t)
        row=[]
        for j in [-1,-.78,0,.78,1]:
            point=pos+across*width*j
            point[2]=front(point[:2])+.004+.002*(1-j*j)
            row.append(point)
        rows.append(row)
    part.grid(rows,HIDE,lambda r,c,u,v: .55 if c in (0,4) else .33,along=.52,across=3.2,outward=(0,0,1))
    for c in [0,-1]:
        part.tube([row[c] for row in rows],.0017,HIDE,.71,5)
    for r in [15,18]:
        part.tube(np.array(rows[r])+[0,0,.005],.004,BRONZE)
    for c in [0,-1]:
        part.tube([rows[i][c]+[0,0,.005] for i in range(15,19)],.0036,BRONZE)
    # A bronze seal is riveted to the leather where it emerges below the scarf.
    center=rows[10][2]
    part.stud(center+[0,0,.006],(.017,.020,.005))
    part.stud(center+[0,0,.010],(.008,.011,.002),IRON)


def travel_sleeves():
    part=Part()
    for sign in [-1,1]:
        rings=[]
        stations=[(.142,1.438,-.061,.108,.131),(.185,1.449,-.068,.116,.126),
                  (.234,1.452,-.076,.115,.119),(.283,1.450,-.082,.101,.103),
                  (.322,1.445,-.088,.088,.095),(.377,1.439,-.095,.081,.091),
                  (.432,1.437,-.101,.080,.088),(.491,1.439,-.099,.080,.087),
                  (.522,1.443,-.095,.073,.081)]
        def section(station, raised=0, start=0., end=TAU):
            x,y,z,ry,rz=station
            row=[]
            for j in range(29):
                a=start+(end-start)*j/28
                quilt=.0025*sin(8*a+19*x)
                row.append(np.array([sign*x,y+(ry+raised+quilt)*cos(a),z+(rz+raised+quilt)*sin(a)]))
            return row
        for st in stations:rings.append(section(st))
        part.grid(rings,WOOL,lambda r,c,u,v:.47+.12*cos(u*TAU*8+4*v),along=2.2,across=1.7,
                  closed=True,outward=(0,1,0))
        # Oiled leather overlays the off-hand shoulder. The sword arm has a
        # short flexible cap. Each flap has a turned lip and visible stitching.
        for layer in range(3 if sign>0 else 2):
            ids=[1+layer,2+layer,3+layer]
            shell=[]
            for i,k in enumerate(ids):
                shell.append(section(stations[k],.013+.004*sin(i*pi/2),-1.76+.12*layer,1.48-.10*layer))
            part.grid(shell,HIDE,.53,along=1.12,across=.76,outward=(0,1,0))
            part.tube(shell[-1],.0030,HIDE,.88)
            for j in [3,14,25]:
                part.stud(shell[-1][j],(.0038,.0044,.0044))
        for index in [5,7]:
            s=list(stations[index]);left=s.copy();right=s.copy()
            left[0]-=.008;right[0]+=.008
            ring=[section(left,.0036),section(s,.0062),section(right,.0036)]
            part.grid(ring,HIDE,.50,along=1.9,across=.2,closed=True,outward=(0,1,0))
    return part


def visor():
    part=Part()
    # Two separate cheek shields, a pronounced nasal ridge and a real eye gap.
    # The fine bronze fillets follow the face of the folded blackened plates.
    for side in (-1,1):
        rows=[]
        for k in range(6):
            v=k/5
            row=[]
            for j in range(15):
                u=j/14
                x=side*(.008+.110*u)
                low=1.626+.069*u**1.45
                high=1.731+.018*sin(u*pi*.80)
                y=low+(high-low)*v
                z=.154-.094*u**1.67-.010*(1-v)+.005*sin(pi*u)*sin(pi*v)
                row.append(np.array([x,y,z]))
            rows.append(row)
        part.grid(rows,IRON,lambda r,c,u,v: .39+.20*u+.12*v,along=.78,across=.72,outward=(0,0,1))
        part.tube(rows[-1],.0021,BRONZE,.69)
        for fraction in (.26,.64):
            path=[]
            for j in range(12):
                u=.12+.78*j/11
                v=fraction+.21*u
                low=1.626+.069*u**1.45; high=1.731+.018*sin(u*pi*.80)
                path.append((side*(.008+.110*u),low+(high-low)*v,.156-.094*u**1.67-.010*(1-v)+.005*sin(pi*u)*sin(pi*v)))
            part.tube(path,.00135,BRONZE,.56,5)
        upper=[]
        for v in [0,.32,.78,1.0]:
            upper.append([(side*(.008+.112*j/14),1.745+.017*sin(j/14*pi*.80)+v*.032,
                           .156-.097*(j/14)**1.67-.018*v+.004*sin(pi*v)) for j in range(15)])
        part.grid(upper,IRON,.66,outward=(0,0,1))
        part.tube(upper[0],.0025,BRONZE,.76)
        part.stud((side*.099,1.735,.098),(.005,.005,.004))
    nose=[]
    for y,w,z in [(1.621,.002,.136),(1.64,.009,.152),(1.691,.014,.166),(1.734,.011,.167),(1.773,.017,.145)]:
        nose.append([(-w,y,z-.013),(0,y,z),(w,y,z-.013)])
    part.grid(nose,IRON,lambda r,c,u,v: .78 if c==1 else .38,outward=(0,0,1))
    return part


def custodian():
    chest=Part()
    for i in range(3):
        # Overlapping hammered throat lames, cut lower at the sternum.
        t=i/3
        base=(.219-.055*t,.184-.044*t,.240-.078*t,1.54+.054*t)
        rx,f,b,y=base
        rings=[cuff_ring(rx+s,f+s,b+s,y+dy,.098-.055*t) for s,dy in [(0,0),(.004,.006),(.001,.013),(-.013,.036)]]
        chest.grid(rings,IRON,.49+i*.045,along=3.0,across=.34,closed=True)
        chest.tube(rings[1],.0027,BRONZE,.7)
    pieces={"WardGorget":chest,"WardVisor":visor()}
    for sign,side in [(-1,"Right"),(1,"Left")]:
        shoulder=Part()
        size=1.0 if side=="Left" else .86
        for layer in range(3):
            # Cupped articulated plates flare over the arm. The longer warding
            # shoulder is identifiable in profile before the Warden's first cut.
            x0=sign*(.276+.023*layer); y0=1.535-.046*layer
            radii=(.142*size+.001*layer,.173*size-.009*layer)
            rows=[]
            for v in [0,.14,.42,.74,1.0,1.18,1.29]:
                row=[]
                for j in range(33):
                    a=TAU*j/32
                    radial=max(.013,.93+.13*sin(pi*v)-.52*v*v)
                    outer=(1+sign*sin(a))*.5
                    y=y0-.055*outer+.014*cos(a)+v*.076+.007*cos(2*a+.4)*max(0.,1-v)
                    x=x0+sin(a)*radii[0]*radial
                    z=-.064+cos(a)*radii[1]*radial
                    row.append(np.array([x,y,z]))
                rows.append(row)
            shoulder.grid(rows,IRON,lambda r,c,u,v:.43+.17*v,along=2.25,across=.58,closed=True)
            shoulder.tube(rows[0],.0034,BRONZE,.6)
            for j in [2,13,24]:
                shoulder.stud(rows[1][j],(.0048,.0048,.0048))
        pieces["Ward"+side+"Lames"]=shoulder
    return pieces


def sword(custodian):
    # Both visible tips meet the existing sweep endpoint. Silhouettes, guards
    # and grips are different, while all damage timing stays with the animation.
    blade, hilt, cover = Part(), Part(), Part()
    if custodian:
        stations=[(-1.00,.001),(-.948,.024),(-.83,.039),(-.45,.052),(-.33,.058),(-.29,.046),(-.175,.053),(-.151,.046)]
    else:
        stations=[(-1.00,.001),(-.927,.016),(-.77,.025),(-.43,.033),(-.28,.038),(-.19,.034),(-.155,.030)]
    # Separate planar strips preserve the bevels and the two walls of the fuller.
    contour=[(-1,0),(-.88,.43),(-.62,.78),(-.19,1),(-.11,.57),(.11,.57),(.19,1),(.62,.78),(.88,.43),(1,0)]
    polish=[.96,.73,.51,.39,.22,.39,.51,.73,.96]
    for face in [-1,1]:
        for i in range(len(contour)-1):
            rows=[]
            for y,width in stations:
                depth=(.012 if custodian else .009)*min(1.,width/.022)
                rows.append([(width*x,y,face*z*depth) for x,z in contour[i:i+2]])
            offset = len(blade.verts)
            blade.grid(rows,.78,polish[i],outward=(0,0,face))
            for j,(y,width) in enumerate(stations):
                for k,(x,z) in enumerate(contour[i:i+2]):
                    index = offset+j*2+k
                    blade.uv[index] = (.5+.5*x,(-y-.151)/.849)
                    blade.finish[index] = (.78,polish[i],.32 if custodian else .72,1)
    def ellipse(y,rx,rz,n=16):
        return np.array([(sin(TAU*i/n)*rx,y,cos(TAU*i/n)*rz) for i in range(n+1)])
    grip_end=.177 if custodian else .092
    # Flattened oval wrap and the overlapping ridges of the leather binding.
    rows=[ellipse(y,r,r*.83) for y,r in [(-.14,.023),(-.112,.025),(.035,.021),(grip_end-.016,.021),(grip_end,.026)]]
    hilt.grid(rows,HIDE,.48,along=2.0,across=3.1,closed=True)
    turns=10 if custodian else 8
    path=[]
    for i in range(turns*12+1):
        t=i/(turns*12)
        a=t*TAU*turns
        r=.025-.004*t
        path.append((r*sin(a),-.112+t*(grip_end+.100),r*.83*cos(a)))
    hilt.tube(path,.00165,HIDE,.76,5)
    # The fluted quillons on the Warden's sword bend towards the blade.
    for sign in [-1,1]:
        points=[]
        for i in range(15):
            t=i/14
            x=sign*t*(.176 if custodian else .145)
            y=-.145+(.034*sin(t*pi)-.054*t*t if custodian else .035*t*t)
            z=sign*.019*sin(t*pi) if custodian else -.010*sin(t*pi)
            points.append(np.array((x,y,z)))
        hilt.tube(points,.012 if custodian else .0095,IRON,.76,8)
        hilt.tube([v+[0,.008,0] for v in points],.0028,BRONZE,.8,5)
        hilt.stud(points[-1],(.012,.016,.012),BRONZE)
    for at,rx,rz in [(-.146,.042,.029),(grip_end,.029,.025)]:
        hilt.grid([ellipse(at-.009,rx*.89,rz*.89),ellipse(at-.006,rx,rz),ellipse(at+.006,rx,rz),
                   ellipse(at+.009,rx*.89,rz*.89)],BRONZE,.74,closed=True)
    hilt.stud((0,grip_end+.025,0),(.032 if custodian else .027,.040 if custodian else .032,.023),IRON)
    hilt.stud((0,grip_end+.025,.020),(.015,.016,.003),BRONZE)
    # A fitted leather scabbard with a visible mouth, chape and suspension bands.
    sw=.064 if custodian else .050
    rows=[ellipse(y,w,d) for y,w,d in [(-1.014,.004,.004),(-.96,sw*.48,.014),(-.80,sw*.72,.017),
                                      (-.39,sw*.92,.020),(-.22,sw,.020),(-.157,sw,.020)]]
    cover.grid(rows,HIDE,.53,along=.83,across=4.3,closed=True)
    for depth,rad,thick,length in [(-.966,sw*.50,.015,.051),(-.79,sw*.75,.018,.018),
                                   (-.35,sw*.965,.021,.026),(-.21,sw*1.02,.022,.014),(-.161,sw*1.02,.022,.016)]:
        cover.grid([ellipse(depth-length,rad*.96,thick),ellipse(depth-length+.003,rad*1.03,thick+.001),
                    ellipse(depth-.003,rad*1.03,thick+.001),ellipse(depth,rad,thick)],BRONZE,.64,closed=True)
    cover.grid([ellipse(-.161,sw,.022),ellipse(-.161,sw*.84,.013)],IRON,.48,closed=True,outward=(0,1,0))
    return {"HeldHilt":hilt,"HeldBlade":blade,"BeltScabbard":cover}


def export(name, attachments):
    b=Builder()
    b.doc.update(scene=0,scenes=[{"nodes":list(range(len(attachments)))}],nodes=[],meshes=[])
    b.doc["asset"]["generator"]="Ashen Vow costume workshop"
    for part,mesh in attachments.items():
        mesh.emit(b,part)
    b.write(OUT/(name+".glb"))


if __name__=="__main__":
    export("wayfarer_fittings",traveler())
    export("tutor_fittings",tutor())
    export("warden_fittings",custodian())
    export("wayfarer_sword",sword(False))
    export("warden_sword",sword(True))
