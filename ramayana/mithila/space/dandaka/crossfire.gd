extends RefCounted
# Khara fires across the field from a moving chariot. The first two
# flights rake opposite banks. The third spans the clearing. He holds
# the last draw and follows Rama with it until the moment of release.
const SPAN:=[3.697,3.391,2.927,3.287]
const RELEASE:=[.447,.374,.482,.562]
const IMPACT:=.836
const AMOUNT:=19
var w
var base:=Vector3.ZERO
var phase:="windup"
var step:=0
var attack:=.0
var hits:=0
var age:=.0
var source:=Vector3.ZERO
var released:=false
var landed:=false
var scored:=false
var cue:=false
var left:=.0
var right:=.0
var slope:=.0
var aim_x:=.0
var start_z:=.0
var mesh:MultiMesh
var bank:=0
var archers:MultiMeshInstance3D
var bursts:Array=[]
var touch:=0
var dodge:=0

func setup(a) -> void:
	w=a.w
	base=a.base
	archers=MultiMeshInstance3D.new()
	a.enemy.stage.add_child(archers)
	archers.name="KharaCrossfire"
	archers.material_override=w.props.shafts
	archers.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	archers.custom_aabb=AABB(Vector3(-16.,-1.,-27.),Vector3(32.,13.,34.))
	mesh=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.mesh=a.enemy.shots[0].get_child(0).mesh
	mesh.instance_count=AMOUNT*6
	archers.multimesh=mesh
	for j in 4:
		var dust:=preload("res://mithila/space/dandaka/impact.gd").new()
		dust.build(a.enemy.stage,13)
		bursts.append(dust)

func reset(a) -> void:
	for dust in bursts:dust.reset()
	mesh.visible_instance_count=0
	a.enemy.rider.reset()
	bank=a.count
	hits=a.count
	if a.count==0:
		dodge=0
		touch=0
	begin(a)
	pose(a,.0,true)

func begin(a) -> void:
	phase="windup"
	step=a.count
	age=.0
	a.cycle=.0
	attack=.0
	released=false
	landed=false
	scored=false
	cue=false
	track()

func track() -> void:
	var p:Vector3=w.hero.position-base
	aim_x=p.x
	start_z=p.z
	match step:
		0:
			left=-5.774
			right=1.57
			slope=.23
		1:
			left=-1.563
			right=5.56
			slope=-.279
		2:
			left=-5.7
			right=5.7
			slope=.0
		3:
			left=aim_x-1.53
			right=aim_x+1.53
			slope=.16

func near(z:float) -> float:return left+slope*(z-start_z)
func far(z:float) -> float:return right+slope*(z-start_z)

func close_enough() -> bool:
	var p:Vector3=w.hero.position-base
	return p.x<near(p.z) or p.x>far(p.z)

func input_target() -> Vector2:
	if step==2 or step==3 and not released or close_enough():return Vector2.ZERO
	if step==0:return Vector2.RIGHT
	if step==1:return Vector2.LEFT
	return Vector2.RIGHT if aim_x<.0 else Vector2.LEFT

func opening() -> bool:return phase=="windup" and attack>=.665 and attack<IMPACT
func prompt() -> String:return "Roll now" if opening() else "Evade"
func advice(_a) -> String:
	if landed:return "The arrows have passed." if scored else "Keep clear of the next flight."
	if step==2:
		if opening():return "Roll through the full spread!"
		return "The whole field. Time your roll as the arrows fall."
	if step==3 and not released:return "He’s following you. Wait until he lets go."
	if close_enough():return "Hold the clear ground."
	if opening():return "Roll out of the line!"
	if step==3:return "Break away from where you stood."
	if step==0:return "He’s raking the left bank. Move to the right."
	return "Move left as his horses come round."

func act(a) -> void:
	if phase=="windup" and not landed:a.evade()

func volley() -> void:
	var scale:=Vector3(2.821,2.821,1.49)
	var amount:=AMOUNT-1
	var spread:=right-left
	for j in AMOUNT:
		var t:=float(j)/amount
		var end_z:=start_z+1.13*cos(j*4.411)+.271*sin(j*.73)
		var end_x:=near(end_z)+t*spread
		var end:=Vector3(end_x,-.101,end_z)
		var delay:=.018*sin(j*7.13)
		var f:=clampf((attack-RELEASE[step])/(IMPACT-RELEASE[step]+delay),.0,1.)
		var height:float=[2.684,3.927,3.521,1.673][step]+.461*cos(j*5.41)
		var tip:=source.lerp(end,f)+Vector3.UP*(f*(1.-f)*4.*height)
		var axis:=(end-source+Vector3.UP*4.*height*(1.-2.*f)).normalized()
		var facing:=Basis.looking_at(axis,Vector3.UP,true).scaled_local(scale)
		mesh.set_instance_transform(bank*AMOUNT+j,Transform3D(facing,tip-axis*.79*scale.z))

