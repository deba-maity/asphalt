extends RefCounted

# A pavilion is authored in units of the supporting tower's radius. The
# builder keeps one copy of each roof and transforms it into the same
# sector as its supporting walls. Corner posts and lamps stay on the deck
# when the tower size or bearing changes.
const TILE:=11./255.
const RIB:=2./255.
const GOLD:=Color("e8af53")
const WOOD:=Color("623025")
const SHADE:=Color("45313a")
const PAINT:=[
	[Color("dec198"),Color("a23422"),Color("23746e")],
	[Color("a04a2e"),Color("792824"),Color("564555")],
	[Color("e5c591"),Color("bc6432"),Color("236974")],
]

static func spoke(a:float) -> Vector3:
	return Vector3(cos(a),.0,sin(a))

# Unwrap every petal and every roof facet. The last seam has its own UV,
# so decorative courses meet around the entire rim without reversing.
static func shell(m,n:int,lo:Vector2,hi:Vector2,ink:Color,paint:float,v0:float,v1:float) -> void:
	var first:int=m.points.size()
	m.windows.resize(first)
	var tile:=paint==TILE
	for i in n+1:
		var ray:=spoke(TAU*i/n)
		m.add(ray*lo.x+Vector3.UP*lo.y,ink*.812,paint)
		m.add(ray*hi.x+Vector3.UP*hi.y,ink,paint)
		var u:=float(i)*6. if tile else float(i)
		m.windows.append(Vector2(u,v0))
		m.windows.append(Vector2(u,v1))
		if i==n:break
		var a:=first+i*2
		m.indices.append_array(PackedInt32Array([a,a+1,a+2,a+2,a+1,a+3]))

static func shaft(m,at:Vector3,a:float,stone:Color,detail:bool) -> void:
	if detail:
		m.band(at,.091,.069,.114,stone,4,a)
		m.band(at+Vector3.UP*.114,.054,.041,.481,stone*.907,4,a)
		m.band(at+Vector3.UP*.593,.049,.125,.144,stone,4,a)
	else:
		m.band(at,.076,.048,.622,stone,4,a)
		m.band(at+Vector3.UP*.616,.054,.123,.121,stone,4,a)

static func canopy(m,detail:bool,tile:Color,variant:int) -> void:
	# Bend the slope over the eaves. The pitch is steeper on the small
	# towers, giving a separate outline to the roofs behind each lane.
	var shoulder:=Vector2(.789,.997)
	var crest:=Vector2(.336,1.286+.17*variant)
	shell(m,4,Vector2(1.179,.891),shoulder,tile,TILE,.0,.521)
	shell(m,4,shoulder,crest,tile,TILE,.521,1.97)
	m.band(Vector3.UP*crest.y,crest.x,.0,.099,WOOD,4)
	m.band(Vector3.UP*(crest.y+.031),.379,.288,.069,GOLD,4)
	m.band(Vector3.UP*(crest.y+.077),.309,.049,.098,tile,4)
	m.band(Vector3.UP*(crest.y+.162),.069,.0,.212,GOLD,6)
	if detail:
		for i in 4:
			var at:=spoke(PI*.5*i)*.971+Vector3.UP*.923
			m.band(at,.056,.069,.081,GOLD,5)
			m.band(at+Vector3.UP*.074,.088,.0,.141,tile.lightened(.16),5)

static func dome(m,detail:bool,tile:Color,variant:int) -> void:
	var n:=16 if detail else 8
	m.band(Vector3.UP*.89,1.179,.891,.092,tile,8)
	m.band(Vector3.UP*.982,.895,.904,.048,GOLD,8)
	m.band(Vector3.UP*1.03,.906,.795,.082,WOOD,8)
	var profile:=[Vector2(.796,1.11),Vector2(.787,1.324),Vector2(.643,1.618),
		Vector2(.32,1.866+.094*variant),Vector2(.078,1.966+.123*variant)]
	for j in range(1,profile.size()):
		shell(m,n,profile[j-1],profile[j],tile.lightened(.039*j),RIB,(j-1)*.25,j*.25)
	var apex:float=profile[-1].y
	m.band(Vector3.UP*(apex-.047),.208,.236,.093,GOLD,8)
	m.band(Vector3.UP*(apex+.046),.23,.109,.122,WOOD,8)
	m.band(Vector3.UP*(apex+.168),.117,.0,.365,GOLD,8)
	if detail:
		# Miniature corner shrines frame the neck of the dome.
		for i in 4:
			var p:=spoke(PI*.5*i)*.938+Vector3.UP*.95
			m.band(p,.112,.111,.162,GOLD,5)
			m.band(p+Vector3.UP*.161,.173,.04,.148,tile,5)
			m.band(p+Vector3.UP*.307,.047,.0,.137,GOLD,5)

static func build(m,theme:int,grand:bool,variant:int,detail:bool) -> void:
	var stone:Color=PAINT[theme][0]
	var tile:Color=PAINT[theme][1+variant]
	var n:=8 if grand else 4
	var roof:=WOOD if theme!=1 else SHADE
	# Cornice, soffit, fascia and deck. Close the underside so that
	# a low camera never sees daylight through the overhanging eaves.
	m.band(Vector3.DOWN*.066,.891,1.119,.071,roof,n)
	m.band(Vector3.UP*.005,1.119,1.134,.044,GOLD,n)
	m.band(Vector3.UP*.049,1.134,.0,.014,stone,n)
	m.wall(Vector3.UP*.053,.726,.746,stone.darkened(.318),n,.0)
	for i in n:
		var a:=TAU*i/n
		shaft(m,spoke(a)*.934+Vector3.UP*.042,a+PI*.25,stone,detail)
		# A rail runs through the posts. Light sits on the rail's top.
		var centre:=spoke(a+PI/n)*.947*cos(PI/n)
		if not grand and detail:shaft(m,centre+Vector3.UP*.042,a,stone,detail)
		if (i+variant)%2==0:
			var at:=centre
			if not grand and detail:at=centre+centre.cross(Vector3.UP)*.418
			m.band(at+Vector3.UP*.268,.054,.071,.061,GOLD,5)
			m.band(at+Vector3.UP*.329,.049,.0,.137,GOLD,5,.0,.816)
	m.band(Vector3.UP*.051,.939,.926,.177,roof,n)
	m.band(Vector3.UP*.228,.992,.997,.044,stone,n)
	m.band(Vector3.UP*.722,.977,.0,.036,roof,n)
	m.band(Vector3.UP*.717,.926,1.228,.062,roof,n)
	m.band(Vector3.UP*.779,1.228,1.23,.047,GOLD,n)
	m.band(Vector3.UP*.826,1.23,1.179,.066,tile,n)
	if grand:dome(m,detail,tile,variant)
	else:canopy(m,detail,tile,variant)
