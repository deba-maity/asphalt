extends RefCounted

# The trot pairs opposite diagonals. Slow to a four-beat walk when
# entering the river. Distances are in metres along the horse, +Z forward.
const NECK:=Vector3(.0,1.31,.65)
const BRIDLE:=Vector3(.144,1.777,1.789)
const TAIL:=Vector3(.0,1.48,-.916)
const STEP:=[.0,.5,.73,.23]
const TROT:=[.0,.5,.5,.0]
const FORE:=-.012
const HIND:=-.083
const DISTAL:=.046
const LOWER:=.48718 # fetlock to the sole, including the toe offset
var legs:Array[MeshInstance3D]=[]
var shanks:Array[MeshInstance3D]=[]
var soles:Array[MeshInstance3D]=[]
var ears:Array[MeshInstance3D]=[]
var neck:MeshInstance3D
var tail:MeshInstance3D
var horse:Node3D
var index:=0
var head:Vector3
var body:MeshInstance3D
var planted:=[false,false,false,false]
var strikes:=0
var elapsed:=.0
var stance_error:=.0
var look_to_feed:=.0
var turning:=.0
var snort:=2.
var footfall:int=0

func build(prop,cart:Node3D,k:int) -> void:
	index=k
	var side:=1. if index else -1.
	horse=prop.bundle(cart,Vector3(side*.78,.0,3.93))
	body=prop.part("mare",horse)
	var hide_tone:ShaderMaterial=prop.material.duplicate()
	hide_tone.set_shader_parameter("pigment",Vector3(.71,.79,.91) if index else Vector3(1.06,.98,.827))
	body.material_override=hide_tone
	neck=prop.part("crest",horse,NECK)
	neck.material_override=hide_tone
	tail=prop.part("switch",horse,TAIL)
	for s in [-1.,1.]:
		var ear:=prop.part("pinna",neck,Vector3(s*.083,2.108,1.316)-NECK) as MeshInstance3D
		ear.scale.x=s
		ear.material_override=hide_tone
		ears.append(ear)
	for j in 4:
		var rear:=j>=2
		var upper=prop.part("hind" if rear else "fore",horse,Vector3(.215 if j%2 else -.215,1.075,-.69 if rear else .57))
		var lower=prop.part("hoof",upper,Vector3(0.,-.59,HIND if rear else FORE))
		upper.material_override=hide_tone
		legs.append(upper)
		shanks.append(lower)
		soles.append(prop.part("shoe",lower,Vector3(.0,-.485,DISTAL)))

func step_leg(j:int,at:float,trot:float,rate:float,active:float,stride:float,reverse:float) -> void:
	var knee:=legs[j]
	var hock:=shanks[j]
	var shoe:=soles[j]
	var rear:=j>=2
	var initial:=HIND if rear else FORE
	var length:=sqrt(.59*.59+initial*initial)
	var cycle:=fposmod(at+lerpf(STEP[j],TROT[j],trot),1.)
	var hold:=lerpf(.671,.378,trot)
	var support:=cycle<=hold
	var sweep:=clampf((cycle-hold)/(1.-hold),.0,1.)
	var reach:=(.5-cycle/hold) if support else smoothstep(.0,1.,sweep)-.5
	var run:float=sin(sweep*PI)
	var lift:=lerpf(.148,.323,trot)*run*active
	var stride_z:float=reach*stride*active*hold*reverse
	var start_z:float=(-.69 if rear else .57)+stride_z*.223
	var target_z:=stride_z*.777+initial+DISTAL
	# Front knees fold forward. The hocks fold back. Let the shoulder
	# track the planted hoof at full extension before asking for a bend.
	var stance_y:=1.049+.009*sin(at*TAU*2.-.91)*active
	var low:=minf(stance_y+horse.position.y,sqrt(maxf(.0,pow(length+LOWER-.002,2.)-target_z*target_z))+lift)
	knee.position.z=start_z
	knee.position.y=low-horse.position.y
	var drop:=low-lift
	var span:=sqrt(drop*drop+target_z*target_z)
	var angle:=atan2(target_z,drop)
	var bend:=-1. if rear else 1.
	var a:=acos(clampf((length*length+span*span-LOWER*LOWER)/(2.*length*span),-1.,1.))
	var b:=acos(clampf((LOWER*LOWER+span*span-length*length)/(2.*LOWER*span),-1.,1.))
	knee.rotation.x=atan2(initial,.59)-angle-bend*a
	hock.rotation.x=atan2(DISTAL,.485)-angle+bend*b-knee.rotation.x
	shoe.rotation.x=-(hock.rotation.x+knee.rotation.x)+(.38+.26*trot)*run*(1.-sweep)
	if support:
		if not planted[j] and rate>.48:
			strikes+=1
			footfall=j
		stance_error=maxf(stance_error,absf(shoe.global_position.y-horse.get_parent_node_3d().global_position.y))
	planted[j]=support

func bridle() -> Vector3:
	return neck.to_global(Vector3(BRIDLE.x*(1. if index else -1.),BRIDLE.y,BRIDLE.z)-NECK)

func animate(at:float,speed:float,dt:float,steer:float,stride:float,trot:float) -> void:
	elapsed+=dt
	var t:=elapsed+index*2.253
	var rate:=maxf(absf(speed),absf(steer)*.772)
	var active:=smoothstep(.0,.82,rate)
	var oscillate:=sin(at*2.*TAU)
	horse.position.y=-.027+active*(.038*oscillate-.017)
	body.scale.y=1.+.004*sin(t*2.26)
	turning=lerpf(turning,steer,1.-exp(-dt*4.51))
	horse.rotation.y=turning*.071+sin(t*1.41)*.008
	var turn:=sin(t*.861+.14*sin(t*1.18))
	var flick:=pow(maxf(.0,sin(t*1.54)),15.)
	var away:=1.-active
	neck.rotation.x=.031*sin(t*1.744)+(.043*oscillate-.166*trot)*active+away*.063*turn
	neck.rotation.x=lerpf(neck.rotation.x,1.143+.089*sin(t*2.1),look_to_feed)
	neck.rotation.y=.153*turning+(.136*away+.039)*turn
	snort+=dt
	var breath:=smoothstep(.036,.247,snort)*(1.-smoothstep(.418,.81,snort))
	neck.rotation.x+=breath*(.047+.032*sin(39.*snort))*(1.-look_to_feed)
	neck.rotation.z=.032*sin(t*1.11)+.036*breath*sin(17.*snort)
	head=neck.to_global(Vector3(.0,1.689,1.878)-NECK)
	tail.rotation.x=.06*sin(t*1.776)+.361*active+.071*oscillate*active
	tail.rotation.z=.084*sin(t*2.34)+.143*active*sin(at*TAU)+.53*flick*cos(t*4.61)
	for j in 2:
		var side:=1. if j else -1.
		ears[j].rotation.x=-.416*breath+.167*sin(1.568*t+1.864*j)-.72*pow(maxf(.0,cos(t*3.486+1.271*j)),16.)
		ears[j].rotation.z=side*.068*sin(.88*t+j)
	var reverse:=1. if speed>=.0 else -1.
	for j in 4:step_leg(j,at,trot,rate,active,stride,reverse)
