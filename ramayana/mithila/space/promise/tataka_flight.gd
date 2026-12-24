extends RefCounted
# A launched stone commits to one point. Both missiles occupy the same
# clock and are traced over the swept segment, including on a slow frame.
const ARROW=preload("res://scripts/arrow.gd")
const TIME:=.70
const SPEED:=43.
const RADIUS:=.36
var w
var marks
var stone:MeshInstance3D
var arrow:Node3D
var origin:=Vector3.ZERO
var impact:=Vector3.ZERO
var previous:=Vector3.ZERO
var elapsed:=-1.
var cover_at:=INF
var from:=Vector3.ZERO
var to:=Vector3.ZERO
var lifetime:=-1.
var age:=.0
var purpose:=""
var nocked_at:=-3.
var charged:=false

func build(walk) -> void:
	w=walk
	stone=w.district.object("Rock",Vector3.ZERO)
	stone.scale=Vector3(.46,.47,.351)
	stone.hide()
	arrow=ARROW.new()
	w.district.root.add_child(arrow)
	arrow.get_child(0).material_override=w.archery.shaft_ink
	arrow.hide()
	if w.area=="tataka":
		marks=preload("res://mithila/space/promise/stone_marks.gd").new()
		marks.build(w,self)

func clear() -> void:
	nocked_at=-3.
	age=.0
	lifetime=-1.
	elapsed=-1.
	stone.hide()
	if marks:marks.shadow.hide()
	arrow.hide()

func stone_at(seconds:float) -> Vector3:
	# The physical centre of the mesh is offset from its ground pivot.
	var t:=clampf(seconds/TIME,.0,1.)
	return origin.lerp(impact,t)+Vector3.UP*(4.905*TIME*TIME*t*(1.-t))

func put_stone(center:Vector3) -> void:
	stone.show()
	if marks:marks.cast(center)
	stone.position=center-stone.basis*stone.get_aabb().get_center()

func launch(start:Vector3,end:Vector3) -> void:
	elapsed=.0
	origin=start
	impact=end
	previous=start
	cover_at=w.paths.reach_cover(origin,impact)*TIME
	put_stone(start)

func intercept(start:Vector3) -> float:
	# Find the earliest interception, including gravity on both arcs.
	if elapsed<.0:return -1.
	var hi:=TIME-elapsed
	if hi<=.0:return -1.
	var lo:=.0
	for i in 14:
		var t:float=(hi+lo)*.5
		var delta:=stone_at(elapsed+t)-start+Vector3.UP*(4.905*t*t)
		if delta.length()>SPEED*t:lo=t
		else:hi=t
	var gap:float=(stone_at(elapsed+hi)-start+Vector3.UP*(4.905*hi*hi)).length()-SPEED*hi
	return hi if gap<RADIUS and elapsed+hi<cover_at else -1.

func release(start:Vector3,destination:Vector3,kind:String,full:bool) -> void:
	age=.0
	from=start
	to=destination
	purpose=kind
	charged=full
	lifetime=maxf(.025,from.distance_to(to)/SPEED)
	if purpose=="stone":
		var meet:=intercept(start)
		if meet>0.:
			lifetime=meet
			to=stone_at(elapsed+meet)
		else:purpose="miss"
	if purpose=="charge":
		# A target running straight in meets the shaft before the old mark.
		lifetime=from.distance_to(to)/(SPEED+w.battle.rush_speed())
		var forward:Vector3=(w.hero.position-w.foe.position).normalized()
		to+=forward*(w.battle.rush_speed()*lifetime)
	var cover:float=w.paths.reach_cover(from,to)
	if cover<1.:
		to=from.lerp(to,cover)
		lifetime=maxf(.012,lifetime*cover)
		purpose="wood"
	arrow.show()
	nocked_at=w.clock
	set_arrow(.0)

func set_arrow(t:float) -> void:
	var lift:=Vector3.UP*(4.905*lifetime*lifetime)
	var tip:=from.lerp(to,t)+lift*(t*(1.-t))
	var tangent:Vector3=(to-from+lift*(1.-2.*t)).normalized()
	arrow.align_from(tip-tangent*ARROW.LENGTH,tangent)

func fly(dt:float) -> void:
	if lifetime>.0:
		age+=dt
		set_arrow(minf(1.,age/lifetime))
		if age>=lifetime:
			lifetime=-1.
			arrow.hide()
			if marks:marks.stick(self)
			w.battle.land_arrow(purpose,to)
	if elapsed<.0:return
	elapsed+=dt
	var p:=stone_at(minf(elapsed,cover_at))
	stone.rotate_x(-3.8*dt)
	stone.rotate_y(.9*dt)
	put_stone(p)
	if elapsed>=cover_at:
		w.battle.land_stone("tree",p)
	elif w.leg==0 or w.battle.protect:
		if elapsed>=TIME:w.battle.land_stone("friend" if w.battle.protect else "sapling",p)
	else:
		var chest:Vector3=w.hero.position+Vector3.UP*(1.05-.416*w.hero.mobility.low)
		var q:=Geometry3D.get_closest_point_to_segment(chest,previous,p)
		var low:bool=w.hero.rolling and not w.hero.short_step and w.hero.roll_age>.146 and w.hero.roll_age<.568
		if chest.distance_squared_to(q)<(.76-.245*w.hero.mobility.low) and not low:
			w.battle.land_stone("hit",q)
		elif elapsed>=TIME:
			w.battle.land_stone("dodge",Vector3(p.x,.13,p.z))
	previous=p

func end_stone() -> void:
	if marks:marks.shadow.hide()
	elapsed=-1.
	stone.hide()

func ready() -> bool:
	return lifetime<0. and w.clock-nocked_at>.42
