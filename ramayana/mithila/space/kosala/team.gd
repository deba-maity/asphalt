extends RefCounted

# Distances in metres along the horse, +Z forward. The girth, bit and
# shoulder anchors are shared with tools/mithila/kosala/draught.py.
const HIDE=preload("res://mithila/space/kosala/draught.gdshader")
const NECK:=Vector3(.0,1.31,.65)
const POLL:=Vector3(.0,2.037,1.343)
const BRIDLE:=Vector3(.144,1.777,1.789)
const TAIL:=Vector3(.0,1.48,-.916)
const STEP:=[.0,.5,.73,.23]
const TROT:=[.0,.5,.5,.0]
const SIDE:=[.0,.5,.75,.25]
const FORE:=-.012
const HIND:=-.083
const DISTAL:=.046
const LOWER:=.48717656 # knee to sole including the toe offset
var legs:Array[MeshInstance3D]=[]
var shanks:Array[MeshInstance3D]=[]
var soles:Array[MeshInstance3D]=[]
var anchors:Array[Transform3D]=[]
var ears:Array[MeshInstance3D]=[]
var neck:MeshInstance3D
var tail:MeshInstance3D
var horse:Node3D
var index:=0
var head:Vector3
var body:MeshInstance3D
var planted:=[false,false,false,false]
var tracks:=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var release:=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var lifted_at:=[.0,.0,.0,.0]
var phase:=[.0,.0,.0,.0]
var breakover:=[1.,1.,1.,1.]
var strikes:=0
var elapsed:=.0
var stance_error:=.0
var look_to_feed:=.0
var turning:=.0
var snort:=2.
var footfall:int=0
var courser

func coat(prop,part:int) -> ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=HIDE
	mat.set_shader_parameter("grain",prop.material.get_shader_parameter("bark"))
	mat.set_shader_parameter("hide",prop.material.get_shader_parameter("fabric"))
	mat.set_shader_parameter("dusk",prop.material.get_shader_parameter("dusk"))
	mat.set_shader_parameter("grey",index==1)
	mat.set_shader_parameter("part",part)
	return mat

func build(prop,cart:Node3D,k:int,shade,regalia:="") -> void:
	index=k
	var side:=1. if index else -1.
	horse=prop.bundle(cart,Vector3(side*.78,.0,3.93))
	body=shade.part("mare",horse)
	body.material_override=coat(prop,0)
	body.extra_cull_margin=1.31
	neck=shade.part("crest",horse,NECK)
	neck.material_override=coat(prop,1)
	neck.material_override.set_shader_parameter("origin",NECK)
	tail=prop.part("switch",horse,TAIL)
	tail.material_override=coat(prop,4)
	var pinna:=coat(prop,5)
	var horn:=coat(prop,6)
	for s in [-1.,1.]:
		var ear:=prop.part("pinna",neck,Vector3(s*.083,2.108,1.316)-NECK) as MeshInstance3D
		ear.scale.x=s
		ear.material_override=pinna
		ears.append(ear)
	for j in 4:
		var rear:=j>=2
		var root:=Vector3(.215 if j%2 else -.215,1.075,-.69 if rear else .57)
		var upper=prop.part("hind" if rear else "fore",horse,root)
		var lower=prop.part("hoof",upper,Vector3(0.,-.59,HIND if rear else FORE))
		var sole=prop.part("shoe",lower,Vector3(.0,-.485,DISTAL))
		upper.material_override=coat(prop,2)
		upper.material_override.set_shader_parameter("origin",root)
		upper.extra_cull_margin=.42
		lower.material_override=coat(prop,3)
		lower.material_override.set_shader_parameter("stocking",([.51,.335,.218,.389] if k else [.314,.51,.51,.237])[j])
		sole.material_override=horn
		legs.append(upper)
		anchors.append(upper.transform)
		shanks.append(lower)
		soles.append(sole)
	var role := regalia if regalia!="" else ("ChariotMare" if k==0 else "RoyalHorse")
	courser = preload("res://mithila/space/company/team.gd").new()
	if not courser.attach(self,role):
		courser = null
		preload("res://mithila/space/ensemble/companions.gd").horse(neck,role)
	animate(.0,.0,.0,.0,Vector3.ZERO,.0)

