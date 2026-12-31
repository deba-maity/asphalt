extends RefCounted
# Pampa is the southern bank of the ridge waterway, z=42..62.
# Dress the existing flower mesh so the lake still draws in one call.
const U:=Vector3.UP
const LOTUS:=[Color("ffd899"),Color("ed9eb2"),Color("c69dda"),Color("f4e3c6")]
const LEAF:=[Color("68874c"),Color("38704b"),Color("71834b"),Color("406553")]
const STEM:=Color("466338")
const SUN:=Color("cabe67")
const EARTH:=Color("725636")
const ROCK:=Color("756659")

static func flower(g,p:Vector3,h:float,angle:float,ink:Color) -> void:
	var foot:=p+U*.01
	var heart:=foot+U*h
	g.rod(foot-U*.38,heart,.018,.011,STEM,5)
	g.rod(heart,heart+U*h*.39,h*.27,h*.122,Color("f2b040"),7)
	for i in 14:
		var a:=angle+i*TAU/7.+(.434 if i>6 else .0)
		var axis:=Vector3(cos(a),.0,sin(a))
		var wing:=axis.cross(U)*h*(.288 if i<7 else .169)
		var tip:=heart+(axis*(.95 if i<7 else .446)+U*(.48 if i<7 else .83))*h
		var fold:=heart.lerp(tip,.53)-U*h*.117
		var mid:=fold+U*.082*h
		var edge:=ink.lightened(.111+.104*cos(a))
		var base:=ink.darkened(.29)
		for side:float in [-1.,1.]:
			var rim:=mid+side*wing
			g.section(heart,rim,tip,fold,base,edge)

static func pad(g,p:Vector3,size:float,angle:float,colour:Color) -> void:
	# Leave a radial notch and turn up the edges of each floating leaf.
	for i in 10:
		var a:=angle+TAU*i/10.93
		var b:=angle+TAU*(i+1)/10.93
		var r:=size*(1.+.094*sin(3.*a))
		var left:=p+Vector3(cos(a),.12+.076*cos(a*4.),sin(a)*.82)*r
		var right:=p+Vector3(cos(b),.12+.076*cos(b*4.),sin(b)*.82)*size*(1.+.094*sin(3.*b))
		g.section(p,left,right,p,colour.darkened(.24),colour.lightened(.063*cos(a)))

static func rock(g,p:Vector3,r:float,angle:float) -> void:
	var ring:=PackedVector3Array()
	var top:=PackedVector3Array()
	var tint:=ROCK.lerp(Color("9d8a6a"),.5+.45*cos(angle))
	for i in 7:
		var a:=angle+TAU*i/7.
		var ray:=Vector3(cos(a),.0,sin(a)*.72)*r
		ring.append(p+ray*(1.+.13*cos(a*3.))-U*r*.251)
		top.append(p+ray*(.69+.102*sin(3.*a))+U*r*(.469+.174*cos(a)))
	for i in 7:
		var k:=(i+1)%7
		g.section(ring[i],ring[k],top[k],top[i],Color("332f26"),tint.darkened(.203))
		g.section(top[i],top[k],p+U*r*.574,p+U*r*.574,tint,tint.lerp(Color("768149"),.171))

static func clump(g,p:Vector3,r:float,phase:float,wet:bool) -> void:
	for k in 12:
		var a:=phase+2.4*k
		var axis:=Vector3(cos(a),.0,sin(a))
		var wing:=axis.cross(U)*(.021 if wet else .063)*r
		var base:=p+axis*r*(.092+.124*sin(k*1.44))
		var mid:=base+(U*(.731-.039*k)+axis*(.08+.024*k))*r
		var tip:=base+(U*(1.131-.091*k)+axis*(.213+.056*k))*r
		var tint:Color=LEAF[k%4].lerp(SUN,.2+.164*sin(a))
		g.section(base-wing*.48,base+wing*.48,mid+wing,mid-wing,STEM.darkened(.43),tint)
		g.section(mid-wing,mid+wing,tip,tip,tint,tint.lightened(.167))
		if wet and k<2:
			var end:=base+(U*(1.243+.26*cos(a))+axis*.154)*r
			g.rod(base,end,.012,.008,STEM,4)
			g.rod(end-U*.184,end,.033,.022,EARTH,5)

