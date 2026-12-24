extends RefCounted
# The journey is schematic. The second panel uses live district coordinates.
const OCEAN:=Color("091e20")
const FOREST:=Color("193b34")
const BANK:=Color("466050")
const STREAM:=Color("36777a")
const GLINT:=Color("77b9b5")
const BRASS:=Color("c19b59")
const PALE:=Color("f4db9e")
const LAND:=Color("335141")
const ORIGIN:=Vector2(943,367)
const UNIT:=2.98
var g
var w

func line(a:Vector2,b:Vector2,color:Color,width:=1.)->void:
	g.draw_line(a,b,color,width,true)

func label(words:String,p:Vector2,px:=18,tint:=PALE,width:=242.,roman:=false)->void:
	g.text_ink(words,p,px,tint,width,true,roman)

func curved(points:Array)->PackedVector2Array:
	var path:=PackedVector2Array()
	for i in points.size()-1:
		var a:Vector2=points[maxi(0,i-1)]
		var b:Vector2=points[i]
		var c:Vector2=points[i+1]
		var d:Vector2=points[mini(i+2,points.size()-1)]
		for j in 16:path.append(b.cubic_interpolate(c,a,d,j/16.))
	path.append(points[-1])
	return path

func river(points:Array,width:float)->void:
	var path:=curved(points)
	g.draw_polyline(path,BANK,width+8.,true)
	g.draw_polyline(path,GLINT,width+1.8,true)
	g.draw_polyline(path,STREAM,width,true)
	for i in range(1,path.size()-4,4):
		var offset:=Vector2(0,width*.19*sin(i*.77))
		line(path[i]+offset,path[i+2]+offset,Color(GLINT,.6),1.2)

func tree(p:Vector2,s:float)->void:
	var ink:=Color("0e2b25")
	line(p,p-Vector2(0,10)*s,ink,2.*s)
	var q:=p-Vector2(0,8)*s
	for side in [-1,1,0]:
		var r:=q+Vector2(side*3.,absf(side)*2.-2.)*s
		g.draw_circle(r,s*4.8,ink,true,-1.,true)
		g.draw_circle(r-Vector2(.3,.7)*s,s*3.6,Color("547158") if side==0 else Color("365941"),true,-1.,true)

func city(p:Vector2,r:float)->void:
	# A stepped gateway with flanking spires, pennants and arches.
	for i in [-2,-1,1,2,0]:
		var base:=p+Vector2(i*13.,0)*r
		var height:=r*(35.-absf(i)*8.)
		var q:=base-Vector2(0,height)
		var half:=Vector2(9.*r,0)
		var top:=q-Vector2(0,12.*r)
		g.draw_rect(Rect2(q-half,Vector2(18*r,height)),Color("975b33"))
		g.draw_rect(Rect2(q-half,Vector2(18*r,height)),BRASS,false,1.5)
		g.draw_colored_polygon(PackedVector2Array([q-half*1.3,q+half*1.3,top]),PALE)
		line(top,top-Vector2(0,8)*r,BRASS,1.6)
		if i==0:
			var peak:=top-Vector2(0,12)*r
			line(top,peak,BRASS,1.6)
			g.draw_colored_polygon(PackedVector2Array([peak,peak+Vector2(14,2)*r,peak+Vector2(0,6)*r]),Color("f38d50"))
		for j in [-1,0,1]:
			var door:=base+Vector2(j*5.,-8.)*r
			line(door,door+Vector2(0,8)*r,OCEAN,3.*r)
			g.draw_circle(door,1.6*r,OCEAN)
		line(q-half,q+half,PALE,2.)
	line(p-Vector2(41,0)*r,p+Vector2(41,0)*r,PALE,2.5)

