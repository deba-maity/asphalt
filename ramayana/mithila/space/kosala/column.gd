extends RefCounted
# A single batch for each moving part across the whole column. In the
# river the stride gives way to a longer roll and the trunk rises for air.
const COUNT:=3
const GUARDS:=30
const JOINTS:=8
const COATS:=["footman0","footman1","footman2"]
const GAIT:=[.16,.66,.0,.5]
const ROAD:=Vector3(12.873,.0,66.891)
const PASS:=Vector3(-18.256,.0,-75.481)
const PLACES:=[Vector2(-10.79,17.37),Vector2(-6.97,20.88),Vector2(-11.54,24.9)]
const SIZES:=[1.,.882,.961]
var w
var root:Node3D
var batches:Dictionary={}
var columns:Dictionary={}
var ground:MultiMesh
var time:=.0
var distance:=.0
var heading:=.0
var last:=-100.
var held:=false
var signal_time:=-1.
var river:=false
var high:=false
var rate:=.0
var crossing:=.0
var banner:MeshInstance3D
var trunk_points:Array[Vector3]=[]
var front:=Transform3D.IDENTITY
var elephants := []
const Infantry = preload("res://mithila/space/company/infantry.gd")
var infantry: Infantry

func begin(journey,hill:bool,headpiece:="MarchElephant") -> void:
	w=journey
	high=hill
	root=w.props.bundle(w.props.root,Vector3.ZERO)
	root.name="Escort"
	for name in ["gaja","gaja_head","gaja_lip","dhvaja","gaja_tail"]:batch(name,COUNT)
	for name in ["gaja_shoulder","gaja_haunch","gaja_arm","gaja_calf","gaja_ear"]:batch(name,COUNT*2)
	batch("gaja_trunk",COUNT*JOINTS)
	var ornament=preload("res://mithila/space/ensemble/companions.gd")
	var crest=ornament.jewel(headpiece)
	if crest:batch("GajaGold",COUNT,crest,ornament.finish())
	for name in COATS:batch(name,GUARDS/3)
	for i in 3:
		var fittings=ornament.jewel("Footman0"+str(i+1))
		if fittings:batch("Cuirass"+str(i),GUARDS/3,fittings,ornament.finish())
	for name in ["guard_thigh","guard_calf"]:batch(name,GUARDS*2)
	var plane:=PlaneMesh.new()
	plane.size=Vector2(1.,1.)
	var shade:=ShaderMaterial.new()
	shade.shader=preload("res://mithila/space/kosala/groundshade.gdshader")
	shade.set_shader_parameter("strength",.68)
	ground=batch("ColumnShade",COUNT+GUARDS,plane,shade)
	if not high:
		banner=w.props.part("kovidara",root,Vector3.ZERO,.0,false)
		banner.scale=Vector3.ONE*1.27
		heading=-1.814
	else:heading=-1.616
	trunk_points.resize(COUNT)
	for j in COUNT:trunk_points[j]=Vector3.ZERO
	for j in COUNT:
		var pair := preload("res://mithila/space/company/elephant.gd").new()
		if not pair.fit(root,headpiece):break
		elephants.append(pair)
	if elephants.size()==COUNT:
		for key in columns:
			if key.begins_with("gaja") or key in ["dhvaja","GajaGold"]:
				columns[key].layers=0
	else:
		for pair in elephants:pair.model.free()
		elephants.clear()
	if headpiece != "WarElephant":
		var uniforms := PackedStringArray()
		for j in GUARDS: uniforms.append("Footman0"+str(j%3+1))
		# The second pair of the escort travel ashore with the train
		# and board the lead boat at the same places on the crossing.
		uniforms[2] = "Charioteer"
		uniforms[3] = "ChariotGuard"
		infantry = Infantry.new()
		infantry.bind(root,uniforms,w.view.quality)
	assemble(.0)

func batch(key:String,count:int,mesh:Mesh=null,mat:Material=null) -> MultiMesh:
	var node:=MultiMeshInstance3D.new()
	node.name=key
	var band:=MultiMesh.new()
	band.mesh=mesh if mesh else w.props.PARTS.get_meta(key)
	band.transform_format=MultiMesh.TRANSFORM_3D
	band.instance_count=count
	node.multimesh=band
	node.material_override=mat if mat else w.props.material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	batches[key]=band
	columns[key]=node
	return band

func place(key:String,index:int,at:Transform3D) -> void:
	batches[key].set_instance_transform(index,at)

static func turn(point:Vector3,x:float=.0,y:float=.0,z:float=.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(x,y,z)),point)

func halt() -> void:
	if not held and not high and w.passage=="shore":signal_time=time
	held=true

func embark() -> void:
	if river:return
	river=true
	for key in columns:columns[key].visible=key not in ["ColumnShade","gaja_shoulder","gaja_haunch","gaja_arm","gaja_calf"]
	banner.hide()

