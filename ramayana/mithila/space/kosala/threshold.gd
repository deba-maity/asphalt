extends RefCounted

# At Valmiki's hermitage and the threshold of the family's new home.
const SHORE:=Vector3(-18.,.0,42.)
var w
var house:
	get:return w.props.shelter
var p:
	get:return w.props
var a:Dictionary:
	get:return w.view.actors
var clay:MeshInstance3D
var water:MeshInstance3D
var bowl:MeshInstance3D
var brush:MeshInstance3D
var flames:Node3D
var immersed:=false
var waterline:=1.
var carried:=.0
var entered:=false
var splashes:=0

func build(h) -> void:
	w=h.w
	clay=h.jar
	water=p.part("milk",clay,Vector3.ZERO,.0,false)
	var surface:=StandardMaterial3D.new()
	surface.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.cull_mode=BaseMaterial3D.CULL_DISABLED
	surface.albedo_color=Color("447677")
	water.material_override=surface
	flames=p.bundle(p.root,h.flowers.position)
	var heat:=ShaderMaterial.new()
	heat.shader=preload("res://mithila/space/kosala/embers.gdshader")
	for i in 6:
		var spark:=MeshInstance3D.new()
		var wick:=QuadMesh.new()
		wick.size=Vector2(.312,.56+.139*sin(i*2.73))
		spark.mesh=wick
		spark.material_override=heat
		spark.position=Vector3(.154*cos(i*2.416),.338,.173*sin(i*2.416))
		spark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flames.add_child(spark)
	bowl=p.part("cup_bowl",p.root,h.flowers.position,.0,false)
	brush=p.part("sheaf",p.root,h.flowers.position,.0,false)
	brush.scale=Vector3(.793,.28,.419)
	brush.rotation.y=.43
	brush.position+=Vector3(.091,.0,.874)

func update_leg() -> void:
	flames.visible=w.leg==house.ENTRY
	water.visible=w.leg==house.ENTRY
	bowl.visible=w.leg==house.ENTRY
	bowl.position=house.flowers.position+Vector3(.217,.0,.758)
	brush.visible=w.leg==house.ENTRY

func begin() -> void:
	clay.show()
	water.hide()
	immersed=false
	splashes=0
	w.view.has_shown=false

func grip(centre:Vector3,amount:float,angle:float) -> void:
	var person=a.lakshmana
	var pin:Vector3=p.hands.balance(person,centre,.166)
	var error:float=p.hands.carry(person,pin,.166,amount,.274)
	if amount>.999:carried=maxf(carried,error)
	clay.rotation.x=angle
	clay.position=pin-clay.transform.basis.y*.193
	person.bends.sample()

func carry() -> void:
	var hands:Vector3=p.family.bind_point(a.lakshmana,"spine_03",Vector3(.0,-.131,.338))
	grip(hands,1.,.0)

func fill(dt:float,f:float) -> void:
	var down:=smoothstep(.027,.313,f)*(1.-smoothstep(.608,.962,f))
	var reach:=smoothstep(.219,.416,f)*(1.-smoothstep(.563,.756,f))
	var floor_at:=SHORE+Vector3(.0,-.683,.579)
	house.pose_at("lakshmana",floor_at,.0,dt,SHORE+Vector3(.0,.0,1.41))
	house.pose_at("sita",SHORE+Vector3(1.432,.0,-.52),-.906,dt,clay.position,"promise/Study","warm")
	house.pose_at("rama",SHORE+Vector3(-4.142,-.83,2.541),.768,dt,a.lakshmana.position,"promise/Salute")
	p.family.body(a.lakshmana).lower(down,.886,true,false,.042*down)
	var hands:Vector3=p.family.bind_point(a.lakshmana,"spine_03",Vector3(.0,-.187,.352))
	var level:Vector3=SHORE+Vector3(.0,-.288,1.189)
	grip(hands.lerp(level,reach),1.,1.993*reach)
	var mouth:=clay.to_global(Vector3(.0,.383,.0))
	waterline=minf(mouth.y,waterline)
	if mouth.y<-.18 and not immersed:
		w.foley.play("eddy",-23.)
		immersed=true
	if immersed and splashes<3 and f>.315+float(splashes)*.16:
		p.ripples.splash(mouth,Vector3.BACK*.141,.269,6)
		splashes+=1
	w.district.water.set_shader_parameter("rings",Vector4(mouth.x,mouth.z,reach,1.))
	water.visible=immersed and reach<.36
	if f<.22:
		var at:=floor_at+Vector3.UP*.884
		house.frame(1,at+Vector3(-2.939,.622,3.638),at,30.,dt)
	elif f<.651:
		var at:=clay.position+Vector3.UP*.19
		house.frame(2,at+Vector3(-1.114,.607,1.124),at,34.,dt)
	else:
		var at:=floor_at+Vector3.UP*(.753+.492*smoothstep(.642,.978,f))
		house.frame(3,at+Vector3(1.161,.388,2.365),at,32.,dt)

