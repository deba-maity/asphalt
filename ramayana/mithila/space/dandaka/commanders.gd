extends RefCounted
# Aranya 26. The trident leaves the hand, the swordsman keeps his buckler
# in front of him, and the axe falls through a fixed point. A good shot
# can interrupt a stroke. Evading it leaves the same opening for a reply.
const TITLES:=["Mahakapala","Sthulaksha","Pramathi"]
const POST:=[Vector3(-3.51,.0,-9.178),Vector3(.018,.0,-9.717),Vector3(3.347,.0,-8.416)]
const SPACE:=[5.121,3.527,4.167]
const CLOSING:=[2.636,3.359,2.923]
const SPAN:=[2.214,1.88,2.35]
const TELL:=[.413,.443,.465]
const HIT:=[.861,.813,.854]
const OUT:=[1.124,1.572,1.379]
var w
var actors:Array=[]
var gear:Array=[]
var phase:="closing"
var index:=0
var timer:=.0
var attack:=.0
var hits:=0
var aim:=Vector3.ZERO
var origin:=Vector3.ZERO
var handoff:=Transform3D.IDENTITY
var shield_pose:=Transform3D.IDENTITY
var target:=Vector3.ZERO
var released:=false
var armed:=true
var cue:=false
var fired:=""
var countered:=false
var direction:=1.
var flash:MultiMesh
var embers:MultiMeshInstance3D
var spark:=-1.
var drop_at:=Transform3D.IDENTITY
var ground=preload("res://mithila/space/dandaka/entangle.gd").new()

func setup(a) -> void:
	w=a.w
	actors=a.enemy.defenders
	gear=a.enemy.fighters
	embers=MultiMeshInstance3D.new()
	a.enemy.stage.add_child(embers)
	embers.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tint:=ShaderMaterial.new()
	tint.shader=preload("res://mithila/space/dandaka/ash.gdshader")
	tint.set_shader_parameter("ember",Vector3(1.,.697,.104))
	embers.material_override=tint
	flash=MultiMesh.new()
	flash.transform_format=MultiMesh.TRANSFORM_3D
	flash.use_custom_data=true
	flash.mesh=QuadMesh.new()
	flash.instance_count=25
	embers.multimesh=flash
	embers.custom_aabb=AABB(Vector3(-2.,-2.,-2.),Vector3(4.,4.,4.))

func reset(a) -> void:
	ground.reset(a)
	for i in range(a.count,3):
		var actor=actors[i]
		actor.position=a.base+POST[i]
		actor.rotation=Vector3.ZERO
		actor.show()
		gear[i].weapon.show()
		if gear[i].shield:gear[i].shield.show()
	index=a.count
	a.enemy.enemy=actors[index]
	hits=index
	armed=true
	embers.hide()
	spark=-1.
	start("closing")
	pose(a,.0,true)

func start(next:String) -> void:
	phase=next
	timer=.0
	attack=.0
	if phase=="closing":
		aim=w.hero.position
		ground.locked=false
		cue=false
		released=false
		fired=""
		countered=false
	if phase=="windup":
		origin=actors[index].position
		aim=w.hero.position
		target=aim
		direction=-1. if aim.x>actors[index].position.x else 1.

func close_enough() -> bool:return true

func free_hand() -> bool:return index!=1 or absf(w.hero.position.x-origin.x)>1.26

func opening() -> bool:
	if phase=="open":return true
	return phase=="windup" and armed and attack>=TELL[index] and attack<.761 and free_hand()

func input_target() -> Vector2:
	if phase!="windup" or index!=1 or free_hand():return Vector2.ZERO
	return Vector2.RIGHT*direction

func prompt() -> String:
	if phase=="windup" and opening():
		return ["Break trident","Turn shield","Break haft"][index]
	if phase=="closing":return "Take aim"
	return "Shoot"

func advice(a) -> String:
	var option:String=ground.hint(self)
	if not option.is_empty():return option
	if phase=="closing":
		return ["Watch the trident. Shoot the shaft or roll as it flies.",
			"Step to either side of his shield or roll past his sword.",
			"The axe will land where he last saw you."][index]
	if phase=="windup":
		if index==1 and not free_hand():return "Step wide of the buckler or roll at the swing."
		if opening():return ["Shoot the trident now.","Turn his shield with a shot.","Break the haft or move off the mark."][index]
		if attack>.718:return "Roll now!"
		return "Watch his weapon. Move off the line after he commits."
	if phase=="recover":return "He will attack again. Be ready to roll."
	if phase=="open":return "His guard is down. Take the shot."
	if phase=="deflect":return "Hold your ground. His guard is opening."
	return ""

func act(a) -> void:
	if not opening():
		if phase in ["windup","closing"]:a.note("Watch his weapon. Wait for the opening.",.34)
		return
	fired=phase
	a.shoot()