func raise_trunk(index:int,head:Transform3D,t:float) -> void:
	var root_bone:=head.translated_local(Vector3(.0,-.087,.746))
	var swing:=.083*sin(t*1.312)+.103*sin(2.953+t*.769)
	var bend:=.25+.183*cos(t*1.337)+.102*sin(t*.514)
	for j in JOINTS:
		var f:=j/7.
		var width:=lerpf(.199,.079,pow(f,.69))
		var tilt:=.177+bend*smoothstep(.26,1.,f)
		if j==0:tilt=-.352+.061*sin(t*1.415)
		elif j<4:tilt=.054+.041*cos(t*.628+f)
		if river:
			if j==0:tilt=-.729+.043*sin(t)
			elif j<5:tilt=-.432+.031*sin(1.81*t+f)
			else:tilt=-.137+.063*cos(t+f)
		root_bone=root_bone*turn(Vector3.ZERO,tilt,.0,swing*(.529-f*.693))
		place("gaja_trunk",index*JOINTS+j,root_bone.scaled_local(Vector3(width,1.,width)))
		root_bone=root_bone.translated_local(Vector3.DOWN*.223)
	place("gaja_lip",index,root_bone)
	trunk_points[index]=root_bone.origin

func elephant(which:int,base:Transform3D) -> void:
	var t:=time+4.83*which
	var weight:float=SIZES[which]
	var stride:=distance/(1.885*weight)+which*.367
	var bob:=.028*rate*sin(2.*TAU*stride+.377)+.016*sin(1.21*t)
	var roll:=.042*rate*sin(TAU*stride)+.011*sin(.87*t)
	if river:
		bob=.091*cos(1.61*t)
		roll=.069*sin(t*1.541)
	var rest:=base.scaled_local(Vector3.ONE*weight)
	var chest:=rest*turn(Vector3(.0,bob,.0),-.014*sin(t*1.21),.0,roll)
	var face:=chest*turn(Vector3(.0,2.148,1.217),-.11 if river else .066*sin(1.528*t)+.026*cos(stride*TAU),.094*sin(.907*t),-roll*.51)
	place("gaja",which,chest)
	place("gaja_head",which,face)
	if batches.has("GajaGold"):place("GajaGold",which,face)
	place("gaja_tail",which,chest*turn(Vector3(.0,2.001,-1.468),.167+.134*cos(2.16*t),.0,.243*sin(1.88*t+.366)))
	place("dhvaja",which,chest*turn(Vector3(.11,4.53,-.699),-.047+.069*sin(t*3.61),.31+.268*cos(2.1*t)))
	if elephants.is_empty():raise_trunk(which,face,t)
	else:trunk_points[which]=elephants[which].sway(chest,rest,t,river)
	var flick:=sin(2.79*t)*.176+.344*pow(maxf(.0,sin(t*.576+.85)),8.)
	for i in 2:
		var sign_x:=1. if i==1 else -1.
		var ear:=face*turn(Vector3(.357*sign_x,.143,.289),-.19,sign_x*(.149+flick),sign_x*(-.11-.139*flick))
		place("gaja_ear",which*2+i,ear.scaled_local(Vector3(sign_x,1.,1.)))
	if river:return
	ground.set_instance_transform(which,rest.translated_local(Vector3(.0,.015,.08)).scaled_local(Vector3(2.82,1.,4.882)))
	for j in 4:
		var back:=j>=2
		var side:float=-.437 if j%2==0 else .437
		var z:float=-.86 if back else .782
		var f:=fposmod(stride+GAIT[j],1.)
		var moving:=clampf((f-.612)/.388,.0,1.)
		var lift:=rate*.159*sin(moving*PI)
		var glide:=rate*1.885*(.306-maxf(.0,minf(f,.612))+.612*smoothstep(.0,1.,moving))
		var anchor:=Vector3(side,1.84+bob*.563,z)
		var to:=Vector3(side,lift,z+glide)
		var halfway:=anchor.lerp(to,.505)
		var length:=anchor.distance_to(to)
		var shift:float=.148 if back else -.074
		halfway.z+=shift+signf(shift)*sqrt(maxf(.0,1.855*1.855-length*length))*.31
		var hip:=limb(anchor,halfway,shift,.928)
		var knee:=limb(halfway,to,-shift,.912)
		if not elephants.is_empty():elephants[which].place_foot(j,hip,knee)
		place("gaja_haunch" if back else "gaja_shoulder",which*2+j%2,rest*hip)
		place("gaja_calf" if back else "gaja_arm",which*2+j%2,rest*knee)

static func limb(start:Vector3,end:Vector3,offset:float,height:float) -> Transform3D:
	var arc:=end-start
	var angle:=atan2(offset,height)-atan2(arc.z,-arc.y)
	return turn(start,angle).scaled_local(Vector3(1.,sqrt(maxf(.001,arc.length_squared()-offset*offset))/height,1.))