func filled() -> void:
	w.district.water.set_shader_parameter("rings",Vector4.ZERO)
	w.chosen.hearth="water"
	water.show()

func stage(scene:String,point:Vector3) -> Vector3:
	match scene:
		"sage":return Vector3(-4.,.0,21.619)
		"threshold":return house.HOUSE+Vector3(.0,.0,4.264)
		"atwater":return SHORE+Vector3(.0,.0,-1.941)
		"spoor":return Vector3(32.,.0,13.)
		"hearth":
			flames.show()
			p.ridge.family.show()
			clay.position=house.flowers.position+Vector3(1.143,.0,.234)
			clay.rotation=Vector3.ZERO
			water.show()
			clay.show()
			return house.flowers.position
		"house":return house.HOUSE+Vector3(.0,.0,3.014)
	return point

func prayer(line:int,f:float) -> void:
	var centre:Vector3=house.flowers.position
	var ease:=smoothstep(.294,.864,f) if line==0 else 1.
	var joined:=smoothstep(.0,.334,f) if line==1 else .0
	a.rama.position=centre+Vector3(.0,.0,1.022)
	a.rama.rotation.y=PI
	a.lakshmana.position=centre+Vector3(-1.124,.0,.487)
	a.lakshmana.rotation.y=1.882
	a.sita.position=centre+Vector3(1.376,.0,.763)
	a.sita.rotation.y=-2.276
	for id in house.TRIO:
		var person=a[id]
		p.family.body(person).lower(1.,.222+.286*joined,true,false)
		if person.sari:person.sari.tick(.0)
		p.family.namaste(person,joined if id!="sita" else 1.,.011)
		person.bends.sample()
		w.view.sync_shadow(id)
	var b:=centre+Vector3(-.261,.0,.768)
	var hands:Vector3=p.family.bind_point(a.lakshmana,"spine_03",Vector3(.0,-.193,.291))
	var next:=hands.lerp(b+Vector3.UP*.042,ease)
	if ease<1.:
		var point:Vector3=p.hands.balance(a.lakshmana,next,.101)
		p.hands.carry(a.lakshmana,point,.101,1.-smoothstep(.63,.983,ease),.241)
		next=point.lerp(next,smoothstep(.73,1.,ease))
		a.lakshmana.bends.sample()
	bowl.position=next-Vector3.UP*.042

const START:={"rama":Vector3(-1.261,.0,2.761),"sita":Vector3(1.776,.0,2.726),"lakshmana":Vector3(.156,.0,4.819)}
const HEAD:={"rama":.676,"sita":-.835,"lakshmana":-2.698}
const WALK:={"rama":Vector2(.125,.542),"sita":Vector2(.309,.804),"lakshmana":Vector2(.534,.999)}
const END:={"rama":Vector3(-1.438,.0,-.728),"sita":Vector3(1.513,.0,-.442),"lakshmana":Vector3(.03,.0,.68)}

func sight(id:String,line:int,f:float,default:Vector3) -> Vector3:
	if line==1 and f>.14:return house.HOUSE+house.WINDOW+Vector3(.0,.145,-.56)
	if line==2 and f>WALK[id].x:return house.HOUSE+Vector3(.0,1.252,.327)
	return default

func motion(id:String,line:int,f:float,original:String) -> String:
	if line==2:
		var section:Vector2=WALK[id]
		if section.x<f and f<section.y:return a[id].pace_clip
		if f>=section.y:return a[id].rest_clip
	return original

