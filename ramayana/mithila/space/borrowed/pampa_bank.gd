extends RefCounted

# The original flower drifts and open flight corridors belong to the same
# playable shore. Batch just the visible plants from the local Pampa kit.
const BLOOMS:=["LotusGold","LotusRose","LotusViolet","LotusCream"]
const DROPS:=[[-18.67,62.38,.087,1.],[-2.848,62.764,-.243,.571]]

static func canopy(items:Array) -> void:
	# The crowns share the surrounding grove's atlas. Each trunk sinks into
	# the rock it grows from and stays behind the animated water.
	for spec in DROPS:
		var shift:=Vector3(spec[0],.0,spec[1])
		for loc in [Vector3(-3.27,7.686,1.822),Vector3(3.147,7.519,1.461),Vector3(6.218,5.147,.366)]:
			var p:Vector3=shift+loc.rotated(Vector3.UP,spec[2])*spec[3]
			var size:float=spec[3]*(.613+.126*cos(loc.x*1.661))
			items.append(["Mango",p.x,p.z,loc.x*.5,size,p.y])

static func falls(props) -> void:
	var scenery=props.w.district.scenery
	var water:=ShaderMaterial.new()
	water.shader=preload("res://mithila/space/scenery/cascade.gdshader")
	water.set_shader_parameter("water",preload("res://mithila/space/art/kosala-water-normal.webp"))
	water.set_shader_parameter("grain",props.w.district.ground.get_shader_parameter("courtyard"))
	water.set_shader_parameter("evening",clampf(props.w.view.pigments.sunset*1.256,.0,1.))
	# The middle pair of egrets flies through x=-10, z=54. Keep their
	# sightline open and frame that flight between the two waterfalls.
	for spec in DROPS:
		var at:=Vector3(spec[0],.0,spec[1])
		var wall:MeshInstance3D=scenery.prop(props.root,"CascadeCrags",at,spec[2],spec[3])
		var drop:MeshInstance3D=scenery.prop(props.root,"Cataract",at,spec[2],spec[3])
		wall.layers|=4
		drop.layers|=4
		drop.material_override=water

static func plant(rows:Dictionary,key:String,p:Vector3,size:float,turn:float) -> void:
	if not rows.has(key):rows[key]=[]
	var basis:=Basis(Vector3.UP,turn).scaled(Vector3.ONE*size)
	rows[key].append(Transform3D(basis,p))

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

static func build(props,birds:Array) -> void:
	var rows:={}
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
			var level:=Vector3(p.x,-.167+.009*sin(i),p.z)
			plant(rows,"PadMoss" if i%2==0 else "PadJade",level,radius,a)
			if i%2==1 or p.x< -23.:continue
			var h:=rng.randf_range(.139,.297)
			var gap:=INF
			for pair:Vector3 in birds:
				gap=minf(gap,p.distance_squared_to(pair))
			if gap<1.412:continue
			h*=lerpf(.64,1.,smoothstep(1.41,4.,gap))
			plant(rows,BLOOMS[(j+i)%4],p,h,a)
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
				plant(rows,"PampaPebble",p,scale,2.277*j)
				plant(rows,"PampaPebble",p+Vector3(.624,-.033,.413),scale*.677,j*.771)
			if wave>-.31:
				for k in 3:
					var at:=p+Vector3(rng.randf_range(-.667,.587),.067,rng.randf_range(-.313,.231))
					var tall:=rng.randf_range(.381,1.066) if not quiet else rng.randf_range(.233,.481)
					plant(rows,"PampaReed",at,tall,2.47*k)
	# Drifts at the trail edges, leaving the centre of the walk to Rama.
	for j in 99:
		var p:=Vector3(rng.randf_range(-24.,2.),-.017,rng.randf_range(23.1,40.87))
		var path:=absf(p.x+6.+(p.z-24.)*.137)
		if path<1.61 or absf(p.z-39.417)<1.661:continue
		var size:=rng.randf_range(.176,.481)
		for i in 4:
			var q:=p+Vector3(rng.randfn(.0,.413),.0,rng.randfn(.0,.481))
			plant(rows,"GrassBlade",q,size*(1.-i*.122),j*1.724+i)
			if i==0 and j%3==1:plant(rows,"PampaPebble",q,size*.77,j*4.337)
			if i==1 and j%4==0:plant(rows,BLOOMS[j%3],q,size*.541,j*1.313)
	for key in rows:props.w.district.scenery.group(props.root,key,rows[key])

# The meeting, the farewell and the wet season share the same water.
# Leave the central approach open, including the line from Rama to the falls.
static func drift(props) -> void:
	var world=props.w
	var rows:={}
	var west:bool=world.area=="questions"
	var centre:=-34. if west else -18.
	for side:float in [-1.,1.]:
		for j in 13:
			var along:=centre+side*(1.347+.946*j)
			var bend:=44.271+.764*sin(1.247*j+side)+.214*j
			for k in 3:
				var angle:=1.391*j+2.356*k+side
				var p:=Vector3(along+.341*sin(angle),-.169+.004*k,bend+.597*cos(angle))
				var size:=.301+.093*sin(1.242*angle)
				plant(rows,"PadJade" if k%2 else "PadMoss",p,size,angle)
				if k==1 and (j+int(side))%3:
					plant(rows,"LotusRose" if j%2 else "LotusCream",p+Vector3.UP*.096,size*.686,angle)
			if j<4:continue
			for k in 4:
				var p:=Vector3(along+.141*k,-.207,42.997+.341*cos(1.721*j+k))
				plant(rows,"PampaReed",p,.717+.316*cos(3.617*k+1.421*j),1.726*j+2.514*k)
	for key in rows:world.district.scenery.group(props.root,key,rows[key])

static func kin(world,stage:Node3D,base:Vector3,river:bool) -> void:
	var scenery=world.district.scenery
	var town=preload("res://mithila/space/borrowed/kishkindha.gd")
	var grove:Array[Transform3D]=[]
	for side:float in [-1.,1.]:
		var first:=Vector3(side*(3.672 if river else 3.014),.0,-5.58 if river else -8.141)
		var second:=Vector3(side*(7.841 if river else 7.612),.0,-.471 if river else -3.911)
		var lean:=.241*side
		var slope:=Basis(Vector3.UP,-lean).scaled(Vector3.ONE*(1.+.083*side))
		grove.append(Transform3D(slope,base+first))
		grove.append(Transform3D(Basis(Vector3.UP,-5.467*lean),base+second))
	scenery.group(stage,"KinsmenGrove",grove)
	scenery.group(stage,"KinsmenLeaves",grove).material_override=world.props.leaves_in_view()
	scenery.group(stage,"KinsmenShade",grove).material_override=town.ground_shade()
	if river:
		town.court(world,stage,base,.486)
		scenery.prop(stage,"PampaArch",base+Vector3.FORWARD*4.823)
		var at:=base+Vector3.BACK*4.774
		scenery.prop(stage,"TaraSteps",at)
		var rill:MeshInstance3D=scenery.prop(stage,"PampaInlet",at)
		rill.material_override=world.district.water
		rill.lod_bias=5.
	else:
		town.gathering(world,stage,"SandalBed",base+Vector3(-.181,.0,-4.263))