func region()->void:
	var frame:=Rect2(46,110,568,431)
	g.draw_rect(frame,FOREST)
	var rng:=RandomNumberGenerator.new()
	rng.seed=62
	for k in 25:
		var centre:=Vector2(rng.randf_range(114,545),rng.randf_range(178,466))
		for j in 5:
			g.draw_arc(centre,18.+j*9.,k*.92,k*.92+4.1,42,Color("8db98415"),1.,true)
	for row in [[112,175,6],[489,455,5],[242,235,6],[482,339,4],[283,470,4],[199,351,3],[326,163,5]]:
		for i in int(row[2])*3:
			var p:=Vector2(row[0],row[1])+Vector2((i%int(row[2]))*15.-row[2]*7.,(i/int(row[2]))*13.-6.)
			tree(p+Vector2(rng.randf_range(-4,4),rng.randf_range(-3,3)),rng.randf_range(.86,1.45))
	river([Vector2(55,274),Vector2(99,294),Vector2(163,294),Vector2(239,331),Vector2(285,389),Vector2(373,407)],10.)
	river([Vector2(221,531),Vector2(249,500),Vector2(235,443),Vector2(275,411),Vector2(364,406),Vector2(447,396),Vector2(531,422),Vector2(604,387)],18.)
	var trail:=curved([Vector2(140,386),Vector2(176,398),Vector2(215,385),Vector2(260,366),Vector2(310,307),Vector2(353,307),Vector2(403,264),Vector2(435,248),Vector2(484,196)])
	g.draw_polyline(trail,OCEAN,6.,true)
	g.draw_polyline(trail,BRASS,2.2,true)
	for i in range(2,trail.size(),4):g.draw_circle(trail[i],2.4,PALE,true,-1.,true)
	city(Vector2(121,383),.91)
	city(Vector2(492,195),1.13)
	label("Ayodhya",Vector2(120,421),24,PALE,150,true)
	label("Mithila",Vector2(530,227),25,PALE,147,true)
	label("Sarayu",Vector2(133,276),18,GLINT)
	label("Ganga",Vector2(381,442),19,GLINT)
	# Sun emblem over Kosala.
	var sun:=Vector2(139,214)
	for i in 12:
		var ray:=Vector2.UP.rotated(i*TAU/12.)
		line(sun+ray*15.,sun+ray*(22. if i%3==0 else 18.),BRASS,1.4)
	g.draw_arc(sun,11.,0,TAU,32,BRASS,1.8,true)
	g.draw_circle(sun,7.,BRASS)
	g.diamond(Vector2(309,310),10.,PALE)
	label("Siddhashrama",Vector2(362,350),19,g.CREAM,186,true)
	label("K O S A L A",Vector2(141,482),14,Color("b8cfb3"))
	label("V I D E H A",Vector2(500,284),14,Color("b8cfb3"))
	var pin:=Vector2(435,248) if w.area=="ford" else Vector2(484,196)
	g.draw_circle(pin,10.,OCEAN)
	g.draw_circle(pin,6.,g.MINT)
	g.draw_arc(pin,15.,0,TAU,40,g.MINT,1.5,true)
	g.draw_rect(frame,BRASS,false,1.3)
	for corner in [frame.position,frame.end,Vector2(46,541),Vector2(614,110)]:
		g.diamond(corner,6.,BRASS,false)

func local(x:float,z:float)->Vector2:
	return ORIGIN+Vector2(x,z)*UNIT

func point_name(words:String,x:float,z:float,left:bool,offset:=0.)->void:
	var p:=local(x,z)
	var sign_x:float=-1. if left else 1.
	var tip:=Vector2(ORIGIN.x+sign_x*171,p.y+offset)
	line(p,tip,Color("d2caa8aa"),1.3)
	g.draw_circle(p,3.,PALE)
	label(words,tip+Vector2(sign_x*65.,6),18,g.CREAM,130.)

