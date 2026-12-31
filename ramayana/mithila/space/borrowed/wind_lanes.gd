extends RefCounted

# Screen-right is west when the camera looks south over the water.
# Each anchor is (west, height, clearance). The wind drifts continuously.
# Missing a thermal carries you below it until you climb into the next gust.
const ROUTES:={
	"ocean_wind":[[.0,7.,2.],[2.27,8.36,1.62],[4.05,7.,1.63],[2.82,5.28,1.61],[1.,4.57,1.58],[-2.,5.62,1.63],[-4.,7.23,1.65],[-2.,9.,1.56],[1.14,9.64,1.51],[2.89,7.83,1.69],[.0,6.41,1.66]],
	"ocean_storm":[[-2.2,7.,1.65],[-4.,8.82,1.49],[-3.2,6.,1.66],[-1.47,4.3,1.52],[1.1,3.47,1.68],[4.,3.9,1.65],[3.,6.4,1.47],[.8,8.9,1.44],[-1.9,9.92,1.54],[-4.,8.41,1.57],[-2.,6.4,1.51],[.9,7.3,1.69],[3.7,9.6,1.59],[1.27,9.12,1.66]],
	"ocean_shore":[[2.51,7.29,1.6],[4.,9.31,1.56],[1.,8.74,1.48],[-2.,6.73,1.65],[-4.2,4.3,1.58],[-3.22,2.31,1.72],[-.54,2.416,1.53],[2.84,3.23,1.78],[3.34,5.71,1.59],[.45,7.,1.57],[-2.5,7.6,1.47],[-.21,9.75,1.49]],
	"returnsky_flight":[[.6,8.,1.85],[-2.8,9.2,1.64],[-4.2,7.5,1.58],[-2.8,5.4,1.44],[-.33,3.47,1.48],[2.7,3.,1.51],[4.31,5.13,1.53],[3.2,7.42,1.47],[.62,9.61,1.54],[-2.63,8.97,1.51],[-4.23,6.46,1.37],[-1.5,4.77,1.48],[1.,5.27,1.44],[3.37,7.34,1.62],[.17,8.55,1.78]]}
const SPAN:=16.27
var w
var sea
var mode:String
var hero
var age:=.0
var anchor:=Vector2(.0,7.)
var index:=0
var within:=.0
var distance:=.0
var cleared:=0
var route:Array
var speed:=.0
var pull:=.0
var retries:=0
var misses:=0
var launched:=false
var bank:=Vector2.ZERO
var assisted:=false
var first:=true
var done:=false
var front:=Vector3.ZERO
var alternate:=Vector3.ZERO
var forking:=false
var side:=0
var previous:=""
var tap_axis:=Vector2.ZERO
var tap_time:=.0

func setup(journey,stage,hanuman,id:String) -> void:
	w=journey
	sea=stage
	hero=hanuman
	mode=id
	route=ROUTES[mode]
	sea.currents()
	if mode in ["ocean_shore","returnsky_flight"]:
		if mode=="ocean_shore":sea.ridges(w.district.scenery)
		else:
			sea.peak=Node3D.new()
			sea.root.add_child(sea.peak)
			var line:Array=[]
			for k in 8:
				var h:=14.-2.1*absf(k-3.26)
				var basis:=Basis(Vector3.UP,.37*sin(1.731*k)).scaled(Vector3(.961,h*.1,1.124))
				line.append(Transform3D(basis,Vector3(k*8.-28.,.0,43.+cos(k*.916))))
			w.district.scenery.group(sea.peak,"WindwardCrag",line)
	frame(.0)

func prompt() -> String:
	if not launched:return "Soar"
	return "Trim" if not assisted else "Free"

func advice() -> String:
	if not launched:return "Rise with the white crests. Steer through the wind."
	if misses>0 and within<7.:return "Climb back into this current. Trim can help."
	if forking:return "Two currents meet ahead. Choose either one."
	if absf(pull)>1.3:return "The gust blows right. Lean left." if pull>.0 else "The gust blows left. Lean right."
	return ("Stick" if w.touch else w.move_keys())+" to steer up, down and across. Trim follows one arc."

func act() -> void:
	if not launched:
		launched=true
		speed=5.614
		return
	assisted=not assisted
	tap_time=.0

func point(p:Vector2) -> void:
	if not launched:
		act()
		return
	var here:Vector2=w.guide.projected(hero.global_position+Vector3.UP*.55)
	tap_axis=((p-here)/152.).limit_length()
	tap_time=.512
	assisted=false

func landing(i:int,opposite:bool=false) -> Vector3:
	var info:Array=route[i]
	var y:float=info[1]
	if mode=="ocean_storm":y+=sin(age*1.37+i)*.56
	if mode=="returnsky_flight":y+=sin(age*1.5+i)*.38
	return Vector3(info[0] if opposite else -info[0],y,(i-index+1)*SPAN-within)

func gap(mark:Vector3) -> Vector2:
	return Vector2(-mark.x-anchor.x,mark.y-anchor.y)