func step_leg(j:int,at:float,trot:float,rate:float,active:float,stride:Vector3) -> void:
	var knee:=legs[j]
	var hock:=shanks[j]
	var shoe:=soles[j]
	var rear:=j>=2
	var initial:=HIND if rear else FORE
	var length:=sqrt(.59*.59+initial*initial)
	# At a tight pivot return to four beats so a lateral step always
	# has support. On the straight, pair the diagonals for the trot.
	var crossing:=smoothstep(1.024,1.97,absf(stride.x))
	var cycle:=fposmod(at+lerpf(lerpf(STEP[j],TROT[j],trot),SIDE[j],crossing),1.)
	var hold:=minf(lerpf(lerpf(.67,.387,trot),.254,crossing),1.033/maxf(1.,absf(stride.z)))
	var last:=horse.to_local(tracks[j])-anchors[j].origin-Vector3(.0,-1.075,initial+DISTAL)
	last.y=.0
	var nearby:=absf(last.z)<.875 and absf(last.x)<.852
	# During acceleration, roll off the toe as soon as the stance
	# exhausts its reach. Finish that return even if cadence drops.
	if cycle<phase[j]-.5 or rate<.001:
		breakover[j]=1.
	elif planted[j] and nearby and absf(last.z)>.552 and cycle>.04:
		breakover[j]=minf(breakover[j],cycle-.027)
	elif cycle>hold:
		breakover[j]=minf(breakover[j],hold)
	phase[j]=cycle
	hold=minf(hold,breakover[j])
	var support:=cycle<=hold or rate<.001
	# Four-beat walk to paired diagonals. Meet the road at its actual
	# velocity. A return arc with matching tangents avoids a hitch at lift.
	var u:=clampf((cycle-hold)/(1.-hold),.0,1.)
	var arc:=sin(u*PI)*active
	var tangent:=u*(1.-u)
	# Limit the follow-through so the hind hoof clears its forefoot.
	var sweep:=hold*.5-cycle if support else hold*(smoothstep(.0,1.,u)-.5)-(1.-hold)*tangent*(1.-2.*u)*exp(-18.*tangent)
	var toe:=(.728+.381*trot-1.052*u)*arc*(1.-.59*crossing)
	var lift:=lerpf(.139,.316,trot*(1.-crossing))*arc*(1.21-.42*u)
	if rear:lift*=.85
	var offset:=stride*sweep*active
	var side:=1. if j%2 else -1.
	# Widen for a bend. At a pivot stagger the hooves in the direction
	# of travel while preserving room between the knees.
	var lateral:=stride.x*(.843 if rear else 1.155)
	var room:=clampf(absf(lateral)*hold*.5-.117,.0,.136)
	offset.x=(lateral*sweep+room*side)*active
	offset.z+=crossing*side*signf(lateral)*(.064 if rear else -.064)
	offset.z+=(1.-active)*(.059 if (j+index)%2 else -.054)*(1. if rear else -1.)
	# Hold the landing point in world space through changes in cadence.
	# Start each return from the actual point of release. Discard anchors
	# displaced by a cut or a restored checkpoint.
	if planted[j] and nearby:
		if support:
			offset=last
		else:
			last.z=clampf(last.z,-.552,.552)
			release[j]=last-offset
			lifted_at[j]=u
	if not support:
		offset+=release[j]*(1.-smoothstep(lifted_at[j],1.,u))
	offset.x=side*clampf(side*offset.x,-.117,.389)
	offset.z=clampf(offset.z,-.552,.552)
	# Carry the shoulder into the reach. The straighter front leg takes
	# load over the cannon. The rear hock sits further behind the stifle.
	var track:=offset.z*.309
	var z:=offset.z-track+initial+DISTAL
	var x:=offset.x
	var reach:=sqrt(maxf(.0,pow(length+LOWER,2.)-z*z-x*x))
	var give:=(.011 if rear else .00084)+active*(.002+.006*sin(PI*minf(1.,cycle/hold)))
	var low:=lerpf(reach-give,1.073+horse.position.y,smoothstep(.0,.136,lift))
	low=minf(low,reach-give+lift)
	knee.position=anchors[j].origin+Vector3(.0,low-horse.position.y-1.075,track)
	var drop:=low-lift
	var vertical:=sqrt(drop*drop+x*x)
	var span:=sqrt(vertical*vertical+z*z)
	var angle:=atan2(z,vertical)
	var bend:=-1. if rear else 1.
	var a:=acos(clampf((length*length+span*span-LOWER*LOWER)/(2.*length*span),-1.,1.))
	var b:=acos(clampf((LOWER*LOWER+span*span-length*length)/(2.*LOWER*span),-1.,1.))
	var upper:=atan2(initial,.59)-angle-bend*a
	knee.basis=Basis(Vector3.BACK,atan2(x,drop))*Basis(Vector3.RIGHT,upper)
	hock.rotation.x=atan2(DISTAL,.485)-angle+bend*b-upper
	shoe.basis=(knee.basis*hock.basis).transposed()*Basis(Vector3.RIGHT,toe)
	knee.material_override.set_shader_parameter("shoulder",knee.transform.affine_inverse()*anchors[j])
	if support:
		if not planted[j] and rate>.48:
			strikes+=1
			footfall=j
		stance_error=maxf(stance_error,absf(shoe.global_position.y-horse.get_parent_node_3d().global_position.y))
	planted[j]=support
	tracks[j]=shoe.global_position