static func far_bank(items:Array) -> void:
	# Reuse the district rock and tree batches behind the egrets.
	for i in 14:
		var x:=-48.+i*5.76+1.31*cos(i*2.91)
		var gap:=sin(x*.39)<-.43
		var z:=62.71+1.26*sin(i*3.61)
		if not gap:
			var size:=1.04+.827*sin(i*2.143)+.829*cos(i*5.873)
			if size>.51:
				items.append(["Rock",x,z,3.267*i,size,-.48*size])
				items.append(["Rock",x+1.127*size,z-.84,1.46*i,.54*size,-.22*size])
			items.append(["Thicket",x-.58,z+.78,i*.57,2.24+.45*cos(i),-.04])
		items.append(["Bed",x-.91,z+.36,i*2.716,1.26+.417*cos(i),-.046])
		items.append(["Rushes",x+1.49,61.92+.46*cos(i),i*.717,.893+.44*sin(i),-.136])

static func build(g,birds:Array) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=67223
	# Keep space around the three pairs of egrets and the blue lotus
	# named in the conversation. Lower the bloom height along those axes.
	for j in 23:
		var centre:=Vector3(-32.+j*1.633,.0,43.41+2.02*absf(sin(j*5.62)))
		for i in 6:
			var p:=centre+Vector3(rng.randfn(.0,.657),-.093+.018*sin(i),rng.randf_range(-.57,1.938))
			var radius:=rng.randf_range(.171,.397)
			var a:=rng.randf()*TAU
			pad(g,p,radius,a,LEAF[i%4])
			if i%2==1 or p.x< -23.:continue
			var h:=rng.randf_range(.139,.297)
			var gap:=INF
			for pair:Vector3 in birds:
				gap=minf(gap,p.distance_squared_to(pair))
			if gap<1.412:continue
			h*=lerpf(.64,1.,smoothstep(1.41,4.,gap))
			flower(g,p,h,a,LOTUS[(j+i)%4])
	# Alternate the high and low banks. Place taller rocks in the water,
	# beyond the playable shore, and keep the path to the birds open.
	for shore in 2:
		for j in 67:
			var x:=-49.+j*1.17
			var wave:=sin(.731*x)+.51*cos(2.54*x)
			var quiet:=shore==0 and x> -22. and x< -3.5
			var p:=Vector3(x,-.264,42.72+.29*wave if shore==0 else 61.-.461*wave)
			if not quiet and wave>.27:
				var scale:=rng.randf_range(.46,1.117) if shore==0 else rng.randf_range(.45,1.3)
				rock(g,p,scale,2.277*j)
				rock(g,p+Vector3(.624,-.033,.413),scale*.677,j*.771)
			if wave>-.31:
				for k in 3:
					var at:=p+Vector3(rng.randf_range(-.667,.587),.067,rng.randf_range(-.313,.231))
					var tall:=rng.randf_range(.381,1.066) if not quiet else rng.randf_range(.233,.481)
					clump(g,at,tall,2.47*k,true)
	# Drifts at the trail edges, leaving the centre of the walk to Rama.
	for j in 99:
		var p:=Vector3(rng.randf_range(-24.,2.),-.017,rng.randf_range(23.1,40.87))
		var path:=absf(p.x+6.+(p.z-24.)*.137)
		if path<1.61 or absf(p.z-39.417)<1.661:continue
		var size:=rng.randf_range(.176,.481)
		for i in 4:
			var q:=p+Vector3(rng.randfn(.0,.413),.0,rng.randfn(.0,.481))
			clump(g,q,size*(1.-i*.122),j*1.724+i,false)
			if i==0 and j%3==1:rock(g,q,size*.77,j*4.337)
			if i==1 and j%4==0:flower(g,q,size*.541,j*1.313,LOTUS[j%3])
