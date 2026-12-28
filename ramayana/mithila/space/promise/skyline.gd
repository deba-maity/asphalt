extends RefCounted

# Only the silhouette of the outer district is visible from walking height.
# Bake all the small forms together so the skyline costs one opaque draw.
const MATERIAL=preload("res://mithila/space/promise/skyline.gdshader")
const CITY:=["mithila","kosala","saket","lanka","roofs","palace"]
const RIVER:=["sarayu","ganga","yamuna","tamasa","ford"]
static var meshes:Dictionary={}

class Builder:
	var points:=PackedVector3Array()
	var colours:=PackedColorArray()
	var indices:=PackedInt32Array()
	var random:=RandomNumberGenerator.new()
	var detail:=0
	var copper:=Color("b86436")
	var gold:=Color("e1a756")
	var limestone:=Color("d39e68")
	var shale:=Color("535462")
	var bark:=Color("514136")

	func add(v:Vector3,ink:Color,glow:=.0) -> void:
		points.append(v)
		colours.append(Color(ink,glow))

	# A tapered band between two profiles. Close every roof at its apex.
	func band(p:Vector3,r:float,top:float,height:float,ink:Color,sides:=6,angle:=.0,glow:=.0,offset:=Vector3.ZERO) -> void:
		var first:=points.size()
		for j in sides:
			var a:=angle+TAU*j/sides
			var ray:=Vector3(cos(a),.0,sin(a))
			add(p+ray*r,ink*.81,glow)
			add(p+ray*top+Vector3.UP*height+offset,ink,glow)
			var m:=first+j*2
			var n:=first+((j+1)%sides)*2
			indices.append_array(PackedInt32Array([m,m+1,n,n,m+1,n+1]))

	func dome(p:Vector3,r:float,angle:float) -> void:
		var sides:=6 if detail==0 else 10
		band(p,r*.76,r*.791,.28*r,copper,sides,angle)
		band(p+Vector3.UP*.28*r,r*.791,r*.511,.318*r,copper.lightened(.08),sides,angle)
		band(p+Vector3.UP*.598*r,r*.511,.06*r,.244*r,gold,sides,angle)
		band(p+Vector3.UP*.842*r,.091*r,.004,.602*r,gold,5)

	func pavilion(p:Vector3,r:float,h:float,a:float,grand:bool) -> void:
		var wall:=limestone.lerp(shale,random.randf_range(.0,.38))
		var up:=Vector3.UP
		var side:=4 if not grand else 8
		band(p,r,r*.907,h,wall,side,a)
		var cornice:=p+up*h
		band(cornice-up*.05,r*1.06,r*1.112,.148*r,copper,side,a)
		var top:=cornice+up*r*.124
		if grand:
			band(top,r*.727,r*.71,.634*r,shale,8,a)
			for i in (8 if detail>0 else 4):
				var u:=a+TAU*i/(8 if detail>0 else 4)
				var ray:=Vector3(cos(u),.0,sin(u))
				var post:=top+ray*.79*r
				band(post,.078*r,.062*r,.645*r,limestone,4)
				if i%2==0:
					var lamp:=post+Vector3(-ray.z,.0,ray.x)*.241*r+up*r*.175
					band(lamp,.073*r,.048*r,.224*r,gold,4,.0,.95)
			top+=up*.634*r
			band(top,r,r,.063*r,gold,8,a)
			band(top+up*r*.063,r,r*.55,.161*r,copper,8,a)
			dome(top+up*r*.221,r*.947,a)
		else:
			band(top,r*1.112,r*.49,.391*r,copper,4,a)
			band(top+up*r*.391,r*.49,.028,.095*r,gold,4,a)
			if detail>0:
				for i in 4:
					var u:=a+PI*.25+i*PI*.5
					var at:=cornice+Vector3(cos(u)*.672,-.463,sin(u)*.672)*r
					band(at,r*.096,r*.087,.25*r,shale,4,u,.37)

	func grove(p:Vector3,h:float,pine:bool) -> void:
		var up:=Vector3.UP
		var tip:=p+up*h*.641
		var drift:=Vector3(random.randf_range(-.115,.115)*h,.0,.0)
		var leaf:=Color("314b32").lerp(Color("89984c"),random.randf_range(.0,.85))
		band(p,h*.04,h*.024,h*.69,bark,4,.0,.0,drift)
		if pine:
			for i in 3:
				var r:float=h*(.213-i*.039)
				band(tip+up*h*(i*.182-.361),r,.013,h*.452,leaf,5)
			return
		var groups:=1 if detail==0 else 3
		for i in groups:
			var a:=TAU*i/groups
			var low:=tip+drift+Vector3(cos(a)*.124 if i else .0,.013 if i else .074,sin(a)*.124 if i else .0)*h
			var width:=h*(.318 if not i else .216)
			band(low-up*h*.174,width*.37,width,h*.174,leaf.darkened(.13),6,a)
			band(low,width,width*.66,h*.145,leaf,6,a)
			band(low+up*h*.145,width*.66,.014,h*.117,leaf.lightened(.056),6,a)

	func crag(p:Vector3,r:float,h:float) -> void:
		var d:=Vector3(r*.13,.0,-r*.14)
		var angle:=random.randf_range(.0,PI)
		var rock:=shale.lerp(Color("8f8062"),random.randf_range(.1,.7))
		band(p,r,r*.77,h*.414,rock,7,angle,.0,d)
		var left:=p+Vector3.UP*h*.414+d
		band(left,r*.77,r*.23,h*.512,rock.lightened(.073),7,angle,.0,-d*1.89)
		band(left+Vector3.UP*h*.512-d*1.89,r*.23,.012,h*.074,Color("69714c"),7,angle)

	func bake() -> ArrayMesh:
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=points
		data[Mesh.ARRAY_COLOR]=colours
		data[Mesh.ARRAY_INDEX]=indices
		var mesh:=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		return mesh

