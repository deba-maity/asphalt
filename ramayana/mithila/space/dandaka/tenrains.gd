extends RefCounted
# A low cane roof at Sutikshna's door. The storm carries on beyond the
# eaves, with the sound of rain and the family seated out of its reach.
const SHAPE=preload("res://mithila/space/dandaka/carving.gd")
const ROOF:=Vector3(-18.,.0,-63.636)
const FRAME:=Color("74391f")
const BAMBOO:=Color("b57a3d")
const LIT:=Color("d8ad76")
const MAT:=Color("84562f")
const LEAF:=Color("7b772f")
const SEATS:=["sita","rama","lakshmana"]
var w
var set_piece:Node3D
var droplets:MultiMeshInstance3D
var glow:MeshInstance3D
var saved:=[]
var visible_rain:=true
var screen:ShaderMaterial

func build(g,mesh_name:String) -> void:
	var item:MeshInstance3D=g.finish(set_piece)
	var surface:=ShaderMaterial.new()
	surface.shader=preload("res://mithila/space/dandaka/emboss.gdshader")
	surface.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	surface.set_shader_parameter("dusk",.43)
	item.material_override=surface
	item.name=mesh_name

func porch() -> void:
	var g:=SHAPE.new()
	for s:float in [-1.,1.]:
		var foot:=Vector3(2.13*s,.0,1.342)
		var top:=foot+Vector3.UP*2.288
		g.rod(foot,top,.079,.067,FRAME,11)
		g.rod(top+Vector3.FORWARD*2.884+Vector3.UP*.33,top+Vector3.BACK*.292,.042,.044,BAMBOO,8)
		g.rod(top-Vector3.UP*.592,top-Vector3.RIGHT*s*.627,.041,.039,FRAME,7)
		for j in 6:
			var p:=top-Vector3.UP*(.068+.021*j)
			g.rod(p,p+Vector3.UP*.031,.083,.083,LIT if j%2 else BAMBOO,8)
		var seat:=Vector3(s*.893,.408,.0)
		for k:float in [-1.,1.]:
			var edge:=seat+Vector3.BACK*k*.184
			g.rod(edge,edge-Vector3.UP*.429,.037,.051,FRAME,10)
		g.rod(seat+Vector3.FORWARD*.314,seat+Vector3.BACK*.297,.028,.026,BAMBOO,8)
	for side:float in [-1.,1.]:
		var k:=side*.214
		g.rod(Vector3(-1.116,.393,k),Vector3(1.116,.393,k),.041,.039,FRAME,9)
	for j in 13:
		var z:=(j-6)*.042
		g.rod(Vector3(-1.143,.443,z),Vector3(1.143,.443,z),.024,.025,BAMBOO if j%2 else MAT,7)
	for j in 4:
		var z:=-1.243+j*.871
		var y:=2.282+.127*(1.387-z)
		g.rod(Vector3(-2.481,y,z),Vector3(2.481,y,z),.044,.052,FRAME,8)
	for j in 72:
		var x:=-2.54+j*.071
		var a:=Vector3(x,2.669,-1.342)
		var b:=Vector3(x+.037*sin(j*5.28),2.196+.034*cos(4.57*j),1.826+.311*sin(j*7.36))
		var c:=a.lerp(b,.68)+Vector3.UP*.077
		var side:=Vector3.RIGHT*.064
		var mid:=LEAF if j%3==0 else MAT
		g.section(a-side,a+side,c+side,c-side,mid,LEAF)
		g.section(c-side,c+side,b+side*.421,b-side*.421,LEAF,MAT)
		g.rod(a,c,.008,.008,BAMBOO,4)
		g.rod(c,b,.008,.002,LIT,4)
	build(g,"CaneAwning")

