extends RefCounted
# The southern gate is the same arch that stands behind Rama after the
# opening. The lamps, awnings and floral ropes stay there during play.
const DECK:=Vector3(.0,6.887,78.)
const ROOF:=Vector3(10.677,7.56,64.69)
const RAIL:=1.018
const STONE:=[Vector3(-.641,.0,-1.182),Vector3(.548,.0,-1.097),Vector3(-1.883,.0,-.34),Vector3(9.695,.063,-13.628),Vector3(10.827,.063,-13.615)]
var w
var p:
	get:return w.props
var a:Dictionary:
	get:return w.view.actors
var deck:Node3D
var silk:ShaderMaterial
var rail_error:=.0
var pointed:=false
var looked:=false
var finished:=false

func build(journey) -> void:
	w=journey
	deck=p.bundle(p.root,DECK)
	p.part("gate_gallery",deck,Vector3.ZERO,.0,false)
	var cloth:MeshInstance3D=p.part("gate_drapes",deck,Vector3.ZERO,.0,false)
	silk=p.material.duplicate()
	silk.set_shader_parameter("curtains",true)
	cloth.material_override=silk
	for side in [-1.,1.]:
		for z in [-1.352,2.169]:
			p.part("court_pillar",deck,Vector3(4.298*side,.0,z),.0,false)
		p.part("court_pillar",deck,Vector3(1.427*side,.0,2.192),.0,false)
		p.part("courtyard_lamp",deck,Vector3(2.493*side,.0,1.329),.0,false)
		p.part("flower_bowl",deck,Vector3(3.334*side,.0,-.618),.0,false)
		p.part("stone_screen",deck,Vector3(4.861*side,.0,.547),-side*PI*.5,false)
		if w.area=="ayodhya":
			for y in [6.823,6.127]:
				var front=p.part("roof_flowers",p.root,Vector3(11.*side,y,65.392),.0,false)
				front.scale.x=.869
				var west=p.part("roof_flowers",p.root,Vector3(7.179*side,y,60.),side*PI*.5,false)
				west.scale.x=1.215
			p.part("flower_bowl",p.root,Vector3(11.736*side,6.941,64.722),.0,false)

	if w.area=="ayodhya":potters_roof()

func potters_roof() -> void:
	# The upper strings cross between the roof pillars. The lower swags
	# can also be seen from the gallery, behind the women as they turn.
	var upper:MeshInstance3D=p.part("roof_flowers",p.root,Vector3(10.587,9.106,64.173),.0,false)
	upper.scale=Vector3(.554,.491,.823)
	var low:MeshInstance3D=p.part("roof_flowers",p.root,Vector3(10.587,7.72,63.591),.0,false)
	low.scale=Vector3(.628,.456,.801)
	var frame=preload("res://mithila/space/dandaka/carving.gd").new()
	var dark:=Color("693726")
	var edge:=Color("af6733")
	for level:float in [7.721,9.136]:
		var z:=63.517 if level<8. else 64.1
		frame.rod(Vector3(7.69,level,z),Vector3(13.49,level,z),.052,.056,dark)
		for i in 4:
			var x:=7.792+1.865*i
			var top:=Vector3(x,level,z)
			if level<8.:frame.rod(Vector3(x,6.916,z),top,.064,.049,dark)
			frame.oval(top,Vector3(.084,.098,.085),edge,8)
	frame.finish(p.root)
	for column:float in [8.823,9.247,10.234,11.279,12.211]:
		var angle:=.144*sin(column*74.26)
		var bowl:MeshInstance3D=p.part("flower_bowl",p.root,Vector3(column,6.944,63.644+angle),angle,false)
		bowl.scale=Vector3.ONE*(.617+angle)
	var plane:=PlaneMesh.new()
	plane.size=Vector2.ONE
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://mithila/space/kosala/groundshade.gdshader")
	ink.set_shader_parameter("strength",.68)
	var marks:=MultiMesh.new()
	marks.transform_format=MultiMesh.TRANSFORM_3D
	marks.mesh=plane
	marks.instance_count=4
	for i in 4:
		var spot:Vector3=[STONE[3],STONE[4],Vector3(11.736,.063,-13.278),Vector3(10.587,.063,-14.356)][i]
		var sizes:=Vector3(5.,1.,1.957) if i==3 else Vector3(1.074,1.,.762)
		marks.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(sizes),spot+Vector3.UP*.016))
	var shade:=MultiMeshInstance3D.new()
	shade.multimesh=marks
	shade.material_override=ink
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deck.add_child(shade)

