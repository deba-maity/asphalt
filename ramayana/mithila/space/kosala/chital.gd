extends RefCounted
# Axis deer. Walk, bound, browse and listen share the same set of joints.
# Distances are metres. The body faces toward the positive local Z axis.
const WALK:=[.18,.68,.43,.93]
const BOUND:=[.21,.09,.766,.635]
const NECK:=Vector3(.0,.79,.29)
const CROWN:=Vector3(.0,.402,.203)
const LOWER:=.37213
var deer:Node3D
var axis
var body:MeshInstance3D
var neck:MeshInstance3D
var head:MeshInstance3D
var horns:MeshInstance3D
var tail:MeshInstance3D
var ears:Array[MeshInstance3D]=[]
var legs:Array[MeshInstance3D]=[]
var shins:Array[MeshInstance3D]=[]
var soles:Array[MeshInstance3D]=[]
var shade:MeshInstance3D
var step:=.0
var time:=.0
var scale:=1.
var size:=1.
var sole_error:=.0
var contacts:=0
var hoof:=0
var grounded:=[true,true,true,true]
var points:=PackedVector3Array()
var alert:=.0
var dipping:=.0
var bob:=.0
var glance:=.0
var facing:=.0

func build(props,parent:Node3D,stag:bool,tone:float,species:="chital",sunlit:=false) -> void:
	deer=props.bundle(parent,Vector3.ZERO)
	size=tone
	deer.scale=Vector3.ONE*tone
	body=props.part(species,deer,Vector3.ZERO,.0,false)
	neck=props.part(species+"_neck",body,NECK,.0,false)
	head=props.part(species+"_head",neck,CROWN,.0,false)
	tail=props.part(species+"_tail",body,Vector3(.0,.863,-.492),.0,false)
	if stag:horns=props.part(species+"_horns",head,Vector3.ZERO,.0,false)
	for s in [-1.,1.]:
		var ear:MeshInstance3D=props.part(species+"_ear",head,Vector3(.06*s,.051,-.034),.0,false)
		ears.append(ear)
	for i in 4:
		var rear:=i>1
		var leg:MeshInstance3D=props.part(species+"_haunch" if rear else species+"_upper",deer,Vector3.ZERO,.0,false)
		var hock:MeshInstance3D=props.part(species+"_shin",leg,Vector3(.0,-.339,-.081 if rear else .016),.0,false)
		var foot:MeshInstance3D=props.part(species+"_foot",hock,Vector3(.0,-.372,.01),.0,false)
		legs.append(leg)
		shins.append(hock)
		soles.append(foot)
		points.append(Vector3.ZERO)
	shade=MeshInstance3D.new()
	deer.add_child(shade)
	var floor_mesh:=PlaneMesh.new()
	floor_mesh.size=Vector2(1.19,2.22)
	shade.mesh=floor_mesh
	shade.position.y=.015
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var colour:=ShaderMaterial.new()
	colour.shader=preload("res://mithila/space/kosala/groundshade.gdshader")
	colour.set_shader_parameter("strength",.72)
	shade.material_override=colour
	if species=="chital":
		axis=preload("res://mithila/space/company/chital.gd").new()
		var form="maricha" if sunlit else ("stag" if stag else ("fawn" if tone<.86 else "doe"))
		if not axis.establish(self,form):
			axis=preload("res://mithila/space/ensemble/axis.gd").new()
			if not axis.establish(self,form):axis=null
	pose(.0,.0,.0,.0,Vector3.ZERO)