static func lower_city(builder:Builder) -> void:
	# The rooftop kit ends at -6.32 m. An octagonal street grid fills
	# the gaps below it without touching a playable roof or jump.
	var centre:=Vector3(.0,-6.235,-16.)
	builder.band(centre,66.,.001,.016,Color("443132"),32)
	for x in range(-6,7):
		for z in range(-8,9):
			var foot:=centre+Vector3(x*4.48,.023,z*4.632)
			if (x+z)%4==0 or x==0:
				builder.band(foot,3.011,.016,.014,Color("5d4337"),4,PI*.25)
			if x%3==0 or z%4==1:
				var at:=foot+Vector3(1.721,.0,1.417)
				builder.band(at,.113,.081,1.153,builder.copper,4)
				builder.band(at+Vector3.UP*1.152,.186,.142,.297,builder.gold,5,.0,.938)
				builder.band(at+Vector3.UP*1.447,.28,.0,.227,builder.copper,5)
			elif (x+z)%3==1 and abs(x)>1:
				var height:=builder.random.randf_range(.971,1.677)
				var ink:=builder.copper if (x-z)%2==0 else Color("307170")
				builder.band(foot,1.873,1.694,height,builder.shale,4,PI*.25)
				builder.band(foot+Vector3.UP*height,2.22,.016,.534,ink,4,PI*.25)
	# The second row breaks up the tall defensive towers behind the roofs.
	for i in 21:
		var a:=i*TAU/21.
		var ray:=Vector3(cos(a),.0,sin(a))
		var r:=minf(19./maxf(absf(ray.x),.001),29./maxf(absf(ray.z),.001))
		var size:=builder.random.randf_range(2.14,3.411)
		var height:=builder.random.randf_range(6.5,9.411)
		builder.pavilion(centre+ray*r,size,height,a+PI*.25,i%6==1)