func sight(id:String,line:int,f:float) -> Vector3:
	if id=="potter":return a.dipika.eye_position() if line==0 else DECK+Vector3.UP*1.453
	if id=="dipika":return ROOF if line==0 else DECK+Vector3.UP*1.665
	var fore:=ROOF if line!=2 else Vector3(-10.817,6.42,64.241)
	var faces:=line==3 or (line==2 and (id=="sita" or f>.574))
	if id=="lakshmana":return a.rama.eye_position() if faces else fore
	if line<3 and not faces:return fore
	return a.sita.eye_position() if id=="rama" else a.rama.eye_position()

func rest(who,left:bool,x:float,t:float) -> void:
	if t<.001:return
	var at:=DECK+Vector3(x,RAIL,-1.497)
	var axis:=Vector3(.032,-.066,-1.)
	var miss:float=p.hands.touch(who,left,at,Vector3.DOWN,axis,t,.318)
	if t>.999:rail_error=maxf(rail_error,miss)

# The rail hand keeps its contact. Let the other palm follow its forearm
# and distribute the turn toward the rooftops through the elbow.
func open_hand(sita,left:bool,amount:float)->void:
	if amount<.001:return
	var rig:Skeleton3D=sita.rig
	var suffix:="_l" if left else "_r"
	var wrist:=rig.find_bone("hand"+suffix)
	var fore:=rig.get_bone_global_pose(rig.find_bone("lowerarm"+suffix))
	var palm:=rig.get_bone_global_pose(wrist)
	var along:=fore.origin.direction_to(palm.origin)
	var axis:=palm.basis.y.normalized()
	var turn:=Quaternion(axis,along)
	var align:=Quaternion.IDENTITY.slerp(turn,.81*amount)
	var parent:=fore.basis.get_rotation_quaternion()
	var base:=rig.get_bone_pose_rotation(wrist)
	rig.set_bone_pose_rotation(wrist,(parent.inverse()*align*parent*base).normalized())

# Hold the elbow on its path while sharing the upper-arm twist with
# the forearm. An unchanged forearm frame also preserves the wrist pose.
func ease_sleeve(sita)->void:
	var rig:Skeleton3D=sita.rig
	var upper:=rig.find_bone("upperarm_r")
	var fore:=rig.find_bone("lowerarm_r")
	var parent:=rig.get_bone_parent(upper)
	var arm:=rig.get_bone_global_pose(upper)
	var elbow:=rig.get_bone_global_pose(fore)
	var axis:=arm.origin.direction_to(elbow.origin)
	var outer:=rig.get_bone_global_pose(parent).basis.get_rotation_quaternion()
	var spine:=rig.find_bone("spine_03")
	var trunk:=rig.get_bone_global_pose(spine).basis*rig.get_bone_global_rest(spine).basis.inverse()
	var neutral:=(trunk*rig.get_bone_global_rest(upper).basis).orthonormalized()
	var reference:=neutral*(arm.basis.inverse()*axis).normalized()
	var untwisted:=Quaternion(reference.normalized(),axis)*neutral.get_rotation_quaternion()
	var frame:=arm.basis.get_rotation_quaternion().slerp(untwisted,.67)
	rig.set_bone_pose_rotation(upper,(outer.inverse()*frame).normalized())
	rig.set_bone_pose_rotation(fore,(frame.inverse()*elbow.basis.get_rotation_quaternion()).normalized())