func marcher(j:int,base:Transform3D,pace:float) -> Transform3D:
	var t:=time+j*1.727
	var step:=distance/1.39+j*.736
	var oscillation:=sin(TAU*step)
	var walk:=pace*oscillation
	var h:=.975+.047*sin(j*1.022)
	base=base.scaled_local(Vector3.ONE*h)
	var lean:=.027*cos(t*1.92)+.027*walk
	var top:=base*turn(Vector3(.0,.021*absf(walk)+.006*sin(1.387*t),.0),.021+.013*sin(.86*t),.115*sin(.978*t)+.029*walk,lean)
	var close := infantry != null and infantry.place(j,base,top,time,step,pace)
	var shown := Infantry.HIDDEN if close else top
	place(COATS[j%3],floori(j/3.),shown)
	if batches.has("Cuirass0"):place("Cuirass"+str(j%3),floori(j/3.),shown)
	if not river:
		ground.set_instance_transform(COUNT+j,base.translated_local(Vector3(.0,.019,.046)).scaled_local(Vector3(1.101,1.,1.36)))
	for foot in 2:
		if close:
			place("guard_thigh",j*2+foot,Infantry.HIDDEN)
			place("guard_calf",j*2+foot,Infantry.HIDDEN)
			continue
		var sign_x:float=1. if foot==1 else -1.
		var lift:=.079*pace*maxf(.0,-sign_x*cos(step*TAU))
		var hip:=Vector3(.104*sign_x,.9+.024*absf(walk),.0)
		var sole:=Vector3(.132*sign_x,lift,sign_x*(.258*walk+.043))
		var joint:=hip.lerp(sole,.49)
		joint.z+=.149*sqrt(maxf(.0,(lift+.011)*10.3))+.078
		place("guard_thigh",j*2+foot,base*limb(hip,joint,.0,.444))
		place("guard_calf",j*2+foot,base*limb(joint,sole,.0,.456))
	return top

func assemble(dt:float) -> void:
	var pace:=.0
	if high:
		pace=1. if w.phase=="activity" and not held and distance<4.763 else .0
	else:
		# Keep a length of clear bank in reserve until Sumantra speaks.
		var limit:=3.672 if w.passage=="shore" else -6.173
		pace=1. if not held and distance<limit else .0
	rate=move_toward(rate,pace,dt*1.71)
	time+=dt
	distance+=rate*dt*1.293
	if time-last<.047 and dt>.0:return
	last=time
	var start:=PASS if high else ROAD
	var metres:=maxf(.0,5.1-distance) if high else maxf(.0,4.04-distance)
	front=turn(start,.0,heading).translated_local(Vector3(.0,.0,-metres))
	if infantry: infantry.begin(w.view.camera)
	for j in COUNT:
		var animal:=front.translated_local(Vector3(-1.23 if j%2 else .0,.0,-8.66*j))
		elephant(j,animal)
	for j in GUARDS:
		var line:=floori(j/2.)
		var s:=1. if j%2 else -1.
		var z:float=-line*1.792+.113*cos(j*2.27)+.76
		var x:float=s*(3.466+.259*sin(j*2.771))
		var point:=front*turn(Vector3(x,.0,z),.0,.078*sin(j*1.17)+.129*sin(.89*time+j*.938))
		marcher(j,point,rate)
	if banner:
		banner.position=front*Vector3(2.748,.0,.829)
		banner.rotation.y=-1.61
		var dip:=.0 if signal_time<.0 else smoothstep(.14,.591,time-signal_time)*(1.-smoothstep(.84,1.748,time-signal_time))
		banner.rotation.z=.045*cos(time*1.28)-.417*dip

func sail(dt:float,f:float,transports:Array[Node3D]) -> void:
	if not river:embark()
	if infantry: infantry.begin(w.view.camera)
	time+=dt
	crossing=f
	rate=.0
	var j:=0
	for pos:Vector2 in PLACES:
		var at:=Vector3(pos.x+.203*sin(time*.664+j),-1.945*SIZES[j]-.18,pos.y-15.41*f)
		elephant(j,turn(at,.0,PI-.06*sin(j+time*.411)))
		j+=1
	if time-last>.092:
		last=time
		for k in COUNT:
			var p:Vector2=PLACES[k]
			w.props.ripples.splash(Vector3(p.x+(.553 if sin(time*7.)>.0 else -.553),-.18,p.y-15.41*f-1.67),Vector3(.11,.0,.94),.68,4)
	for ix in GUARDS:
		var vessel:=transports[ix/10]
		var n:=ix%10
		var x:=.467 if n%2 else -.467
		var z:float=[-2.324,-1.333,-.298,.992,1.925][n/2]
		var at:=Vector3(x,.121+.084*z*z/3.64,z)
		marcher(ix,vessel.transform*turn(at,.0,sin(1.38*ix)*.289+.084*cos(time)),.0)
