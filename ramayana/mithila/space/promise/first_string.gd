extends RefCounted

# A rest pose on the live travelling rig. Walking and looking never wait
# for a scheduled shot, including on the first frame out of the loader.
const END:=6.35
const REED=preload("res://scripts/arrow.gd")
const SPAN:=.079
var hands:=preload("res://mithila/space/kosala/grip.gd").new()
var family:=preload("res://mithila/space/kosala/family.gd").new()
var active:=false
var age:=.0
var reed:Node3D
var binding:MeshInstance3D
var tail:MeshInstance3D
var felt:=Vector3.ZERO
var pad:=Vector3.ZERO
var caught:=Vector3.ZERO
var thread_gap:=.0
var catch_gap:=.0
var shaft_gap:=.0
var tightened:=false
var saved:=false

# Thread wound in alternating dyed bands. Both the new serving and the
# unravelling end live in the frame of the actual bowstring.
func thread(fray:bool) -> MeshInstance3D:
	var skin:=SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps:=42 if fray else 156
	var rings:=5
	var prev:=PackedVector3Array()
	var centre:=Vector3.ZERO
	for i in steps+1:
		var f:=float(i)/steps
		var a:=f*TAU*13.
		var here:=Vector3(cos(a)*.0055,(f-.5)*SPAN,sin(a)*.0055)
		if fray:here=Vector3(.006+.071*f,-SPAN*.5-.097*f*f,-.018*sin(4.7*f))
		var axis:=(here-centre).normalized() if i>0 else (Vector3.RIGHT if fray else Vector3.BACK)
		var normal:=axis.cross(Vector3.UP).normalized()
		var ring:=PackedVector3Array()
		for j in rings:
			ring.append(here+normal.rotated(axis,TAU*j/rings)*(.0022 if fray else .0033))
		if i>0:
			var colour:=Color("b03b24") if fray or i<24 or i>132 or (i>=61 and i<85) else Color("edbb54")
			for j in rings:
				var k:=(j+1)%rings
				for v in [prev[j],prev[k],ring[k],prev[j],ring[k],ring[j]]:
					skin.set_color(colour)
					skin.add_vertex(v)
		prev=ring
		centre=here
	skin.generate_normals()
	var piece:=MeshInstance3D.new()
	piece.mesh=skin.commit()
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return piece

func build(w) -> void:
	if w.leg!=0 or w.checkpoint_pos!=Vector2(.0,78.):return
	active=true
	reed=REED.new()
	w.district.root.add_child(reed)
	reed.get_child(0).material_override=w.archery.shaft_ink
	reed.hide()
	binding=thread(false)
	tail=thread(true)
	for part in [binding,tail]:
		part.material_override=w.archery.shaft_ink
		w.archery.bow.add_child(part)

func restore() -> void:
	if not active:return
	hands.restore()
	family.restore()

func leave(w) -> void:
	if not active:return
	restore()
	active=false
	reed.hide()
	tail.hide()
	w.archery.bow.last_palm=Vector3.INF
	w.brother_bow.last_palm=Vector3.INF
	if w.phase=="approach":w.battle.warning_story()

func step(w,dt:float,raw:Vector2) -> void:
	if not active:return
	restore()
	age+=dt
	if age>=END or raw.length()>.04 or not w.steer_to.is_empty() or w.view.manual_camera or w.phase!="approach":
		leave(w)

func tip(rig:Skeleton3D) -> Vector3:
	return rig.get_bone_global_pose(rig.find_bone("thumb_03_r"))*(Vector3.UP*.0225)

func press_thumb(hero,body,point:Vector3,amount:float) -> Vector3:
	var rig:Skeleton3D=hero.rig
	var goal:=rig.to_local(point)
	for name:String in ["thumb_01_r","thumb_02_r","thumb_03_r"]:
		var joint:=rig.get_bone_global_pose(rig.find_bone(name))
		var turn:=Quaternion((tip(rig)-joint.origin).normalized(),(goal-joint.origin).normalized())
		body.rotation(name,Basis(turn)*joint.basis,amount*.94)
	return rig.to_global(tip(rig))

func test_thread(hero,body,point:Vector3,amount:float) -> void:
	pad=press_thumb(hero,body,point,amount)
	if amount>.999:
		tightened=true
		thread_gap=maxf(thread_gap,pad.distance_to(point))

func bind_bow(w) -> void:
	var hero=w.hero
	var body=family.body(hero)
	var bow=w.archery.bow
	var low:=1.-smoothstep(2.12,3.62,age)
	var let_go:=smoothstep(1.91,2.59,age)
	var settle:=smoothstep(3.02,4.69,age)
	body.lower(low,.216,false,false)
	body.bend("neck_01",low*.189)
	body.bend("Head",low*.224)
	var b:Basis=hero.global_basis.orthonormalized()
	var work:=Basis(Vector3.BACK,.645)*Basis(Vector3.RIGHT,-.19)
	var cant:=b*work.slerp(Basis(Vector3.RIGHT,-.81)*Basis(Vector3.UP,.14),settle)
	var palm:Vector3=hero.to_global(Vector3(.083+.114*(1.-low),.903+.338*(1.-low),.498))
	hands.touch(hero,true,palm,cant.y,b.z-.18*b.x,1.-settle,.93)
	var grip:Vector3=hero.rig.to_local(hero.palm(true))
	var tilt:Basis=hero.rig.global_basis.orthonormalized().transposed()*cant
	bow.pose(grip,grip,tilt,.0,.0,grip,-1.,Vector3.BACK)
	var scan:=.025*sin(age*5.)-.009+.025*smoothstep(.9,1.64,age)
	felt=bow.to_global(bow.nock)+cant.y*scan
	if let_go<1.:
		var sweep:=.027*(1.-smoothstep(.0,.54,age))+.071*let_go
		var point:=felt-b.x*(.02037+sweep)-b.z*.0081-b.y*.00824
		hands.touch(hero,false,point,-b.y+.16*b.x,b.x+.365*b.z,1.-let_go,.56-.31*let_go)
		test_thread(hero,body,felt-cant.x*.008,(1.-let_go)*smoothstep(.0,.55,age))
	w.archery.bow.last_palm=grip