func pose(a,dt:float,instant:=false) -> void:
	# The release frame of the bow animation is fixed. Remap each
	# different length draw to meet it at the launch of the flight.
	var loose:float=RELEASE[step]
	var draw:float=.544*attack/loose if attack<loose else .544+.456*(attack-loose)/(1.-loose)
	a.focus=a.enemy.animate(dt,a.age,draw,step,aim_x)
	var hand=a.enemy.fighters[0]
	if not released and attack>=loose:
		released=true
		source=hand.weapon_tip-base
		mesh.visible_instance_count=(bank+1)*AMOUNT
		w.impact("shafts",-12.,.89+.14*step)
	if released:volley()
	if not w.hero.rolling and a.move_time<=.0:
		var person=w.hero
		var direction:Vector3=a.focus-person.position
		person.rotation.y=atan2(direction.x,direction.z)
		var clip:String="promise/Protect" if person.player.has_animation("promise/Protect") else person.rest_clip
		person.acting(clip,dt,a.age,w.clock,{},.0,"resolve",a.focus,true)
	var eye:Vector3=base+Vector3((w.hero.position.x-base.x)*.58,3.871,6.479)
	var target:Vector3=base+Vector3((a.focus.x-base.x)*.238,1.42,-5.127)
	w.view.frame(eye,target,46.,dt,instant)

func hit_ground(a) -> void:
	landed=true
	for j in 4:
		var x:=lerpf(left,right,(j+.5)/4.)
		var p:=base+Vector3(x,.086,start_z+sin(j*4.411))
		bursts[j].strike(p,Vector3(.824,.643,.328),.27,.416,.42)
	w.impact("drum",-11.,1.37)
	if w.hero.rolling:
		dodge+=1
		scored=true
	elif close_enough():
		touch+=1
		scored=true
	if scored:
		hits+=1
		a.enemy.rider.damage(a.enemy,step==3)
	else:a.hurt()

func tick(a,dt:float) -> void:
	for bits in bursts:bits.tick(dt)
	a.motion(dt)
	age+=a.warning(dt,attack) if not released else dt
	attack=clampf(age/(SPAN[step]+minf(1.367,a.attempts*.379)),.0,1.)
	a.cycle=attack
	if not released:track()
	if attack>.638 and not cue:
		w.impact("swing",-11. if step==2 else -15.,1.068)
		cue=true
	pose(a,dt)
	if not landed and attack>=IMPACT:
		hit_ground(a)
		if a.retrying>.0:return
	if attack<1.:return
	bank+=1
	if scored:a.count+=1
	if a.count>=4:
		phase="finish"
		a.finish()
	else:begin(a)

func overlay(g,a) -> void:
	if landed:return
	var danger:=Color("f3926c")
	var alert:=opening()
	var safe:=close_enough()
	var floor_l:=base+Vector3(left,.083,start_z)
	var floor_r:=base+Vector3(right,.083,start_z)
	var from:Vector2=g.projected(floor_l)
	var to:Vector2=g.projected(floor_r)
	g.draw_line(from,to,g.INK,6.,true)
	g.draw_line(from,to,danger,2.83,true)
	# A moving boundary on the ground follows the heads of the arrows.
	var f:=clampf((attack-RELEASE[step])/(IMPACT-RELEASE[step]),.0,1.)
	var tip:=Vector3(aim_x,.091,-9.74) if not released else Vector3(source.x,.091,source.z)
	for side in [floor_l,floor_r]:
		var p:Vector2=g.projected(side)
		var q:Vector2=g.projected((base+tip).lerp(side,f))
		g.draw_line(p,q,Color(1.,.63,.36,.51),2.11,true)
		g.diamond(q,5.,danger,true)
	if step!=2 and (step<3 or released):
		var clear:=right+.91 if step==0 or step==3 and aim_x<.0 else left-.91
		g.diamond(g.projected(base+Vector3(clear,.091,start_z)),15.,g.MINT if safe else g.GOLD,safe)
		if not safe:g.arrow(input_target(),35.,Vector2(76.,213.),g.GOLD)
	var p:Vector2=g.projected(w.hero.position+Vector3.UP*2.213)
	var ink:Color=g.MINT if alert else g.GOLD
	g.draw_arc(p,23.,.0,TAU,34,g.INK,5.31,true)
	g.draw_arc(p,23.,-PI*.5,-PI*.5+TAU*minf(1.,attack/IMPACT),34,ink,3.26,true)
	if alert:g.diamond(p,9.,ink,true)
	if w.touch:g.piloting()
