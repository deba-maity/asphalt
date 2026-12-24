extends RefCounted
# Rama marks both ranks of seven lances, then cuts all fourteen out of
# the air. A sweep can be made with a stick, the movement keys or a drag.
const COURSE=preload("res://mithila/space/dandaka/watercourse.gd")
var axis:=1.
var planted:=false
var active:=false
var marked:=0
var position:=.0
var pointer:=-1
var aim:=.0
var dragging:=false
var elapsed:=-1.
var spears:Array[Transform3D]=[]
var clattered:=false

func remember(choices:Dictionary) -> void:
	axis=-signf(COURSE.flank(choices))
	if axis==.0:axis=1.
	planted=choices.has("dry_side")

func foot(index:int) -> Vector2:
	return Vector2(-2.723*axis,.0) if index==0 else Vector2(2.73*axis,.0)

func move_help(index:int) -> String:
	if index==0:
		return "Stand on the flat stones to your right." if axis<.0 else "Take the dry roots to your left."
	return "Cross left and answer both ranks." if axis<.0 else "Cross right and answer both ranks."

func sweep_help(w) -> String:
	var turn:="right" if axis>.0 else "left"
	if w.touch:return "Sweep "+turn+" over both ranks with the stick or a drag."
	return "Hold %s or drag %s across both ranks."%[w.key_label(KEY_D if axis>.0 else KEY_A),turn]

func reset() -> void:
	active=false
	marked=0
	position=.0
	pointer=-1
	aim=.0
	dragging=false
	elapsed=-1.
	spears.clear()
	clattered=false

func sight(w) -> void:
	active=true
	marked=1
	position=.0
	w.hero.stop()
	w.director.audio.effect("bow-creak",-14.,.77)

func lane(army,f:float) -> Vector3:
	var center:float=lerpf(-3.,3.,f)*army.spacing*axis
	var depth:float=army.stations[0].z
	return army.root.to_global(Vector3(center,1.822,depth))

func project(w,p:Vector3) -> Vector2:
	return w.view.camera.unproject_position(p)/Vector2(w.view.viewport.size)*w.size

func drag(w,army,point:Vector2) -> void:
	if not active or marked==7:return
	var west:=project(w,lane(army,.0))
	var east:=project(w,lane(army,1.))
	aim=clampf(inverse_lerp(west.x,east.x,point.x),.0,1.)
	dragging=true

func move(w,army,dt:float,stick:float) -> Vector3:
	if dragging:
		position=move_toward(position,aim,dt*1.33)
		if is_equal_approx(position,aim):dragging=false
	else:position=clampf(position+dt*stick*axis*(.586 if planted else .451),.0,1.)
	var previous:=marked
	marked=maxi(marked,1+mini(6,floori(position*6.+.362)))
	if marked>previous:
		w.director.audio.effect("stone-step",-24.+marked,1.16+marked*.087)
	return lane(army,position)

func draw(guide,w,army) -> void:
	for i in 7:
		var at:Vector3=army.root.to_global(army.stations[i]+Vector3.UP*2.159)
		var point:Vector2=guide.projected(at)
		var tinted:bool=(i if axis>.0 else 6-i)<marked
		guide.diamond(point,8.,guide.MINT if tinted else guide.GOLD,tinted)
	if marked<7:
		guide.arrow(Vector2(axis,.0),34.,Vector2(w.size.x*.5,w.size.y*.712),guide.GOLD)
	var position_x:float=w.size.x*.5
	var foot:=Vector2(position_x,w.size.y-56.)
	guide.strip(Rect2(foot-Vector2(177.,29.),Vector2(354.,54.)))
	guide.text_ink("%d  /  14     Lances marked"%(2*marked),foot+Vector2.DOWN*6.,19,guide.CREAM,343.,true)

func cut(arms) -> void:
	elapsed=.0
	active=false
	var cloud:MultiMesh=arms.volley.multimesh
	for j in cloud.instance_count:
		var lance:Transform3D=arms.army.throws.get_instance_transform(j)
		spears.append(lance)
	arms.volley.show()
	arms.w.director.audio.effect("loose",-5.,.628)
	arms.w.impact("shafts",-11.,1.45)

func split(arms,dt:float) -> void:
	elapsed+=dt
	var w=arms.w
	var army=arms.army
	var cloud:MultiMesh=arms.volley.multimesh
	var start:Vector3=w.hero.position-arms.base+Vector3.UP*1.43
	for j in cloud.instance_count:
		var lance:=spears[j]
		var t:=clampf((elapsed-.0081*float(j%7))/.471,.0,1.)
		var aim_point:Vector3=army.root.position+lance.origin
		var arrow:=start.lerp(aim_point,t)+Vector3.UP*sin(t*PI)*(.64+.132*(j%3))
		var vector:Vector3=aim_point-start+Vector3.UP*cos(t*PI)*2.13
		var turn:=Basis.looking_at(vector,Vector3.UP,true).scaled(Vector3(4.44,4.44,1.381))
		if t>=1.:
			arrow.y=-7.
			if not clattered:
				w.foley.play("timber",-7.)
				clattered=true
			var fall:=smoothstep(.47+.0081*float(j%7),1.04,elapsed)
			var slide:Vector3=Vector3(army.stations[j].x*.68,.075,3.87+2.63*cos(j*5.141))
			lance.origin=lance.origin.lerp(slide,fall)+Vector3.UP*sin(fall*PI)*(.48+.17*(j%5))
			lance.basis=Basis.from_euler(Vector3(PI*.5+TAU*(1.-fall),j*1.483,.0))
			army.throws.set_instance_transform(j,lance)
		cloud.set_instance_transform(j,Transform3D(turn,arrow))
	if elapsed>=1.07:
		arms.volley.hide()
		elapsed=-1.
