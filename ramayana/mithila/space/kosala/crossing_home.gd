extends RefCounted

# A wave from the chariot gives the worker the road. Without a signal the
# worker waits on the verge. The horses stop before anyone steps across.
const GOODS=preload("res://mithila/space/kosala/households.gd")
const AT:=[2,5]
const EDGE:=7.18
const BRAKE:=6.18
const CROSS_TIME:=6.33
var answered:=[]
var workers:=[]
var holding:=-1
var timer:=.0
var signal_age:=.0
var ready:=false

func begin(s) -> void:
	if not ready:
		ready=true
		for id in GOODS.FAMILY:
			if not s.w.view.actors.has(id):
				ready=false
				return
		for i in 2:
			var id:String=GOODS.FAMILY[i]
			workers.append(s.w.view.actors[id])
			var origin:=Vector3(EDGE*side(i),.0,s.ROAD-stop_at(s,i))
			GOODS.goods(s.field,i==0,origin+Vector3(1.34*side(i),.0,-.632),.34*side(i),.91)
	reset(s)

func side(i:int) -> float:return -1. if i==0 else 1.

func stop_at(s,i:int) -> float:return (AT[i]+1)*s.SEGMENT-4.82

func reset(s) -> void:
	holding=-1
	timer=.0
	if not ready:return
	answered=s.w.chosen.get("road_help",[]).duplicate()
	for i in 2:
		s.w.acting.showing(GOODS.FAMILY[i],true)
		place(s,i,.0)

func place(s,i:int,dt:float) -> void:
	var person=workers[i]
	var done:bool=GOODS.FAMILY[i] in answered
	var f:=1. if done else clampf(timer/CROSS_TIME,.0,1.) if holding==i else .0
	var crossing:=holding==i and timer>.0
	var z:float=s.ROAD-stop_at(s,i)
	var x:=side(i)*EDGE*lerpf(1.,-1.,f)
	person.position=s.ORIGIN+Vector3(x,.0,z)
	var delta:float=stop_at(s,i)-s.metres
	var focus:Vector3=s.coach.cart.position+Vector3.UP*1.83
	if crossing:focus=person.position+Vector3(-side(i)*2.232,1.41,.0)
	s.turn(person,focus)
	s.perform(GOODS.FAMILY[i],dt,focus,crossing,"warm")
	if not crossing and not done and delta>6. and delta<20.:
		var palm:Vector3=person.to_global(Vector3(-.426,1.83+.11*sin(s.time*5.8),.273))
		# Turn the wave into a reach as the chariot approaches, including
		# the return to idle when the player rides on without stopping.
		var wave:=smoothstep(6.,8.42,delta)*(1.-smoothstep(17.12,20.,delta))
		s.w.props.family.raise_hand(person,false,palm,.931*wave,.117)


func offer(s) -> int:
	if not ready or holding>=0 or s.recover>.0:return -1
	for i in 2:
		if s.road_index!=AT[i] or GOODS.FAMILY[i] in answered:continue
		var gap:float=stop_at(s,i)-s.metres
		if gap>6.83+s.pace*s.pace/(2.*BRAKE):return i
	return -1

func give_way(s) -> void:
	var i:=offer(s)
	if i<0:return
	holding=i
	timer=.0
	signal_age=.0
	s.w.foley.play("leaves",-19.)

func tick(s,dt:float) -> void:
	if not ready:return
	if holding>=0:
		var guide=s.w.view.actors.lakshmana
		var palm:Vector3=guide.to_global(Vector3(.44*side(holding),1.708,.432))
		signal_age+=dt
		var weight:=smoothstep(.0,.53,signal_age)*(1.-smoothstep(1.,2.,timer))
		s.w.props.family.raise_hand(guide,side(holding)>.0,palm,weight,.176)
		if s.pace<=.01:timer+=dt
		if timer>=CROSS_TIME:
			answered.append(GOODS.FAMILY[holding])
			s.w.chosen.road_help=answered.duplicate()
			s.save()
			holding=-1
			timer=.0
	for i in 2:place(s,i,dt)

func view(s,dt:float) -> bool:
	if holding<0:return false
	var p:Vector3=s.coach.cart.position
	var aim:Vector3=workers[holding].position+Vector3.UP*1.22
	var eye:=p+Vector3(5.31*side(holding)-p.x*.51,3.846,4.137)
	var centre:Vector3=p.lerp(aim,.63)
	s.w.view.frame(eye,centre,56.6,dt,false,false)
	return true

func advice(s) -> String:
	if holding>=0:
		if s.pace>.01:return "Reining in the horses…"
		return "The dyer is crossing to the potters’ lane." if holding==0 else "The miller is crossing to the granary."
	var i:=offer(s)
	if i>=0:return "Stop for the dyer or pass on the open side." if i==0 else "Stop for the miller or keep riding."
	return "Take the open side. Give the wagons room."