static func city_blocks(builder:Builder,region:String) -> void:
	var urban:=region=="roofs"
	var walled:=region in ["roofs","lanka"]
	var local:=region=="palace"
	var origin:=Vector3(.0,-5.,-16.) if urban else Vector3(.0,-4.,.0)
	if walled:
		builder.limestone=Color("986043")
		builder.copper=Color("883431")
		builder.gold=Color("efa02d")
	if urban:lower_city(builder)
	var count:=24 if urban else 34
	for j in count:
		var angle:float=TAU*j/count
		var ray:=Vector3(cos(angle),.0,sin(angle))
		var lane:=minf(79./maxf(absf(ray.x),.001),94./maxf(absf(ray.z),.001))
		var inner:=minf(24./maxf(absf(ray.x),.001),36./maxf(absf(ray.z),.001)) if urban else 38. if local else lane+11.
		var size:=1.68 if urban else 2.8 if local else 4.6
		var high:=j%4==0 or j%9==2
		var a:=angle+PI*.25
		var radius:=size*builder.random.randf_range(.82,1.45)
		var at:=origin+ray*(inner+size*builder.random.randf_range(.43,1.68))
		var street:=(j%9==1 or j%13==5) and not walled
		if street:continue
		var h:=builder.random.randf_range(2.09,3.99)*size- at.y
		builder.pavilion(at,radius,h,a,false)
		var far:=origin+ray*(inner+(6.41 if urban else 5.1)*size)
		if high:
			builder.pavilion(far,radius*1.743,h*1.416,a,true)
			if builder.detail>0:
				var wing:=ray.cross(Vector3.UP)*radius*1.845
				for direction in [-1.,1.]:
					builder.pavilion(far+wing*direction,radius*.558,h*1.266,a,true)
		elif j%3==0 or walled:
			builder.pavilion(far,radius*1.39,h*1.5,a,false)
		if not walled and j%3!=0:
			builder.grove(at+ray.cross(Vector3.UP)*size*1.7,h*1.42,false)
		if walled and builder.detail>0:
			var side:=ray.cross(Vector3.UP)
			builder.band(at+side*size*1.42,size*1.363,size*1.23,h*.72,builder.shale,4,a)
			for i in 4:
				var at_top:=at+Vector3.UP*h*.72+side*size*(.82+.44*i)-ray*.73*size
				builder.band(at_top,size*.21,size*.205,size*.287,builder.limestone,4,a)

static func woodland(builder:Builder,region:String) -> void:
	var snowy:=region=="peaks"
	var riverside:=region in RIVER
	var count:=60
	for j in count:
		var angle:=TAU*(j+builder.random.randf_range(-.32,.32))/count
		var ray:=Vector3(cos(angle),.0,sin(angle))
		if riverside and absf(ray.z)<.213:continue
		var lane:=minf(79./maxf(absf(ray.x),.001),94./maxf(absf(ray.z),.001))
		var at:=ray*(lane+builder.random.randf_range(6.,19.))-Vector3.UP*1.23
		var width:=builder.random.randf_range(2.7,5.74)
		if riverside and j%8==3:
			builder.pavilion(at,width,width*1.52,angle+PI*.25,true)
			continue
		if snowy or j%5==0:
			builder.crag(at+ray*6.,width*1.87,width*(3.15 if snowy else 1.81))
		for k in 2:
			var pos:=at+ray.cross(Vector3.UP)*width*(k-1.)
			builder.grove(pos,width*builder.random.randf_range(1.744,3.83),snowy)

static func headlands(builder:Builder,local:bool) -> void:
	# Keep the passage ahead and behind the traveller free. The outer
	# rocks of the flying set fit inside its existing sky sphere.
	for i in 9:
		var a:=float(i)*.203-.813
		var size:=builder.random.randf_range(2.06,4.67)
		var distance:=builder.random.randf_range(48.,59.) if local else builder.random.randf_range(173.,226.)
		for bank in [-1.,1.]:
			if (i==3 or i==4) and bank==1.:continue
			var foot:=Vector3(bank*cos(a)*distance,-1.21,sin(a)*distance)
			var scale:=1. if local else 3.4
			builder.crag(foot,size*scale*1.31,size*scale*builder.random.randf_range(.63,1.71))
			builder.crag(foot+Vector3(2.22,-.18,2.93)*scale,size*.71*scale,size*.69*scale)

static func mesh_for(region:String,level:int) -> ArrayMesh:
	var detail:=clampi(level,0,1)
	var key:=region+str(detail)
	if meshes.has(key):return meshes[key]
	var builder:=Builder.new()
	builder.random.seed=3721+absi(region.hash())
	builder.detail=detail
	if region in CITY:city_blocks(builder,region)
	elif region in ["shoals","coast"]:headlands(builder,region=="shoals")
	else:woodland(builder,region)
	meshes[key]=builder.bake()
	return meshes[key]

static func install(root:Node3D,region:String,level:int,dusk:float,fire:=false) -> MeshInstance3D:
	var group:=MeshInstance3D.new()
	group.name="DistantScenery"
	group.mesh=mesh_for(region,level)
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new()
	mat.shader=MATERIAL
	mat.set_shader_parameter("dusk",dusk)
	mat.set_shader_parameter("fire",1. if fire else .0)
	mat.set_shader_parameter("reach",74. if region in ["shoals","roofs"] else 128. if region=="palace" else 294. if region=="coast" else 223.)
	group.material_override=mat
	root.add_child(group)
	return group
