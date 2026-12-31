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
		band(p,r*.86,r*.887,.084*r,gold,sides,angle)
		band(p,r*.76,r*.791,.28*r,copper,sides,angle)
		band(p+Vector3.UP*.28*r,r*.791,r*.511,.318*r,copper.lightened(.08),sides,angle)
		band(p+Vector3.UP*.598*r,r*.511,.06*r,.244*r,gold,sides,angle)
		band(p+Vector3.UP*.842*r,.091*r,.004,.602*r,gold,5)

	func arcade(top:Vector3,r:float,h:float,sides:int,angle:float) -> void:
		var up:=Vector3.UP
		var width:=minf(.226*r,.18*h)
		# A real reveal and a corbel at either end of each bay.
		for i in sides:
			var a:=angle+TAU*(i+.5)/sides
			var ray:=Vector3(cos(a),.0,sin(a))
			var front:=top+ray*(r*.952*cos(PI/sides))
			var sill:=front-up*width*3.871
			band(sill,width*.823,width*.662,2.464*width,shale.darkened(.51),5,a)
			band(sill+up*2.464*width,width*.662,.004,width*.823,shale.darkened(.394),5,a)
			var side:=ray.cross(up)
			for sign_x:float in [-1.,1.]:
				var post:=sill+side*width*.86*sign_x
				band(post,width*.196,width*.163,2.831*width,limestone,4,a)
				band(post+up*2.78*width,width*.186,width*.38,width*.76,copper,4,a)
			if (i+int(h))%3==1:
				band(sill+ray*width*.825,width*.19,width*.117,width*.94,gold,4,a,.84)

	func pavilion(p:Vector3,r:float,h:float,a:float,grand:bool) -> void:
		var wall:=limestone.lerp(shale,random.randf_range(.0,.38))
		var up:=Vector3.UP
		var side:=4 if not grand else 8
		band(p,r,r*.907,h,wall,side,a)
		var cornice:=p+up*h
		band(cornice-up*r*.283,r*.936,r*.986,.189*r,shale,side,a)
		band(cornice-up*r*.094,r*.979,r*1.067,.073*r,gold,side,a)
		if grand or (detail>0 and int(h*2.)%3==0):
			arcade(cornice,r,h,side,a)
			band(cornice-up*r*.942,r*.984,r*1.018,r*.092,copper,side,a)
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

	func grove(p:Vector3,h:float,pine:bool,near_city:=false) -> void:
		var up:=Vector3.UP
		var drift:=Vector3(random.randf_range(-.115,.115)*h,.0,.0)
		var tip:=p+up*h*.641+drift
		var leaf:=Color("314b32").lerp(Color("89984c"),random.randf_range(.0,.85))
		band(p,h*.04,h*.024,h*.69,bark,4,.0,.0,drift)
		if pine:
			for i in 3:
				var r:float=h*(.213-i*.039)
				band(tip+up*h*(i*.182-.361),r,.013,h*.452,leaf,5)
			return
		# Overlap uneven crowns above forked boughs. The variation is
		# keyed to position so the tree keeps its shape across detail levels.
		var phase:=p.x*.773+p.z*.245
		var groups:=5 if detail==0 else 8
		for i in groups:
			var a:=phase+i*2.4
			var reach:=.0 if i==0 else .167+.059*cos(1.3*a)
			var height:=.186 if i==0 else .037+.087*cos(3.163*a+phase)
			var arm:=Vector3(cos(a),.0,sin(a))*reach*h
			var low:=tip+arm+up*h*height
			var width:=h*(.206 if not i else .141+.044*sin(phase+1.773*i))
			var crown:=leaf.darkened(.127+.121*cos(a*7.73))
			if i>0 and i<5:
				band(tip-up*.266*h,h*.016,h*.011,(.266+height)*h,bark,4,a,.0,arm)
			# Spread the outline over several boughs. A wide view of the
			# court can be within thirty metres of the outer tree line.
			var reach_up:=width*(.45+.065*cos(phase+2.714*i))
			var offset:=arm*.23
			band(low-up*width*.653,width*.32,width*.913,width*.653,crown.darkened(.235),7,a,.02)
			band(low,width*.913,width*.746,reach_up,crown,7,a,.02,offset)
			band(low+offset+up*reach_up,width*.746,.0,width*.273,crown.lightened(.074),7,a,.02)
			if not near_city:continue
			for k in (3 if detail==0 else 5):
				var t:float=a+2.396*k
				var spray:=Vector3(cos(t),.0,sin(t))
				var lobe:=width*(.249+.062*cos(k*3.477+phase))
				var cluster:=low+spray*width*(.803+.157*sin(t*1.473))+up*width*(.245+.29*sin(t*1.91))
				var tint:=crown.lerp(leaf.lightened(.117),.33+.22*sin(t*.71))
				band(cluster-up*lobe*.83,lobe*.19,lobe,lobe*.83,tint.darkened(.15),5,t,.02)
				band(cluster,lobe,.0,lobe*.716,tint,5,t,.02,spray*lobe*.466)

	func crag(p:Vector3,r:float,h:float) -> void:
		var d:=Vector3(r*.13,.0,-r*.14)
		var angle:=random.randf_range(.0,PI)
		var rock:=shale.lerp(Color("8f8062"),random.randf_range(.1,.7))
		band(p,r,r*.77,h*.414,rock,7,angle,.0,d)
		var left:=p+Vector3.UP*h*.414+d
		band(left,r*.77,r*.23,h*.512,rock.lightened(.073),7,angle,.0,-d*1.89)
		band(left+Vector3.UP*h*.512-d*1.89,r*.23,.012,h*.074,Color("69714c"),7,angle)
		# Split the skyline into shelves and a tumble of smaller spurs.
		for j in 6:
			var a:=angle+j*2.411
			var toe:=p+Vector3(cos(a),.0,sin(a))*r*(.786+.179*sin(a*3.13))
			var y:=h*(.51+.27*cos(a*3.57))
			var width:=r*(.331+.113*cos(j*4.738))
			var lean:=Vector3(sin(a),.0,cos(a))*r*.176
			band(toe,width*1.27,width,.71*y,rock.darkened(.19),5,a,.0,lean)
			band(toe+lean+Vector3.UP*.71*y,width,width*.89,.24*y,rock,5,a)
			band(toe+lean+Vector3.UP*.95*y,width*.89,.0,.05*y,Color("758044"),5,a)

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
	builder.band(centre,66.,.001,.016,Color("795844"),32,.0,.047)
	var info:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://sets/rooftops.json"))
	for j in info.roofs.size():
		var roof:Dictionary=info.roofs[j]
		for side:float in [-1.,1.]:
			var along:=Vector3.BACK
			var outer:=Vector3.RIGHT*side
			var sill:=Vector3(roof.x+side*roof.w*.5,roof.y-2.347,roof.z)
			var cover:=builder.copper if j%3==0 else Color("2c7772") if j%3==1 else Color("a93938")
			for k in 8:
				var start:=sill+along*(k-4.)*.117*float(roof.d)
				var stop:=start+along*.117*float(roof.d)
				var slope:=outer*1.181-Vector3.UP*.438
				var n:=builder.points.size()
				var shade:=cover if k%2 else cover.lightened(.227)
				builder.add(start,cover)
				builder.add(stop,cover)
				builder.add(start+slope,shade)
				builder.add(stop+slope,shade)
				builder.add(start.lerp(stop,.5)+slope-Vector3.UP*.227,builder.gold)
				builder.indices.append_array(PackedInt32Array([n,n+1,n+2,n+1,n+3,n+2,n+2,n+3,n+4]))
			for s:float in [-1.,1.]:
				var lamp:=sill+along*float(roof.d)*.441*s+outer*1.08
				var foot:=Vector3(lamp.x,-6.203,lamp.z)
				builder.band(foot,.089,.061,lamp.y+5.79,builder.bark,6)
				builder.band(lamp-Vector3.UP*.527,.151,.172,.102,builder.gold,6)
				builder.band(lamp-Vector3.UP*.421,.135,.142,.327,builder.gold,6,.0,.98)
				builder.band(lamp-Vector3.UP*.094,.238,.0,.23,builder.copper,6)
				# Pools of warm light land below the windows.
				for k in 3:
					var h:=k*.009
					builder.band(foot+Vector3.UP*h,1.19-.317*k,.0,.007,Color("714735"),11,.0,.073+.049*k)
	for x in range(-6,7):
		for z in range(-8,9):
			var foot:=centre+Vector3(x*4.48,.023,z*4.632)
			if (x+z)%4==0 or x==0:
				builder.band(foot,3.011,.016,.014,Color("966745"),4,PI*.25,.047)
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
	# The second row is supplied by the roof course's citadel GLB.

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
			var height:=h*(.87 if region in ["kosala","mithila"] else 1.42)
			builder.grove(at+ray.cross(Vector3.UP)*size*1.7,height,false,region in ["mithila","kosala"])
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
	mat.set_shader_parameter("canopy",preload("res://mithila/space/art/earth.webp"))
	mat.set_shader_parameter("dusk",dusk)
	mat.set_shader_parameter("fire",1. if fire else .0)
	mat.set_shader_parameter("reach",74. if region in ["shoals","roofs"] else 128. if region=="palace" else 294. if region=="coast" else 223.)
	group.material_override=mat
	root.add_child(group)
	return group
