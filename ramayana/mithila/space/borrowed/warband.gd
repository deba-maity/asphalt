extends "res://mithila/space/dandaka/formation.gd"

# Jointed, instanced infantry. The moving grip also determines the position
# of a thrown spear, so the player can shoot it on the way in.
var center:=Vector3.ZERO
var stream:=[]
var target_mark:=[]
var velocity:=[]
var positions:=[]
var deflected:=[]
var age:=[]
var flight_time:=[]
var fallen_time:=[]
var power:=[]
var bodies:=[]
var unit_heading:=[]
var spears:=PackedVector3Array()
var active_count:=0

func build(journey,stage:Node3D,at:Vector3,files:=7,depth:=3,uniform:="RakshasaSpearman") -> void:
	form(journey,stage,files,depth,uniform)
	center=at
	spears.resize(total)
	for i in total:
		var pos:=stations[i]+center
		positions.append(pos)
		stream.append(Vector3.ZERO)
		target_mark.append(Vector3.ZERO)
		velocity.append(Vector3.ZERO)
		deflected.append(false)
		age.append(-1.)
		flight_time.append(.0)
		fallen_time.append(-1.)
		power.append(.0)
		unit_heading.append(.0)
		bodies.append(Transform3D.IDENTITY)
	root.position=Vector3.ZERO
	refresh(.0)

func release_spear(j:int,target_pos:Vector3,span:float) -> void:
	age[j]=.0
	target_mark[j]=target_pos
	flight_time[j]=span
	deflected[j]=false
	stream[j]=spears[j]
	velocity[j]=(target_pos-spears[j])/span+Vector3.UP*(2.21*span)
	active_count+=1

func intercept(j:int,sign_x:float) -> void:
	if j<0 or j>=total or deflected[j]:return
	deflected[j]=true
	stream[j]=spears[j]
	age[j]=.0
	flight_time[j]=.514
	velocity[j]=Vector3(sign_x*4.951,2.171,-.891)
	active_count-=1

func aim(j:int) -> Vector3:
	return positions[j]+Vector3.UP*1.317

func path(j:int,t:float) -> Vector3:
	var weight:=9.788 if deflected[j] else 2.21
	return stream[j]+velocity[j]*t-Vector3.UP*(weight*t*t)

func retreat(j:int) -> void:
	if fallen_time[j]<.0:fallen_time[j]=.0

func refresh(dt:float,pace:=.0) -> void:
	root.position=Vector3.ZERO
	infantry.begin(w.view.camera)
	time+=dt
	distance+=dt*pace
	for j in total:
		if fallen_time[j]>=.0:fallen_time[j]+=dt
		var k:=smoothstep(.0,.536,fallen_time[j])
		var p:Vector3=positions[j]+Vector3(.0,k*.148,-k*.69)
		var b:=turn(p,-1.441*k,unit_heading[j]+.046*sin(time+j),.0)
		var actor:=marcher(j,b,clampf(pace,0.,1.)*(1.-k))
		bodies[j]=actor
		var spear:=actor*turn(GRIP,.27+1.269*float(power[j]),.0,-.092)
		var in_hand:bool=infantry.armed(j) and age[j]<.0 and power[j]<=.001
		if not in_hand:spear=infantry.launch_point(j,spear,float(power[j]))
		if age[j]>=.0:
			age[j]+=dt
			var t:float=minf(age[j],flight_time[j])
			spear.origin=path(j,t)
			spear.basis=Basis(Quaternion(Vector3.UP,(velocity[j]-Vector3.UP*t*4.42).normalized()))
			if deflected[j]:spear.basis=spear.basis.rotated(Vector3.FORWARD,t*11.71)
			if age[j]>=flight_time[j]:
				spear.origin.y=.064
				spear.basis=Basis.from_euler(Vector3(1.561,j*.811,.0))
				if age[j]>flight_time[j]+.78:age[j]=-1.
		spears[j]=spear.origin
		throws.set_instance_transform(j,Infantry.HIDDEN if in_hand else spear)

func columns_at(p:Vector3,turn_y:float,rows:float) -> void:
	for i in total:
		var s:=stations[i]
		s.z*=rows
		positions[i]=p+s.rotated(Vector3.UP,turn_y)
		unit_heading[i]=turn_y