func bridle() -> Vector3:
	return neck.to_global(Vector3(BRIDLE.x*(1. if index else -1.),BRIDLE.y,BRIDLE.z)-NECK)

func animate(at:float,rate:float,dt:float,steer:float,step:Vector3,trot:float,resting:=false) -> void:
	elapsed+=dt
	var t:=elapsed+index*2.253
	var active:=smoothstep(.0,.64,rate)
	var oscillate:=sin((at-.072)*2.*TAU)
	horse.position.y=-.003+active*((.013+.022*trot)*oscillate-.013)
	turning=lerpf(turning,steer,1.-exp(-dt*5.54))
	horse.rotation.y=turning*.252
	var turn:=sin(t*.861+.14*sin(t*1.18))
	var flick:=pow(maxf(.0,sin(t*1.54)),15.)
	var away:=1.-active
	var pitch:=.026*sin(t*1.744)+(.049*oscillate-.11*trot)*active+away*.057*turn
	snort+=dt
	var breath:=smoothstep(.036,.247,snort)*(1.-smoothstep(.418,.81,snort))
	pitch+=breath*(.048+.034*sin(36.*snort))
	var yaw:=.16*turning+(.136*away+.037)*turn
	var roll:=.032*sin(t*1.11)+.036*breath*sin(17.*snort)
	# Bow to the hands first, then turn at the poll to meet the grass.
	pitch=lerpf(pitch,1.248+.034*sin(t*2.144),look_to_feed)
	yaw*=1.-.846*look_to_feed
	var flex:=.033*sin(t*1.67+1.9)-.037*oscillate*active-.463*look_to_feed*look_to_feed
	var arch:=Basis.from_euler(Vector3(pitch,yaw,roll))
	var skull:=arch*Basis(Vector3.RIGHT,flex)
	neck.transform=Transform3D(skull,NECK+arch*(POLL-NECK)-skull*(POLL-NECK))
	head=neck.to_global(Vector3(.0,1.657,1.896)-NECK)
	var rhythm:=Vector3(t,active,look_to_feed)
	var rotation:=arch.get_rotation_quaternion()
	body.material_override.set_shader_parameter("swing",Vector4(rotation.x,rotation.y,rotation.z,rotation.w))
	body.material_override.set_shader_parameter("flex",flex)
	body.material_override.set_shader_parameter("movement",rhythm)
	neck.material_override.set_shader_parameter("movement",rhythm)
	var lid:=1.-smoothstep(.012,.108,absf(fposmod(t+.27*sin(t*1.352),4.63)-1.84))
	neck.material_override.set_shader_parameter("blink",maxf(lid,.67*breath))
	tail.material_override.set_shader_parameter("movement",rhythm)
	tail.rotation.x=.047*sin(t*1.776)+.294*active+.068*oscillate*active
	tail.rotation.z=.069*sin(t*2.34)+.124*active*sin(at*TAU)+.436*flick*cos(t*4.61)
	for j in 2:
		var side:=1. if j else -1.
		var twitch:=pow(maxf(.0,cos(t*3.486+1.271*j)),16.)
		ears[j].rotation.x=-.416*breath+.141*sin(1.568*t+1.864*j)-.537*twitch
		ears[j].rotation.y=side*(.223+.31*sin(.954*t+j)+.614*twitch)
		ears[j].rotation.z=side*.076*sin(.88*t+j)
	if not resting:
		var stride:=step.rotated(Vector3.UP,-horse.rotation.y)
		stride.x=clampf(stride.x,-2.417,2.417)
		for j in 4:step_leg(j,at,trot,rate,active,stride)
	if courser:
		var turn_neck := Vector4(rotation.x,rotation.y,rotation.z,rotation.w)
		courser.stride(self,turn_neck,flex,rhythm,maxf(lid,.67*breath))