func sparks(a,at:Vector3,impact:=false) -> void:
	embers.global_position=at
	embers.show()
	spark=.0
	if impact:w.impact("drum",-11.,1.07)
	else:w.impact("iron",-8.,1.13-.19*index)

func fallout(dt:float) -> void:
	if spark<.0:return
	spark+=dt
	var p:=clampf(spark/.534,.0,1.)
	for j in flash.instance_count:
		var ray:=Vector3(cos(j*3.463),sin(j*3.463)+.31,cos(j*2.39)*.7)
		var local:=ray*p*(.57+.26*(j%4))-Vector3.UP*p*p*.34
		flash.set_instance_transform(j,Transform3D(Basis.IDENTITY,local))
		flash.set_instance_custom_data(j,Color(.133,j*2.17,(1.-p)*.851,.0))
	if p>=1.:
		spark=-1.
		embers.hide()

func hit(a) -> void:
	a.hit_count+=1
	a.show_for=.0
	a.cycle=.0
	if fired=="windup":
		sparks(a,a.focus)
		stagger(a,true)
		return
	a.count+=1
	origin=actors[index].position
	drop_at=gear[index].weapon.global_transform
	if gear[index].shield:shield_pose=gear[index].shield.global_transform
	w.impact("drum",-10.,.92)
	start("answer")

func stagger(a,parried:bool) -> void:
	hits+=1
	countered=parried
	a.show_for=.0
	a.cycle=.0
	origin=actors[index].position
	drop_at=gear[index].weapon.global_transform
	if gear[index].shield:shield_pose=gear[index].shield.global_transform
	if index==1 and parried:ground.cast_off(self)
	start("deflect")
	if index==0 or parried and index==2:armed=false

func collapse(mesh:Node3D,from:Transform3D,s:float,side:float,bias:float) -> void:
	var pos:=from.origin+Vector3(side*.74*s,.0,.689*s)
	pos.y=lerpf(from.origin.y,.087+bias,s)+sin(s*PI)*.26
	var axis:=Vector3(cos(index*1.883),.0,sin(index*1.883)).normalized()
	var tilt:=Basis(Quaternion(Vector3.UP,axis))
	mesh.global_basis=from.basis.orthonormalized().slerp(tilt,s)
	mesh.global_position=pos

func motion(a,dt:float) -> void:
	if a.w.hero.rolling or phase in ["closing","windup","open","recover"]:
		a.motion(dt)
	var delta:Vector3=w.hero.position-actors[index].position
	delta.y=.0
	if delta.length()<1.483:
		if delta.length()<.1:delta=Vector3.BACK
		var feet:Vector3=actors[index].position+delta.normalized()*1.483
		feet.y=w.hero.position.y
		w.hero.position=feet
		a.keep_ground()

func next(a,dt:float) -> void:
	timer+=a.warning(dt,attack) if phase=="windup" else dt
	var hero=w.hero
	var actor=actors[index]
	if phase=="closing":
		var delta:Vector3=hero.position-actor.position
		actor.position+=delta.normalized()*minf(CLOSING[index]*dt,maxf(.0,delta.length()-SPACE[index]))
		if delta.length()<SPACE[index]+.113 or timer>=3.483:
			start("windup")
	elif phase=="windup":
		attack=minf(1.,timer/(SPAN[index]+minf(.997,a.attempts*.191)))
		if attack<.395:
			aim=hero.position
			target=aim
		if attack>=.395:ground.locked=ground.tracks(index,target)
		if attack>=.411 and not cue:
			w.impact("swing",-10.,1.31 if index==0 else 1.12 if index==1 else .67)
			cue=true
		if index>0:
			var lunge:=smoothstep(.37,.783,attack)
			var amount:=maxf(.0,origin.distance_to(target)-(1.31 if index==1 else 1.19))
			var step:Vector3=origin.direction_to(target)*amount
			actor.position=origin+step*lunge
			if index==2:actor.position.y+=.47*sin(lunge*PI)
		a.cycle=attack
		if index==1 and ground.locked and attack>=.732 and not (a.arrow and a.hits):
			ground.catch_sword(a,self)
			return
		if attack>=HIT[index] and not (a.arrow and a.hits):
			var gap:float=target.distance_to(hero.position)
			if index==2:sparks(a,target+Vector3.UP*.119,true)
			if a.ward.facing(a) and gap<=OUT[index]:
				a.ward.block(a)
			elif hero.rolling or gap>OUT[index]:
				if index==0:ground.set_line(self)
				if index==2 and ground.locked:ground.catch_axe(a,self)
				else:stagger(a,false)
			else:
				a.hurt()
				released=false
				start("recover")
	elif phase=="recover":
		var back:Vector3=a.base+POST[index]
		actor.position=actor.position.move_toward(back,dt*2.96)
		if timer>.824:start("closing")
	elif phase=="deflect":
		if timer>=.367:
			a.cooldown=.0
			start("open")
	elif phase=="open":
		if timer>2.26+minf(1.46,.41*a.attempts) and not a.arrow:
			if armed:start("recover")
			else:
				# A disarmed officer is no longer a threat. Keep his last
				# opening available to players who need time to aim.
				timer=1.
	elif phase=="answer" and timer>=1.021:
		actor.rotation.x=-1.431
		if index==2:
			phase="finish"
			w.chosen.hooked_sword=ground.caught
			w.chosen.held_axe=ground.buried
			a.finish()
			return
		index+=1
		a.enemy.enemy=actors[index]
		a.release_at=-1.
		armed=true
		start("closing")