func save_arrow(w) -> void:
	# A reed balanced over his shoulder starts to slide. Lakshmana's
	# hand checks it and feeds the point back into the quiver by feel.
	var brother=w.brother
	var reach:=smoothstep(2.26,2.94,age)*(1.-smoothstep(3.98,4.64,age))
	var flight:=clampf(age-2.762,.0,.277)
	var gather:=smoothstep(3.112,3.711,age)
	var tuck:=smoothstep(3.69,4.128,age)
	var axis:=Vector3(.224,-1.,-.174).normalized().lerp(Vector3(.56,-1.,.012).normalized(),gather).normalized()
	var move:=smoothstep(2.634,3.07,age)
	var rest:=Vector3(-.435,1.91,-.205)
	var low:=Vector3(-.463-.052*move,1.754-4.905*flight*flight,-.036+.096*move)
	var end:=low.lerp(rest+Vector3(-.043,.119,.0),gather).lerp(rest,tuck)
	var along:Vector3=brother.global_basis*axis
	var head:Vector3=brother.to_global(end)
	caught=head+along*.219
	if reach>.001:
		var err:float=hands.touch(brother,false,caught,-along,brother.global_basis.x+Vector3.FORWARD*.15,reach,.23+.673*smoothstep(2.856,3.053,age))
		if reach>.999:
			saved=true
			catch_gap=maxf(catch_gap,err)
	reed.visible=age>=2.26 and age<4.128
	if reed.visible:
		if age>=3.039 and tuck<.51:head=brother.palm(false)-along*.219
		reed.align_from(head,along)
		# Bring the thumb pad across the featherless part of the shaft.
		# Open it again as the quiver takes the weight.
		var push:=smoothstep(2.926,3.067,age)*(1.-smoothstep(3.739,3.979,age))
		if push>.001:
			var marker:Vector3=brother.rig.to_global(tip(brother.rig))
			var along_shaft:=clampf((marker-head).dot(along),.166,.236)
			var shaft:=head+along_shaft*along
			var contact:=shaft+shaft.direction_to(marker)*.0091
			var end_pad:=press_thumb(brother,family.body(brother),contact,push)
			if push>=.999:
				shaft_gap=maxf(shaft_gap,(end_pad-head).slide(along).length())

func serve(bow) -> void:
	if not binding:return
	if active:
		var fixed:=smoothstep(.04,1.25,age)
		binding.transform=Transform3D(bow.grip_wrap.basis.scaled_local(Vector3.ONE.lerp(Vector3(1.,.62,1.),1.-fixed)),bow.nock)
		tail.visible=fixed<.999
		if tail.visible:
			tail.transform=Transform3D(bow.grip_wrap.basis*Basis(Vector3.UP,4.61*fixed)*Basis.from_scale(Vector3.ONE*(1.-fixed)),bow.nock)
	else:
		# The repair goes with the bow. Keep it on the real bent string.
		var point:Vector3=bow.nock
		var axis:Vector3=(bow.wood[0].basis*Vector3.UP).normalized()
		if bow.arrow.visible:
			axis=(bow.cord[0].position-point).normalized()
			point+=axis*SPAN*.53
		binding.transform=Transform3D(Basis(Quaternion(Vector3.UP,axis)),point)

func pose(w) -> void:
	if not active:return
	if w.view.manual_camera:
		leave(w)
		return
	bind_bow(w)
	save_arrow(w)
	w.view.sync_shadow("lakshmana")
	var start:Vector3=w.hero.position
	var view=w.view
	var reduce:bool=w.director.profile.reduce_motion
	if age<2.26:
		var pull:=.0 if reduce else smoothstep(.0,2.26,age)
		var frame:Vector3=start+Vector3(-.083,.924,-.396)
		var camera:=frame+Vector3(.556,.472,.023)+Vector3(.098,.066,.041)*pull
		view.frame(camera,frame,30.4,.0,true)
	elif age<4.16:
		var follow:=.0 if reduce else smoothstep(2.47,3.14,age)*(1.-smoothstep(3.16,3.8,age))
		var mark:Vector3=w.brother.position+Vector3(.238,1.526-.109*follow,.007)
		view.frame(mark+Vector3(.803,.242,.922),mark,38.,.0,true)
	else:
		var arc:=1. if reduce else smoothstep(4.16,END,age)
		var eye:Vector3=start+Vector3(1.016,1.617,1.127)
		var focus:Vector3=start+Vector3(-.289,1.426,-1.283)
		view.frame(eye.lerp(view.camera_eye,arc),focus.lerp(view.focus_point,arc),lerpf(44.,view.camera.fov,arc),.0,true)