func choose() -> void:
	front=landing(index)
	forking=absf(front.x)>2.4 and index>1 and index+1<route.size() and index%3==2
	side=0
	if forking:
		alternate=landing(index,true)
		if gap(alternate).length_squared()<gap(front).length_squared():side=1

func target() -> Vector3:
	return alternate if side else front

func cross() -> void:
	var dist:=gap(target()).length()
	var allowance:float=route[index][2]+minf(1.22,misses*.31)
	if dist<allowance:
		if forking:w.chosen["current_%s_%d"%[mode,index]]=side
		misses=0
		cleared+=1
		index+=1
		within=.0
		assisted=false
		w.impact("wings",-24.,.91+fmod(.09*index,.373))
		if index>=route.size():
			done=true
			w.chosen[mode+"_flown"]=true
			w.tasks.complete()
	else:
		# Crest again at this altitude. Nothing is credited for simply waiting.
		speed=3.46
		within=.0
		misses+=1
		retries+=1
		w.impact("swing",-22.,.742)
		bank*=.26

func tick(dt:float,axis:Vector2) -> void:
	if done:return
	age+=dt
	choose()
	if launched:
		var drive:=Vector2(axis.x,-axis.y)
		if drive.length()>.11:
			assisted=false
			tap_time=.0
		elif tap_time>.0:
			tap_time=maxf(.0,tap_time-dt)
			drive=Vector2(tap_axis.x,-tap_axis.y)
		var force:=.28 if mode=="ocean_wind" else 1.8 if mode=="ocean_storm" else 1.48
		pull=force*sin(age*1.438+index*1.14)
		var wind:=Vector2(pull,.417*cos(age*1.28))
		if assisted:drive=((gap(target())*3.8-wind)/5.28).limit_length()
		bank=bank.lerp(drive*5.28+wind,1.-exp(-dt*6.21))
		anchor=(anchor+bank*dt).clamp(Vector2(-6.71,1.71),Vector2(6.71,11.18))
		speed=move_toward(speed,8.21 if mode=="ocean_wind" else 9.02,dt*2.13)
		within+=speed*dt
		distance+=speed*dt
		if within>=SPAN:cross()
		if done:return
	frame(dt)
	if previous!=prompt():
		previous=prompt()
		w.guide.refresh()

func frame(dt:float) -> void:
	choose()
	for k in 4:
		var marker:Node3D=sea.spray[k]
		if k==3 and not forking or k<3 and index+k>=route.size():
			marker.hide()
			continue
		marker.show()
		var i:=index if k==3 else index+k
		marker.position=landing(i,k==3)
		marker.rotation.z=age*(.654 if k!=3 else -.44)
		marker.scale=Vector3.ONE*(float(route[i][2])+minf(1.22,misses*.31 if i==index else .0))/1.42
	if sea.peak:
		var progress:=(index+within/SPAN)/route.size()
		sea.peak.position.z=19.-progress*31.
		# The moving shore has a fixed waterline. Only the return flight
		# has a summit that actually comes up through the waves.
		if mode!="ocean_shore":sea.peak.position.y=-8.*(1.-progress)
	hero.position=Vector3(-anchor.x,anchor.y-.39,.0)
	hero.rotation=Vector3(.78-bank.y*.071,-bank.x*.057,bank.x*.091)
	hero.play(.577+.053*sin(age*2.23),dt,"leap",sea.HIGH+target())
	sea.move(age,distance,hero.position)
	var eye:=Vector3(-anchor.x*.74,anchor.y*.72+4.275,-9.327)
	var look:=Vector3(-anchor.x*.611,anchor.y*.71+1.89,5.88)
	w.view.frame(eye+sea.HIGH,look+sea.HIGH,53.,dt,first)
	first=false

func draw(g) -> void:
	var color:Color=g.MINT if gap(target()).length()<float(route[index][2])+minf(1.22,misses*.31) else g.GOLD
	if launched and absf(pull)>1.1:g.arrow(Vector2(signf(pull),.0),28.,Vector2(g.size.x*.5,153.),g.GOLD)
	var p:Vector2=g.projected(sea.HIGH+target())
	var h:Vector2=g.projected(sea.HIGH+hero.position+Vector3.UP*.36)
	if p.distance_to(h)>33.:g.draw_line(h,p,Color(color,.62),2.,true)
	g.draw_arc(p,14.,.0,TAU,20,g.INK,5.7,true)
	g.draw_arc(p,14.,.0,TAU,20,color,2.7,true)
	var span:=minf(357.,g.size.x*.4)
	var origin:=Vector2((g.size.x-span)*.5,g.size.y-105.)
	g.strip(Rect2(origin-Vector2(17.,29.),Vector2(span+34.,58.)))
	for i in route.size():
		var x:=origin+Vector2.RIGHT*span*i/(route.size()-1.)
		g.diamond(x,10. if i==index else 6.6,g.MINT if i<index else g.GOLD,i<=index)

func sample(d:Dictionary) -> void:
	var delta:=gap(target())
	d.ocean={"state":"wind","flying":launched,"assist":assisted,"index":index,"length":route.size(),"miss":retries,
		"wind":pull,"gap":[delta.x,delta.y],"at":[anchor.x,anchor.y],"fork":forking,"meters":distance}