func pose(a,dt:float,instant:=false) -> void:
	var attack_time:=attack if phase=="windup" else .387 if phase in ["open","deflect"] else .0
	var enemy=a.enemy
	var actor=actors[index]
	var hand=gear[index]
	for j in range(index,3):
		var active:=j==index
		var body=actors[j]
		var approach:=active and phase in ["closing","recover"]
		enemy.opponent(body,body.position-a.base,dt,a.age,attack_time if active else .0,approach)
		if not active:
			gear[j].arm(dt,a.age,.0,false)
			continue
		var reaction:=smoothstep(.0,.304,timer) if phase=="deflect" else 1. if phase=="open" else .0
		var fall:=smoothstep(.0,.93,timer) if phase=="answer" else .0
		body.rotation.x=-.213*reaction-1.431*fall+.068*attack_time
		if phase=="answer":
			body.position=origin+Vector3(.0,.174,-.504)*fall
		if phase in ["deflect","open","answer"]:
			var s:=smoothstep(.0,.46,timer) if phase!="open" else 1.
			if index==0 and ground.stake.is_finite():ground.plant(hand.weapon,drop_at,s)
			elif index==2 and ground.buried:ground.lodge(hand.weapon,drop_at,actor,s)
			elif armed and phase!="answer":hand.arm(dt,a.age,.87,true)
			else:collapse(hand.weapon,drop_at,s,-1.,.0)
			if hand.shield and (phase=="answer" or countered):
				if index==1 and ground.disk.is_finite():ground.drop(hand.shield,shield_pose,s)
				else:collapse(hand.shield,shield_pose,s,1.,.016)
			continue
		hand.arm(dt,a.age,attack_time,true)
		if j==0 and phase=="windup" and attack>.533:
			if not released:
				released=true
				handoff=hand.weapon.global_transform
				w.director.audio.effect("loose",-12.,.619)
			var flight:=smoothstep(.533,HIT[0],attack)
			var end:=target+Vector3.UP*.993
			var shaft:Vector3=handoff.origin.direction_to(end)
			var twist:=Basis(Quaternion(Vector3.UP,shaft))
			hand.weapon.global_basis=handoff.basis.orthonormalized().slerp(twist,smoothstep(.0,.31,flight))
			hand.weapon.global_position=handoff.origin.lerp(end-shaft*1.48,flight)+Vector3.UP*sin(flight*PI)*.619
	w.view.sync_shadow(enemy.FOE.commanders if index==0 else "warden" if index==1 else "ferryman")
	a.focus=actor.position+Vector3.UP*1.287
	if phase=="windup":
		if index==1:a.focus=hand.shield.global_position
		else:a.focus=hand.weapon.global_position+hand.weapon.global_basis.y*(.681 if index==0 else .362)
	a.frame(dt,instant)

func tick(a,dt:float) -> void:
	motion(a,dt)
	fallout(dt)
	next(a,dt)
	if phase=="finish" or a.retrying>.0:return
	pose(a,dt)
	a.tick_arrow(dt)

func overlay(g,a) -> void:
	if phase in ["answer","recover"]:return
	ground.overlay(g,self)
	var at:Vector2=a.cursor()*g.size
	var ready:bool=opening() and a.ready()
	var shade:Color=g.MINT if ready else g.GOLD
	var radius:=31. if ready else 38.
	g.draw_arc(at,radius,.0,TAU,44,g.INK,6.,true)
	g.draw_arc(at,radius,.0,TAU,44,shade,2.47,true)
	g.diamond(at,8.,shade,ready)
	g.text_ink(TITLES[index],at+Vector2.UP*54.,18,g.CREAM,239.,true)
	if phase=="windup":
		var hot:=Color("fc9567")
		var where:Vector2=g.projected(target+Vector3.UP*.126)
		var span:=absf(g.projected(target+Vector3.RIGHT*OUT[index]).x-where.x)
		g.draw_line(where-Vector2.RIGHT*span,where+Vector2.RIGHT*span,hot,4.,true)
		g.draw_arc(at,radius+7.,-.5*PI,-.5*PI+TAU*attack/HIT[index],47,hot,3.81,true)
	if w.touch:g.piloting()
