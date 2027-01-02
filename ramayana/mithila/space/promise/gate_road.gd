extends RefCounted

# The old arch and shops remain accessible. Bring the invitation out to
# the travellers at the first gate they can see from the new causeway.
const ISLAND:=Vector2(23.96,-38.32)
const SILK:=Vector2(-22.,2.0)
const OLD_SILK:=Vector2(-22.,-22.017)
const HALL:=Vector2(-22.,5.18)
const X:=-22.
const STONE:=Color("bd8055")
const LIGHT:=Color("f1c585")
const BLUE:=Color("156f8c")
const CARVING=preload("res://mithila/space/dandaka/carving.gd")

static func arch(layout:Dictionary,p:Vector2,scale:float) -> void:
	layout.items.append(["Arch",p.x,p.y,.0,scale,.0])
	for s:float in [-1.,1.]:
		layout.solids.append([p.x+3.303*scale*s,p.y,.79*scale,.79*scale,4.1])
		layout.items.append(["Flag",p.x+4.02*scale*s,p.y+.23,PI if s>.0 else .0,scale,.0])

static func open(area:String,layout:Dictionary,rows:Array,saved:Dictionary) -> void:
	if area=="ford":
		# A player who already reached the far channel on a prior build
		# should not be sent back through it to meet Vishvamitra.
		if saved.get("area","")==area and int(saved.get("leg",0))>=10 and float(saved.get("z",.0))< -46.:return
		var gate:=ISLAND+Vector2.UP*2.42
		layout.items=layout.items.filter(func(it):
			return it[0] not in ["Bed","Grass"] or Vector2(it[1],it[2]).distance_to(gate)>4.85)
		arch(layout,gate,1.18)
		rows[-1].x=ISLAND.x
		rows[-1].z=ISLAND.y
	elif area=="court":
		# The north rim of the lotus pool carries the mended silk.
		layout.items=layout.items.filter(func(it):return it[0]!="Bed" or Vector2(it[1],it[2]).distance_to(Vector2(-33.,28.16))>2.)
		layout.solids.append([-33.31,28.21,3.72,.74,2.41])
		rows[1].x=-35.421
		rows[1].z=45.23
		# After meeting Sita, the brothers enter the western colonnade.
		# Keep the far doors for saves that already passed this entrance.
		if saved.get("area","")==area and int(saved.get("leg",0))>=8 and float(saved.get("z",.0))<.0:return
		rows[-1].x=HALL.x
		rows[-1].z=HALL.y
	elif area=="city":
		# Leave a passable gap to the side alley while the families
		# waiting for the procession spill out from the shop fronts.
		for visitor in [[-1.54,55.85,.83,2],[-.73,55.17,-.26,6],[1.44,54.75,-.91,1],
			[2.15,53.87,-2.22,5],[-1.99,52.74,1.9,0],[.49,52.11,2.57,3],
			[-2.13,50.59,.16,1],[1.65,50.79,-1.2,2],[-1.73,38.61,.96,5],
			[-2.37,37.49,.19,6],[-2.52,31.35,1.47,1],[-2.84,14.33,1.77,2]]:
			layout.crowd.append(visitor)
		var silk:=SILK
		if saved.get("area","")==area and int(saved.get("leg",0))>=8:
			if float(saved.get("z",.0))< -36.:return
			if float(saved.get("z",.0))< -2.:silk=OLD_SILK
		# The seller takes his basket along the stall front. The full
		# length of a patrol is reserved by the footpath planner.
		if silk==SILK:
			for walker:Array in layout.crowd:
				if walker.size()>=7 and walker[0]<X-2. and walker[4]>X and absf(walker[1]-SILK.y)<1.:
					walker[4]=X-3.48
		arch(layout,silk+Vector2.UP*4.063,.845)
		rows[-1].x=silk.x
		rows[-1].z=silk.y

static func street(x:float,z:float) -> float:
	var edge:=clampf((1.51-absf(x-X))/.393,.0,1.)
	var ramp:=clampf(minf(z+18.,46.-z)*.5,.0,1.)
	return edge*ramp*.132

