extends RefCounted
# The third animal knows the bow's sound. Keep the result in the world:
# two struck, one turning aside the instant Rama releases the string.
const BODY=preload("res://mithila/space/kosala/chital.gd")
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const ORIGIN:=[Vector3(-3.52,.0,-13.41),Vector3(3.68,.0,-15.38),Vector3(.29,.0,-16.38)]
const ESCAPE:=1.67
var stags:Array=[]
var struck:Dictionary={}
var start:=Vector3.ZERO
var aim:=Vector3.ZERO
var initial:=Vector3.ZERO
var dart:=Vector3.ZERO
var swipe:=Vector3.ZERO
var elapsed:=.0
var time:=.0
var turn:=-1.
var phase:=-1.
var active:=-1
var hoof:=.0
var rest:=false

func grow(parent:Node3D) -> void:
	var g:=FORM.new()
	var bone:=Color("f6e7c5")
	var root:=Color("a69a7b")
	var mouth:=Color("451d17")
	g.oval(Vector3(.0,-.104,.188),Vector3(.048,.021,.064),mouth,9)
	for side in [-1.,1.]:
		var base:=Vector3(.037*side,-.089,.211)
		var mid:=base+Vector3(.016*side,-.053,.012)
		g.rod(base,mid,.019,.012,root,8)
		g.rod(mid,mid+Vector3(-.018*side,-.064,-.013),.012,.001,bone,8)
		for j in 3:
			var anchor:=Vector3(.044*side,-.09,.19-.019*j)
			g.rod(anchor,anchor+Vector3(.004*side,-.046,.0),.009,.001,bone,7)
		g.oval(Vector3(.086*side,.04,.082),Vector3(.008,.012,.018),Color("ab470f"),7)
		g.oval(Vector3(.091*side,.043,.083),Vector3(.003,.008,.009),Color("f9c66b"),6)
	g.finish(parent)

func build(a) -> void:
	for i in 3:
		var stag:=BODY.new()
		stag.build(a.w.props,a.stage,true,1.56 if i==2 else 1.327+.067*i)
		grow(stag.head)
		stags.append(stag)
	reset()

func reset() -> void:
	active=-1
	phase=-1.
	turn=-1.
	struck.clear()
	time=.0
	elapsed=.0
	hoof=.0
	rest=false
	for j in 3:
		var actor=stags[j]
		actor.deer.position=ORIGIN[j]
		actor.deer.rotation=Vector3.ZERO
		actor.shade.show()

func loose(a) -> void:
	turn=.0
	initial=stags[2].deer.position
	dart=a.flight_end-a.base
	swipe=(a.flight_end-a.flight_from).normalized()
	a.w.impact("swing",-12.,1.33)

func contact(a,index:int) -> void:
	if index<2:
		var animal=stags[index]
		struck[index]=[animal.deer.position,time]
		a.w.impact("drum",-11.,1.391 if index==0 else 1.22)
	else:
		var missed:Node3D=a.enemy.shots[0]
		missed.position=dart
		missed.scale=Vector3(2.24,2.24,1.22)
		missed.show()

func chase(a,dt:float,attack:float,index:int,lead:float) -> Vector3:
	time+=dt
	if turn>=.0:
		escape(a,dt)
		return dart
	if active!=index or attack+.1<phase:
		active=index
		start=stags[index].deer.position
	phase=attack
	var sound:=false
	for j in 3:
		var animal=stags[j]
		var body:Node3D=animal.deer
		var side:float=-1. if j==0 else 1.
		if j in struck:
			var fall:=smoothstep(.0,.571,time-struck[j][1])
			body.position=struck[j][0]+Vector3(side*.523,.221,1.39)*fall
			body.rotation.z=-side*fall*1.52
			body.rotation.x=.16*sin(fall*PI)
			animal.shade.hide()
			continue
		var prior:=body.position
		if j==active:
			if attack<.41:aim=Vector3(lead,.0,minf(.72,a.w.hero.position.z-a.base.z+.69))
			var rush:=smoothstep(.0,1.,attack)
			var angle:float=-1. if j==0 else 1.
			var arc:=Vector3(angle*1.11,.0,.0)
			# A charge that has passed Rama turns at the edge of the clearing.
			if start.z> -3.:
				arc=Vector3(angle*3.5,.0,-5.64)
			body.position=start.lerp(aim,rush)+arc*sin(rush*PI)
		else:
			var goal:Vector3=ORIGIN[j]+Vector3(sin(time*1.27+j*2.)*1.63,.0,2.13*cos(time*1.411+j)+2.2)
			body.position=body.position.move_toward(goal,dt*3.91)
		var delta:=body.position-prior
		var facing:=atan2(delta.x,delta.z) if delta.length()>.003 else atan2(lead-prior.x,-prior.z)
		body.rotation.y=rotate_toward(body.rotation.y,facing,dt*5.274)
		var contacts:int=animal.contacts
		var speed:=minf(6.79,delta.length()/maxf(.001,dt))
		animal.pose(dt,speed,.0,1.,a.w.hero.eye_position())
		sound=sound or contacts<animal.contacts
	hoof-=dt
	if sound and hoof<=.0:
		a.w.foley.play("hoof-earth",-15. if attack<.47 else -11.)
		hoof=.147
	return stags[index].centre()-a.base

func escape(a,dt:float) -> void:
	turn+=dt
	var last=stags[2]
	var body:Node3D=last.deer
	var p:=body.position
	var turn_x:=minf(1.,turn/.302)
	var u:=maxf(.0,turn-.29)
	body.position=initial+Vector3(2.05*turn_x+3.32*sin(u*1.61),.47*sin(turn_x*PI),.86*turn_x-6.83*u)
	var v:=body.position-p
	body.rotation.y=rotate_toward(body.rotation.y,atan2(v.x,v.z),8.6*dt)
	var taps:int=last.contacts
	last.pose(dt,minf(7.21,v.length()/maxf(dt,.001)),.0,1.,body.global_position+body.global_basis.z)
	if last.contacts>taps:a.w.foley.play("hoof-earth",-10.-turn*6.)
	var miss:Node3D=a.shots[0]
	if not miss.visible:return
	elapsed+=dt
	var s:=minf(.37,elapsed)
	var path:=dart+swipe*s*31.-Vector3.UP*11.25*s*s
	if path.y<.087 and not rest:
		a.w.director.audio.effect("leaf-step",-7.,.709)
		rest=true
	if not rest:
		miss.align_from(path,(swipe-Vector3.UP*.717*s).normalized())
		miss.show()
	elif miss.position.y>.75:miss.position.y=.58
	var focus:Vector3=last.centre()
	var move:=smoothstep(.0,.74,turn)*(.23 if a.w.director.profile.reduce_motion else 1.)
	var eye:Vector3=a.base+Vector3(1.21+move*2.78,3.24-1.09*move,4.317-3.159*move)
	a.w.view.frame(eye,focus,47.-11.31*move,dt)