func foot(i:int,rate:float,stride:float,bound:float,movement:float) -> void:
	var rear:=i>1
	var higher:=legs[i]
	var bone:=shins[i]
	var toe:=soles[i]
	var distance:float=-.081 if rear else .016
	var length:=sqrt(.339*.339+distance*distance)
	var offset:=lerpf(WALK[i],BOUND[i],bound)
	var u:=fposmod(step+offset,1.)
	var plant:=lerpf(.658,.212,bound)
	var fixed:=u<plant
	var air:=clampf((u-plant)/(1.-plant),.0,1.)
	var move:=.5-u/plant if fixed else smoothstep(.0,1.,air)-.5
	var kick:=sin(PI*air)*movement
	var forward:=stride*plant*move*movement
	var spread:=.106 if rear else .081
	var side:=1. if i%2 else -1.
	var shift:=.328 if bound>.5 else .227
	var lift:=lerpf(.091,.241,bound)*kick
	var z:=(-.335 if rear else .222)+forward*shift
	var reach:=forward*(1.-shift)+distance+.01
	var height:=(.694 if rear else .686)+bob-dipping*(.013 if rear else .061)
	height=minf(height,lift+sqrt(maxf(.0,pow(length+LOWER-.001,2.)-reach*reach)))
	higher.position=Vector3(side*spread,height,z)
	var vertical:=height-lift
	var span:=sqrt(vertical*vertical+reach*reach)
	var aim:=atan2(reach,vertical)
	var fold:=1. if not rear else -1.
	var a:=acos(clampf((length*length+span*span-LOWER*LOWER)/(2.*length*span),-1.,1.))
	var b:=acos(clampf((LOWER*LOWER+span*span-length*length)/(2.*LOWER*span),-1.,1.))
	higher.rotation.x=atan2(distance,.339)-aim-fold*a
	bone.rotation.x=atan2(.01,.372)-aim+fold*b-higher.rotation.x
	toe.rotation.x=-(higher.rotation.x+bone.rotation.x)+kick*(.64+.73*bound)*(1.-air)
	if fixed:
		sole_error=maxf(sole_error,absf(toe.global_position.y-deer.global_position.y))
		if not grounded[i] and rate>.25:
			contacts+=1
			hoof=i
	grounded[i]=fixed
	points[i]=toe.global_position

func pose(dt:float,speed:float,lower:float,alarm:float,watch:Vector3) -> void:
	time+=dt
	var rate:=absf(speed)/size
	var moving:=smoothstep(.0,.56,rate)
	var bound:=smoothstep(1.47,3.68,rate)
	var stride:=lerpf(1.073,2.616,bound)
	step=fposmod(step+rate*dt/stride,1.)
	alert=move_toward(alert,alarm,dt*4.3)
	dipping=move_toward(dipping,lower*(1.-alert)*(1.-moving),dt*(2.41 if alert>.08 else .815))
	var cycle:=PI*2.*step
	bob=lerpf(.016*sin(cycle*2.),.032+.062*cos(cycle-.18),bound)*moving
	body.position.y=bob-.037*dipping
	body.rotation.x=.069*dipping+.021*sin(cycle)*moving+.097*bound*sin(cycle-.77)
	body.scale.y=1.+.0034*cos(time*3.979)
	# Keep the nose between the forelegs rather than intersecting the ground.
	neck.rotation.x=lerpf(.094-.159*alert+.168*bound+.06*sin(time*1.016),2.193+.042*sin(time*3.81),dipping)
	var away:=deer.to_local(watch)
	var interest:=clampf(atan2(away.x,away.z),-1.07,1.07)
	var aim:=lerpf(.22*sin(time*1.63)+.163*cos(time*1.059),interest,alert)
	glance=rotate_toward(glance,aim*(1.-bound)*(1.-.91*dipping),dt*2.813)
	neck.rotation.y=glance*.46
	head.rotation.y=glance*.54
	head.rotation.x=-1.046*dipping+.042*cos(time*1.68)+.037*alert
	head.rotation.z=.081*sin(1.543*time)*(1.-bound)
	for i in 2:
		var sign_x:=1. if i else -1.
		var flick:=pow(maxf(.0,cos(4.2*time+1.807*i)),13.)
		ears[i].rotation.z=-sign_x*(.93-.39*alert+.06*sin(1.843*time+i)+.18*flick)
		ears[i].rotation.y=.329*sign_x+.249*flick-.327*glance
		ears[i].rotation.x=-.14-.51*flick-.72*bound
	tail.rotation.x=.13+.073*cos(time*5.69)+.95*bound+.316*alert
	tail.rotation.z=.161*sin(time*2.481)+.463*pow(maxf(.0,cos(4.765*time)),7.)
	for i in 4:foot(i,rate,stride,bound,moving)
	if axis:axis.pose(self)

func centre() -> Vector3:return body.to_global(Vector3(.0,.777,.079))

func advance(destination:Vector3,pace:float,dt:float) -> float:
	var delta:=destination-deer.position
	delta.y=.0
	var rate:=.0
	if delta.length()>.04:
		var target:=atan2(delta.x,delta.z)
		deer.rotation.y=rotate_toward(deer.rotation.y,target,dt*4.017)
		rate=minf(pace,delta.length()/maxf(dt,.001))*maxf(.0,cos(target-deer.rotation.y))
		deer.position+=delta.normalized()*rate*dt
	return rate