func pose(line:int,f:float) -> void:
	var rama=a.rama
	var sita=a.sita
	var brother=a.lakshmana
	var point:=smoothstep(.03,.327,f)*(1.-smoothstep(.63,.957,f)) if line==1 else .0
	var turn:=smoothstep(.122,.93,f) if line==2 else 1. if line==3 else .0
	var listen:=smoothstep(.0,.612,f) if line==2 else 1. if line==3 else .0
	var lean:=sin(PI*smoothstep(.084,.864,f)) if line==3 else .0
	for j in STONE.size():
		var id:String=["rama","sita","lakshmana","dipika","potter"][j]
		a[id].position=DECK+STONE[j]
	rama.rotation.y=lerp_angle(3.039,1.852,turn)
	sita.rotation.y=lerp_angle(2.782,-1.928,listen)
	a.potter.rotation.y=-.482
	a.dipika.rotation.y=.214
	var greeting:=smoothstep(.037,.683,f) if line==1 else 1. if line>1 else .0
	p.family.body(a.potter).bow(.143+.253*greeting)
	p.family.namaste(a.potter,greeting,.0)
	p.family.body(a.dipika).bow(.444-.33*greeting)
	p.family.namaste(a.dipika,greeting,.0)
	for id in ["potter","dipika"]:
		a[id].bends.sample()
		if a[id].sari:a[id].sari.tick(.0)
		w.view.sync_shadow(id)
	brother.rotation.y=lerp_angle(2.589,2.112,listen)
	p.family.body(sita).bow(.14*(1.-listen)+.116*lean)
	p.family.body(rama).bow(.186*(1.-turn))
	var ease:=1.-smoothstep(.113,.649,turn)
	rest(rama,true,-.956,ease)
	rest(rama,false,-.392,ease)
	rest(sita,true,.281,1.-listen)
	if line==1:
		var shoulder:Vector3=p.family.bind_point(sita,"upperarm_r",Vector3.ZERO)
		var hand:=shoulder+(ROOF-shoulder).normalized()*.474-Vector3.UP*.061
		p.hands.touch(sita,false,hand,Vector3(-.26,1.,-.12),Vector3(.642,.113,-.81),point,.183)
		if point>.52:pointed=true
	if line==2:
		var hand:Vector3=p.family.bind_point(rama,"upperarm_l",Vector3.ZERO)
		var up:=sin(PI*smoothstep(.083,.791,f))
		p.hands.touch(rama,true,hand+Vector3(-.071,.105,-.472),Vector3.UP,Vector3(-.584,.226,-.974),up,.176)
	if line==3:
		var end:Vector3=p.family.bind_point(sita,"upperarm_l",Vector3.ZERO)
		p.hands.touch(sita,true,end+Vector3(-.379,-.035,-.196),Vector3.UP,Vector3.LEFT,lean,.21)
	ease_sleeve(sita)
	open_hand(sita,false,1.)
	open_hand(sita,true,listen)
	for id in ["sita","rama","lakshmana"]:
		a[id].bends.sample()
		w.view.sync_shadow(id)
	if sita.sari:sita.sari.tick(.0)
	if line==0:w.district.grade.set_shader_parameter("gold",.416+.126*sin(f*PI))
	if line==3 and f>.781:
		w.district.grade.set_shader_parameter("cut",smoothstep(.821,1.,f))
		finished=true

func leave() -> void:
	w.district.grade.set_shader_parameter("gold",.0)
	w.district.grade.set_shader_parameter("cut",.0)

func lens(line:int,f:float) -> Array:
	var king:Vector3=a.rama.eye_position()
	var queen:Vector3=a.sita.eye_position()
	var mid:=king.lerp(queen,.54)-Vector3.UP*.169
	if line==0:
		if f<.629:
			var glide:=smoothstep(.0,.772,f)
			var eye:=DECK+Vector3(.936-1.171*glide,3.017-.663*glide,1.33-.674*glide)
			var at:=DECK+Vector3(.0,1.327+.193*glide,-2.166)
			return [eye,at,43.5,1]
		var closeness:=smoothstep(.489,1.1,f)
		return [mid+Vector3(1.731-.641*closeness,.142,-5.896+1.073*closeness),mid,30.,2]
	if line==1:
		if f<.264:
			var at:=queen+Vector3(.142,-.144,.0)
			return [at+Vector3(-.128+.374*f,.124,-1.876),at,29.,3]
		looked=true
		var eye:=DECK+Vector3(-.309,1.806,.871)
		if f<.741:return [eye,ROOF-Vector3.UP*.591,26.,4]
		var at:=ROOF+Vector3(-.394,.216,.074)
		return [at+Vector3(-2.152+.236*f,.523,4.773),at,27.,11]
	if line==2:
		var at:=king+Vector3(.127,-.151,.0)
		return [at+Vector3(.955+.472*f,.138-.064*f,-1.948+.131*f),at,27.,5]
	if f<.61:
		var at:=queen+Vector3(-.11,-.099,.0)
		return [at+Vector3(-1.267,.142,-1.39+.277*f),at,30.,6]
	return [mid+Vector3(.294+.32*f,.082,-3.897+.301*f),mid,29.,7]