func district()->void:
	var frame:=Rect2(ORIGIN-Vector2(54,84)*UNIT,Vector2(108,168)*UNIT)
	g.draw_rect(frame,LAND)
	var crossing:bool=w.area=="ford"
	if not crossing:
		for x in [-44,-22,0,22,44]:
			line(local(x,-81),local(x,81),BANK,12. if x==0 else 7.)
		for z in [-72,-48,-24,0,24,48,72]:
			line(local(-51,z),local(51,z),BANK,8.)
	for item in w.district.layout.items:
		var p:=local(item[1],item[2])
		if not frame.grow(-5.).has_point(p):continue
		match item[0]:
			"Fig","Mango":tree(p,.84)
			"Bed":g.draw_circle(p,2.5,Color("77925a"))
			"House","Tower","Manor","Dome":
				g.draw_rect(Rect2(p-Vector2(7,5),Vector2(14,10)),Color("946845"))
				line(p-Vector2(7,4),p+Vector2(7,-4),BRASS,2.)
			"Basin","Fountain":g.draw_circle(p,9.,GLINT)
			"Arch":line(p-Vector2(8,1),p+Vector2(8,-1),PALE,3.4)
			"Silks","Flowers","Sweets","Pots":g.draw_circle(p,4.2,Color("c78451"))
	if crossing:
		for span in w.district.layout.water:
			var top:=local(0,span[0]).y
			var bottom:=local(0,span[1]).y
			g.draw_rect(Rect2(frame.position.x,top,frame.size.x,bottom-top),STREAM)
			for y in [top,bottom]:
				line(Vector2(frame.position.x,y),Vector2(frame.end.x,y),GLINT,1.6)
			for i in 14:
				var x0:=frame.position.x+fposmod(i*79.,frame.size.x-20.)
				var y0:=top+(bottom-top)*(.5+.36*sin(i*2.16))
				line(Vector2(x0,y0),Vector2(x0+12,y0),Color(GLINT,.42),1.7)
		for bridge in [[-33,24,40],[-22,-62,-48],[31,-19,5]]:
			var x:float=bridge[0]
			var a:=local(x,bridge[1])
			var b:=local(x,bridge[2])
			var closed:bool=x==31 and not (w.crossing&2)
			line(a,b,OCEAN,13.)
			line(a,b,Color("295256") if closed else BRASS,10.)
			for i in range(0,int(b.y-a.y),6):
				line(a+Vector2(-5,i),a+Vector2(5,i),STREAM if closed else FOREST,1.7)
		for stone in w.district.layout.steps:g.draw_circle(local(stone[0],stone[1]),2.2,PALE)
		for z in [78,-23]:
			var point:=local(0 if z==78 else 31,z)
			g.draw_circle(point,9.,PALE)
			g.draw_circle(point,6.,Color("ac4c2e"))
			g.draw_circle(point,2.,PALE)
		point_name("Mithila gate",w.rows[-1].x,w.rows[-1].z,false,-9.)
		point_name("North ford",-22,-55,true,22.)
		point_name("Moving target",31,-23,false)
		point_name("Sluice",31,9,false)
		point_name("Pontoon",-33,32,true)
		point_name("Stones",33,32,false)
		point_name("Bow range",0,78,true,-12.)
	elif w.area=="court":
		point_name("Janaka’s hall",w.rows[-1].x,w.rows[-1].z,false)
		point_name("Blue pennant",w.rows[1].x,w.rows[1].z,true)
		point_name("Royal pools",0,65,false)
	else:
		if w.area=="city":point_name("Garden gate",w.rows[-1].x,w.rows[-1].z,true)
		else:point_name("Garden gate",-22,-72,true)
		point_name("Palace",0,-74,false)
		point_name("Market",-44,48,true)
		point_name("South gate",0,72,false)
	g.draw_rect(frame,BRASS,false,1.3)
	var path:=PackedVector2Array([ORIGIN+w.at()*UNIT])
	for p:Vector2 in w.route:path.append(ORIGIN+p*UNIT)
	if path.size()>1:
		g.draw_polyline(path,OCEAN,5.,true)
		g.draw_polyline(path,g.GOLD,2.6,true)
	for dest in w.options:g.diamond(local(dest.x,dest.z),12.,g.GOLD)
	var spot:Vector2=ORIGIN+w.at()*UNIT
	var facing:=Vector2(sin(w.hero.rotation.y),cos(w.hero.rotation.y))
	g.draw_circle(spot,12.,OCEAN,true,-1.,true)
	g.draw_colored_polygon(PackedVector2Array([spot+facing*13.,spot-facing*6.+facing.orthogonal()*8.,spot-facing*3.,spot-facing*6.-facing.orthogonal()*8.]),g.MINT)
	label("N",Vector2(943,47),17,PALE,50,true)
	g.diamond(Vector2(943,71),14.,BRASS)
	line(Vector2(932,71),Vector2(954,71),PALE)

func draw(guide)->void:
	g=guide
	w=guide.walk
	g.draw_rect(Rect2(Vector2.ZERO,g.size),OCEAN)
	g.draw_set_transform((g.size-Vector2(1280,720))*.5)
	line(Vector2(642,108),Vector2(642,668),Color("9878458c"))
	g.text_ink("CHAPTER   I      /      KOSALA   TO   VIDEHA",Vector2(46,44),16,BRASS,540)
	g.text_ink("The road to Mithila",Vector2(46,85),32,g.CREAM,580,false,true)
	region()
	g.text_ink("CURRENT AREA",Vector2(46,590),16,g.MINT,460)
	g.text_ink(w.page_name(),Vector2(46,625),26,g.CREAM,575,false,true)
	var task:String=w.target.action if w.options.size()==1 else w.target.get("fork","Cross by pontoon or stepping stones")
	g.diamond(Vector2(55,656),9.,g.GOLD)
	g.text_ink(task,Vector2(79,663),20,g.CREAM,530)
	district()
	var name:String={"ford":"River approach","city":"Mithila market","court":"Palace gardens","vigil":"Wedding road"}[w.area]
	label(name,Vector2(778,71),20,PALE,240,true)
	g.draw_circle(Vector2(806,655),6.,g.MINT)
	label("Rama",Vector2(854,662),19,g.MINT,86.)
	g.diamond(Vector2(949,655),10.,g.GOLD)
	label("Destination",Vector2(1033,662),19,g.GOLD,140.)
	g.draw_set_transform(Vector2.ZERO)
	g=null
	w=null