func lamp() -> void:
	var g:=SHAPE.new()
	var foot:=Vector3(-1.682,.043,.723)
	var flame:=foot+Vector3.UP*.596
	g.rod(foot,foot+Vector3.UP*.082,.142,.031,BAMBOO,15)
	g.rod(foot+Vector3.UP*.073,flame,.019,.031,FRAME,13)
	g.rod(flame-Vector3.UP*.071,flame,.063,.167,BAMBOO,17)
	g.oval(flame+Vector3.UP*.067,Vector3(.022,.079,.021),Color("fff2bf"),8,-.119)
	build(g,"ShelteredLamp")
	glow=MeshInstance3D.new()
	set_piece.add_child(glow)
	glow.position=flame+Vector3.UP*.064
	var face:=QuadMesh.new()
	face.size=Vector2(1.367,1.541)
	glow.mesh=face
	glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light:=ShaderMaterial.new()
	light.shader=preload("res://mithila/space/kosala/wick.gdshader")
	light.set_shader_parameter("strength",2.731)
	glow.material_override=light

func rain() -> void:
	droplets=MultiMeshInstance3D.new()
	set_piece.add_child(droplets)
	droplets.custom_aabb=AABB(Vector3(-4.,-.13,-4.),Vector3(8.,3.27,9.))
	droplets.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=QuadMesh.new()
	mm.instance_count=139
	for j in mm.instance_count:
		mm.set_instance_transform(j,Transform3D.IDENTITY)
		mm.set_instance_custom_data(j,Color(fposmod(j*.397586,1.),fposmod(j*.22738,1.),fposmod(j*.16756,1.),fposmod(j*.619314,1.)))
	screen=ShaderMaterial.new()
	screen.shader=preload("res://mithila/space/dandaka/drip.gdshader")
	droplets.multimesh=mm
	droplets.material_override=screen

func start(walk,_key:String,_center:Vector3) -> void:
	w=walk
	set_piece=w.props.bundle(w.props.root,ROOF)
	porch()
	lamp()
	rain()
	visible_rain=w.props.shower.shower.visible
	w.props.shower.shower.hide()
	for carried in w.props.armoury.carried:
		saved.append(carried.visible)
		carried.hide()
	w.director.audio.effect("promise-fire",-24.,1.283)
	pose(.0)

func pose(f:float) -> void:
	screen.set_shader_parameter("age",float(w.acting_clock))
	var teacher=w.view.actors.bharadvaja
	teacher.position=ROOF+Vector3(1.569,.0,.776)
	teacher.rotation.y=-1.888
	for j in 3:
		var actor=w.view.actors[SEATS[j]]
		actor.position=ROOF+Vector3((j-1)*.763,.0,-.026)
		actor.rotation.y=.376 if j==0 else -.481+.679*smoothstep(.246,.817,f) if j==1 and w.line==1 else -.334 if j==1 else -.611
		if w.line==2:actor.rotation.y=.919 if j!=2 else 1.127
		w.props.family.body(actor).lower(1.,.061+.024*j,false,true,.026)
		w.view.sync_shadow(SEATS[j])
	w.view.sync_shadow("bharadvaja")

func lens(i:int,f:float) -> Array:
	if i==0:
		var aim:=ROOF+Vector3(-.449,1.051,.0)
		var eye:=aim+Vector3(.614-f*.614,.371-f*.267,3.861-1.449*f)
		return [eye,aim,34.,false]
	if i==1:
		var aim:=ROOF+Vector3(-.174,1.142,.0)
		return [aim+Vector3(-1.074+.728*f,.016,1.673),aim,32.,false]
	var aim:=ROOF+Vector3(.979,1.302,.441)
	return [aim+Vector3(-1.881+.647*f,.146,2.37),aim,37.,false]

func leave() -> void:
	w.props.shower.shower.visible=visible_rain
	for j in saved.size():w.props.armoury.carried[j].visible=saved[j]
	w.props.hands.restore()
	w.props.family.restore()
	set_piece.hide()
	set_piece.queue_free()
