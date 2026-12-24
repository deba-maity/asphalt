extends RefCounted
# A single batch of loose kusa for each bed. The weight of a person
# bends the stems at shoulder and hip, leaving the margins standing.
const CARVE:=preload("res://mithila/space/dandaka/carving.gd")
const PALETTE:=[Color("918044"),Color("ac8f4c"),Color("736132"),Color("aea054"),Color("a48041"),Color("d8b967")]
const SECTIONS:=9

static func hollow(p:Vector2,slender:float) -> float:
	var x:=(p.x-.032*sin(4.5*p.y))/slender
	var shoulders:=Vector2(x/.388,(p.y+.191)/.298).length()
	var waist:=Vector2(x/.242,(p.y-.028)/.461).length()
	var hip:=Vector2(x/.276,(p.y-.296)/.278).length()
	var chin:=Vector2(x/.147,(p.y+.55)/.153).length()
	return 1.-smoothstep(.526,1.154,minf(minf(shoulders,chin),minf(waist,hip)))

static func scatter(parent:Node3D,place:Vector3,second:bool) -> void:
	var g:=CARVE.new()
	var rng:=RandomNumberGenerator.new()
	rng.seed=327 if second else 278
	var slim:=.849 if second else 1.
	for i in 167:
		var layer:=float(i)/167.
		var x:=(fposmod(i*.618,1.)-.5)*.971
		var end:=.974+rng.randf_range(-.177,.116)
		var length:=end+rng.randf_range(.841,1.046)
		var variation:=rng.randf_range(-.169,.169)
		var crease:=rng.randf_range(.013,.044)
		var width:=lerpf(.0144,.0033,sqrt(layer))
		var shake:=rng.randf_range(-2.4,2.4)
		var tip:=rng.randf_range(.0,.137)
		var pigment:Color=PALETTE[rng.randi_range(0,PALETTE.size()-1)]
		var prev:=Vector3.ZERO
		var across:=Vector3.ZERO
		var last:=pigment
		for j in SECTIONS+1:
			var t:=float(j)/SECTIONS
			var u:=x+variation*(t-.5)+crease*sin(t*6.558+shake)
			var v:=end-length*t
			var press:=hollow(Vector2(u,v),slim)
			var height:=(.025+.028*layer+crease*.64+.014*absf(u))*(1.-.723*press)
			height+=.006*sin(8.*t+shake)+tip*pow(t,9.)*(.357+.612*absf(x))
			var p:=Vector3(u+signf(u)*press*.024,height,v)
			var offset:=Vector3(width*(1.-.979*pow(t,5.)),.0027*cos(t*5.+shake),.0012*variation)
			var shade:=pigment.darkened(.374*press+.137*(1.-layer)).lightened(.133*t*t)
			if j>0:g.section(prev-across,prev+across,p+offset,p-offset,last,shade)
			prev=p
			across=offset
			last=shade
	# Short fibres gather where the shoulder displaced the longer blades.
	for j in 49:
		var angle:=rng.randf_range(.0,TAU)
		var wing:=Vector3(-sin(angle),.0,cos(angle))
		var point:=Vector3(cos(angle)*.381*slim,.063+rng.randf_range(.0,.026),-.19+sin(angle)*.29)
		var span:=rng.randf_range(.019,.144)
		var offset:=Vector3(cos(angle),.092,sin(angle))*.0037
		var colour:Color=PALETTE[rng.randi_range(0,PALETTE.size()-1)]
		g.section(point-offset,point+offset,point+wing*span+offset*.17,point+wing*span-offset*.17,colour,colour.lightened(.273))
	var stems:=g.finish(parent,place)
	stems.name="KusaSilk" if second else "KusaHollow"