static func strip(r:Vector3) -> Vector3:
	return Vector3(r.x,street(r.x,r.z)+.008,r.z)

# Continue the tiled line in the fabric over the actual entrance. The
# camera sees this arch from both the causeway side and beside Malini.
static func blue_silk(root:Node3D,entrance_z:float=SILK.y) -> ShaderMaterial:
	var panel=preload("res://mithila/space/promise/silk_frame.gd")
	var fabric:ArrayMesh=panel.fabric_mesh()
	var satin:=ShaderMaterial.new()
	satin.shader=panel.FABRIC
	satin.set_shader_parameter("weave",preload("res://mithila/space/art/mango-bark.webp"))
	satin.set_shader_parameter("gust",.41)
	satin.set_shader_parameter("secured",1.)
	var crossbar:=CARVING.new()
	var mast:=Vector3(X,3.472,entrance_z-3.44)
	crossbar.rod(mast-Vector3.RIGHT*3.34,mast+Vector3.RIGHT*3.34,.05,.05,LIGHT,12)
	for sign_x:float in [-1.,1.]:
		var tip:=mast+Vector3.RIGHT*sign_x*3.372
		crossbar.oval(tip,Vector3(.092,.091,.091),LIGHT)
		for end:float in [2.32,2.705]:
			var p:=mast+Vector3.RIGHT*end*sign_x
			crossbar.rod(p,p+Vector3.FORWARD*.74,.027,.027,LIGHT)
	var paint:=ShaderMaterial.new()
	paint.shader=preload("res://mithila/space/dandaka/emboss.gdshader")
	paint.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	crossbar.finish(root).material_override=paint
	for i:int in [-1,0,1]:
		var hanging:=MeshInstance3D.new()
		var scale_x:=3.354 if i==0 else .684
		var scale_y:=.487 if i==0 else 1.617
		hanging.mesh=fabric
		hanging.material_override=satin
		hanging.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hanging.extra_cull_margin=.48
		root.add_child(hanging)
		hanging.scale=Vector3(scale_x,scale_y,1.)
		hanging.position=mast+Vector3(2.341*i+.637*scale_x,-2.287*scale_y,-.171 if i else -.259)
	return satin

static func paving(root:Node3D) -> void:
	var g:=CARVING.new()
	var sections:=[-1.51,-1.117,-1.04,-.933,-.871,.871,.933,1.04,1.117,1.51]
	var trim:=[STONE.darkened(.29),LIGHT,BLUE,LIGHT,STONE,LIGHT,BLUE,LIGHT,STONE.darkened(.29)]
	for k in 64:
		var z:float=-18.+k
		for j in 9:
			var a:=strip(Vector3(X+sections[j],.0,z))
			var b:=strip(Vector3(X+sections[j+1],.0,z))
			var c:=strip(b+Vector3.BACK*.989)
			var d:=strip(a+Vector3.BACK*.989)
			var pigment:Color=trim[j]
			pigment=pigment.darkened(.048+.046*sin(23.87*k+.347*j))
			g.section(a,b,c,d,pigment,pigment.lightened(.09))
		if k%6==3:
			var centre:=strip(Vector3(X,.0,z+.49))+Vector3.UP*.006
			g.section(centre-Vector3.RIGHT*.237,centre+Vector3.FORWARD*.375,centre+Vector3.RIGHT*.237,centre-Vector3.FORWARD*.375,BLUE,BLUE.lightened(.141))
			for sign_x:float in [-1.,1.]:
				var p:=centre+Vector3.RIGHT*sign_x*.049
				g.section(p+Vector3.RIGHT*sign_x*.44,p+Vector3.FORWARD*.319+Vector3.RIGHT*sign_x*.24,p+Vector3.RIGHT*sign_x*.57,p+Vector3.RIGHT*sign_x*.31,LIGHT.darkened(.19),LIGHT)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://mithila/space/dandaka/emboss.gdshader")
	mat.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	g.finish(root).material_override=mat

static func step(body) -> void:
	if not body.visible:return
	body.position.y=street(body.position.x,body.position.z)
