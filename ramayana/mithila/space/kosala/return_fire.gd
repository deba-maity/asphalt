extends RefCounted

# One raised bow at a time. Before release, disarming the marked archer
# stops the shot. Once loose it follows a fixed arc and Rama can duck.
const ORDER:=[1,4,2,5,0,3]
const DRAW:=2.83
const TRAVEL:=.716
const FALL:=Vector3(.0,-9.81,.0)
const HEIGHT:=1.613
var index:=-1
var next:=0
var elapsed:=-.637
var released:=false
var arrived:=false
var origin:=Vector3.ZERO
var velocity:=Vector3.ZERO
var low:=.0
var stagger:=.0
var hits:=0
var avoided:=0
var counters:=0
var flights:=0
var screened:=0

func can_duck(bow) -> bool:
	# The last archer can release an instant before his bow is struck.
	return bow.hits<bow.hit.size() or (released and not arrived)

func take_cover(bow) -> void:
	if stagger>.0 or low>.0 or not can_duck(bow):return
	bow.cancel()
	low=1.026
	bow.w.foley.play("leaves",-19.)

func ready() -> bool:
	return low<=.0 and stagger<=.0

func weight(archer:int) -> float:
	if archer!=index:return .0
	return smoothstep(.021,DRAW-.374,elapsed)*(1.-smoothstep(DRAW,DRAW+.223,elapsed))

func choose(bow) -> void:
	for offset in ORDER.size():
		var slot:=(next+offset)%ORDER.size()
		var which:int=ORDER[slot]
		if not bow.hit[which]:
			index=which
			next=(slot+1)%ORDER.size()
			return

func reset(bow) -> void:
	bow.episode.volley.hide()
	released=false
	arrived=false
	elapsed=-.35
	index=-1

func at(t:float) -> Vector3:
	return origin+velocity*t+FALL*(t*t*.5)

func clear_line(bow) -> bool:
	# Commit to a line only if it will still be clear when the shaft
	# reaches the two moving wagons and their drivers.
	var s=bow.episode
	for j in s.carts.size():
		var z:float=s.cart_pos(j,s.age).z-origin.z
		var a:float=(z-.816)/velocity.z
		var b:float=(z+.816)/velocity.z
		if not bow.live(j,s.age+a,s.age+b):continue
		var entry:Vector3=at(a)-s.cart_pos(j,s.age+a)
		var exit:Vector3=at(b)-s.cart_pos(j,s.age+b)
		if bow.CART.grow(.068).intersects_segment(entry,exit)!=null:return false
		if bow.driver(j).grow(.11).intersects_segment(entry,exit)!=null:return false
	return true

func fire(bow) -> void:
	origin=bow.marks[index]
	var spot:Vector3=bow.hero.position+Vector3.UP*HEIGHT
	velocity=(spot-origin-FALL*(TRAVEL*TRAVEL*.5))/TRAVEL
	if not clear_line(bow):
		screened+=1
		reset(bow)
		return
	flights+=1
	released=true
	var shafts:MultiMeshInstance3D=bow.episode.volley
	shafts.multimesh.visible_instance_count=1
	shafts.show()
	bow.w.director.audio.effect("promise-flight",-10.)

func approach(bow,step:float) -> void:
	var t:=elapsed-DRAW
	var point:=at(t)
	var direction:=(velocity+FALL*t).normalized()
	var local:Vector3=point-bow.episode.ORIGIN
	bow.episode.volley.multimesh.set_instance_transform(0,Transform3D(Basis(Quaternion(Vector3.DOWN,direction)),local))
	if not arrived and t>=TRAVEL:
		arrived=true
		var body=bow.hero.mobility
		# Use the stance at impact rather than the state of the input.
		var lag:=clampf(t-TRAVEL,.0,step)
		var bend:float=body.low
		if body.crouched and bend<.999:bend=maxf(.0,bend-lag*4.32)
		elif not body.crouched and bend>.001:bend=minf(1.,bend+lag*3.21)
		if 1.829-body.RISE*bend<HEIGHT:
			avoided+=1
			bow.feedback="The shot passed overhead."
		else:
			hits+=1
			stagger=.684
			bow.episode.missed+=1
			bow.w.foley.play("breath",-9.)
			bow.cancel()
			bow.feedback="The marked archer fired. Shoot first or duck."
		bow.show_for=1.123
	if t>=TRAVEL+.146:reset(bow)

func tick(bow,dt:float) -> void:
	var body=bow.hero.mobility
	low=maxf(.0,low-dt)
	stagger=maxf(.0,stagger-dt)
	body.crouched=low>.22 or stagger>.276
	if body.crouched or body.low>.0:body.lower(bow.hero,dt)
	if index>=0 and bow.hit[index] and not released:
		counters+=1
		reset(bow)
	var former:=elapsed
	elapsed+=bow.w.tasks.warning(dt,elapsed/DRAW)
	if elapsed<.0:return
	if index<0:
		choose(bow)
		if index<0:return
	if not released:
		if former<DRAW-.883 and elapsed>=DRAW-.883:bow.w.director.audio.effect("bow-creak",-14.)
		if elapsed>=DRAW:fire(bow)
	if released:approach(bow,dt)

func draw(ui,bow) -> void:
	if index<0 or arrived:return
	var hot:bool=bow.w.director.profile.contrast
	var colour:=Color("ffe646") if hot else Color("ff9061")
	var p:Vector2=bow.projected(index)*Vector2(ui.size)
	if released:
		var fly:=clampf((elapsed-DRAW)/TRAVEL,.0,1.)
		p=Vector2(ui.size.x*.5,ui.size.y*.29)
		ui.text_ink("Duck!" if low<.01 else "Low",p+Vector2(0.,8.),24,colour,187.,true)
		ui.draw_arc(p,47.,-PI*.5,-PI*.5+TAU*maxf(.003,1.-fly),45,ui.INK,8.,true)
		ui.draw_arc(p,47.,-PI*.5,-PI*.5+TAU*maxf(.003,1.-fly),45,colour,4.,true)
	else:
		var tip:=p+Vector2.UP*49.
		var fraction:=clampf(elapsed/DRAW,.001,1.)
		ui.diamond(tip,10.,colour,true)
		ui.draw_arc(p,28.,-PI*.5,-PI*.5+TAU*fraction,45,ui.INK,7.,true)
		ui.draw_arc(p,28.,-PI*.5,-PI*.5+TAU*fraction,45,colour,3.3,true)
