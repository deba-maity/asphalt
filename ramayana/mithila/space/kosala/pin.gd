extends RefCounted
# Sita unfastens one lotus from her shoulder. The chain and earrings stay
# with her, as they do on the road. The right hand holds the loose setting
# when she offers Rama her left.
const METAL=preload("res://mithila/space/kosala/finery.gd")
var jewel:MeshInstance3D
var detached:=false
var touched:=false
var residual:=.0
var travel:=.0
var sound:=false

func build(p) -> void:
	var maker:=METAL.new()
	maker.make(p,"sita")
	var form:=METAL.FORM.new()
	form.oval(Vector3.ZERO,Vector3(.029,.032,.008),METAL.COPPER,10)
	for j in 9:
		var t:=TAU*j/9.
		var r:=Vector3(cos(t),sin(t),.0)
		var at:=r*.023+Vector3.BACK*.004
		form.oval(at,Vector3(.009,.009,.006),METAL.GOLD,6)
		form.oval(at+Vector3.BACK*.004,Vector3(.006,.006,.004),METAL.RUBY,6)
		form.oval(r*.032+Vector3.BACK*.006,Vector3.ONE*.0031,METAL.PEARL,5)
	for j in [-1.,.0,1.]:
		var first:=Vector3(.015*j,-.024,.001)
		var last:=first-Vector3.UP*(.018-.005*absf(j))
		form.rod(first,last,.0012,.0016,METAL.GOLD,5)
		form.oval(last,Vector3(.0037,.0051,.0037),METAL.PEARL,6)
	maker.oval(form,Vector3.BACK*.011,.014,METAL.JADE)
	jewel=form.finish(p.root)
	jewel.name="SitasLotusPin"
	jewel.material_override=maker.alloy
	maker.alloy.set_shader_parameter("finish",2.)

func pose(w,line:int) -> void:
	var p=w.props
	if not jewel:build(p)
	jewel.show()
	var t:float=.0 if line<3 else w.line_clock if line==3 else 5.6
	var reach:=smoothstep(.426,1.52,t)
	var take:=smoothstep(1.784,3.631,t)
	var free:=smoothstep(1.719,2.124,t)
	var arc:=sin(take*PI)
	var sitter=w.view.actors.sita
	var chest:Vector3=p.family.bind_point(sitter,"spine_03",Vector3.ZERO)
	var shoulder:Vector3=p.family.bind_point(sitter,"upperarm_l",Vector3.ZERO)
	var x:Vector3=sitter.global_basis.x.normalized()
	var z:Vector3=sitter.global_basis.z.normalized()
	var start:=shoulder.lerp(chest,.477)+z*.126+Vector3.UP*.067
	var down:Vector3=sitter.position-x*.127+z*.318+Vector3.UP*1.087
	var point:=start.lerp(down,take)+z*(.111*arc+.022*free)+Vector3.UP*.027*arc
	var straight:Vector3=(x*(.931-.677*take)+Vector3.UP*(.249-.226*take)+z*(.063+.779*take)).normalized()
	var across:Vector3=(-z*(.961-.548*take)+Vector3.UP*(.229+.711*take)).slide(straight).normalized()
	if reach>.0:
		var slot=p.hands.slot(sitter,false)
		var hand:Vector3=point-straight*.033+z*(.02-.037*free)
		var correct:Vector3=slot.correction(hand,across,straight)
		hand+=correct
		var miss:float=p.hands.touch(sitter,false,hand,across,straight,reach,.172+.499*free)
		if reach>.999:
			residual=maxf(residual,miss)
			touched=true
		# The solver's reach marker sits near the fingers. As the wrist
		# rolls over, seat the setting against the actual cupped palm.
		var wrist:Transform3D=slot.skeleton.global_transform*slot.skeleton.get_bone_global_pose(slot.palm)
		var seated:=smoothstep(.197,.769,take)
		var handle:=Vector3(-.013,.084,.0).lerp(Vector3(-.026,.044,.0),seated)
		point=point.lerp(wrist*handle,free)
		sitter.bends.sample()
		if sitter.sari:sitter.sari.sleeves()
		w.view.sync_shadow("sita")
	jewel.global_transform=Transform3D(sitter.global_basis.orthonormalized()*Basis(Vector3.RIGHT,-.068-1.215*take)*Basis(Vector3.BACK,.211*arc),point)
	travel=maxf(travel,point.distance_to(start))
	if free>.999:
		detached=true
		if not sound and line==3:w.foley.play("bangle",-23.)
		sound=true

func lens(w) -> Array:
	var sitter=w.view.actors.sita
	var eyes:Vector3=sitter.eye_position()
	var x:Vector3=sitter.global_basis.x.normalized()
	var z:Vector3=sitter.global_basis.z.normalized()
	var at:Vector3=eyes+x*.038-Vector3.UP*.251
	var drift:=smoothstep(.18,4.379,float(w.line_clock))
	return [at+x*(1.399-.095*drift)+z*(1.246-.103*drift)+Vector3.UP*.128,at,29.318,17]

func leave() -> void:
	if jewel:jewel.hide()