func entrance(line:int,f:float) -> void:
	for id:String in house.TRIO:
		var person=a[id]
		var place:Vector3=START[id]
		var facing:float=HEAD[id]
		if id=="sita" and line>=1:
			var swivel:=smoothstep(.103,.481,f) if line==1 else 1.
			facing=lerp_angle(facing,-PI,swivel)
			p.family.body(person).bow(.125*swivel*(1.-smoothstep(.0,.234,f) if line==2 else 1.))
		if line==2:
			var span:Vector2=WALK[id]
			var t:=clampf((f-span.x)/(span.y-span.x),.0,1.)
			var next:=Vector3(.0,.0,2.413)
			var inside:=Vector3(.0,.0,1.397)
			var settle:Vector3=END[id]
			var v1:=place.distance_to(next)
			var v2:=next.distance_to(inside)
			var v3:=inside.distance_to(settle)
			var d:=t*(v1+v2+v3)
			var yaw:=atan2(-place.x,next.z-place.z)
			facing=lerp_angle(facing,yaw,smoothstep(span.x-.067,span.x+.028,f))
			facing=lerp_angle(facing,PI,smoothstep(v1-.463,v1+.293,d))
			facing=lerp_angle(facing,atan2(settle.x,settle.z-inside.z),smoothstep(v1+v2-.34,v1+v2+.401,d))
			if id!="lakshmana":facing=lerp_angle(facing,-.684 if id=="sita" else .57,smoothstep(span.y-.041,span.y+.139,f))
			if d<v1:place=place.lerp(next,d/v1)
			elif d<v1+v2:place=next.lerp(inside,(d-v1)/v2)
			else:place=inside.lerp(settle,clampf((d-v1-v2)/v3,.0,1.))
		person.position=house.HOUSE+place
		person.rotation.y=facing
		w.view.sync_shadow(id)
	if line==2 and f>.958:entered=true

func pose(scene:String,line:int,f:float) -> void:
	if scene=="house":entrance(line,f)
	if scene=="sage" and line in [1,2]:
		var salutation:=sin(PI*smoothstep(.0,.986,f))
		for id in house.TRIO if line==1 else ["valmiki"]:
			var person=a[id]
			p.family.body(person).bow(.316*salutation)
			p.family.namaste(person,salutation,.063)
	if scene=="spoor":
		a.lakshmana.rotation.y=lerp_angle(2.416,PI,smoothstep(.219,.83,f))
		p.family.body(a.lakshmana).lower(1.-smoothstep(.39,.887,f),.471,false,false)
	if scene=="hearth":prayer(line,f)

func lens(scene:String,line:int,f:float) -> Array:
	match scene:
		"sage":
			if line==0:
				var at:=Vector3(-4.,1.373,20.737)
				return [at+Vector3(.694,1.313,7.424-1.693*f),at,32.,1]
		"threshold":
			if line==0:
				var at:Vector3=house.HOUSE+Vector3(.0,1.676,1.821)
				return [at+Vector3(4.69-.86*f,1.341,8.144),at,31.,2]
		"spoor":
			var at:Vector3=a.lakshmana.eye_position()-Vector3.UP*.118
			return [at+Vector3(1.389,.173,-1.83),at,31.,3]
		"hearth":
			var at:Vector3=house.flowers.position+Vector3(.0,.677,.572)
			return [at+Vector3(-2.111+.576*f,.732,-2.557),at,35.,4]
		"house":
			if line==0:
				var at:Vector3=house.HOUSE+Vector3(.0,1.27,3.32)
				return [at+Vector3(3.546-.672*f,.376,4.121),at,31.,5]
			if line==1:
				var at:Vector3=house.HOUSE+house.WINDOW
				return [at+Vector3(-.116,.162,-1.324),at+Vector3(.0,.059,.0),34.,6]
			if f<.58:
				var at:Vector3=house.HOUSE+Vector3(.0,1.259,2.383)
				return [at+Vector3(-1.814,.263,4.818-.961*f),at,32.,7]
			var at:Vector3=house.HOUSE+Vector3(.0,1.291,.576)
			return [house.HOUSE+Vector3(-.448,1.104,-1.684),at,47.,8]
	return []

func leave(_scene:String) -> void:
	pass
