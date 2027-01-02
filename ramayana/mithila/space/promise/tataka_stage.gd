extends RefCounted

const GUARD=preload("res://mithila/space/promise/tataka_guard.gd")
var guard=GUARD.new()
var w
var roots:ShaderMaterial
var sapling:Node3D
var branches:Array[Node3D]=[]
var burst:Array[Node3D]=[]
var grit:=Vector3.ZERO
var minute:=-1.
var falling:Node3D
var elapsed:=.0
var axis:=1.
var warning:AudioStreamPlayer2D
var stride:=0.
var past:=Vector3.ZERO
var brace_until:=-1.
var counter_hit:=false
var kicked:=.0
var step_count:=0
var first_steps:=0
var shadow:=.0
var choice:=1.
var canopies:=0

func build(walk) -> void:
	w=walk
	# A light tree marks the first impact. A pair of trunks in the dry
	# lane shares a footprint. They come down one at a time.
	sapling=w.district.object("Mango",w.place(w.paths.SAPLING))
	sapling.scale=Vector3(.78,1.22,.78)
	trim_crown(sapling)
	for i in 2:
		var part:Node3D=w.district.object("Mango",w.place(w.paths.TREE)+Vector3.RIGHT*(-.26+i*.53))
		part.scale=Vector3(1.26,1.47,1.22)
		branches.append(part)
		trim_crown(part)
	for i in 14:
		var splinter:Node3D=w.district.object("Rock",Vector3.ZERO)
		splinter.scale=Vector3(.074,.082,.042)*(1.+.47*cos(i*3.231))
		splinter.hide()
		burst.append(splinter)
	warning=AudioStreamPlayer2D.new()
	warning.stream=load("res://audio/promise-timbers.ogg")
	warning.volume_db=-6.
	warning.max_distance=4096.
	warning.panning_strength=1.38
	w.add_child(warning)
	if w.foe:outfit()

func outfit() -> void:
	w.foe.scale*=Vector3(2.08,1.88,1.99)
	guard.bind(w.foe)

# Fade the leaves closest to the lens, leaving distant foliage alone.
# Work on copies. A single leaf material is shared by all the scenic trees.
func trim_crown(tree:MeshInstance3D) -> void:
	for surface in tree.mesh.get_surface_count():
		var material:=tree.get_active_material(surface) as ShaderMaterial
		if material==null or material.shader!=w.view.pigments.GARDEN:continue
		var copy:=material.duplicate() as ShaderMaterial
		copy.set_shader_parameter("foreground",3.21)
		tree.set_surface_override_material(surface,copy)
		canopies+=1

func shoulder(dt:float) -> void:
	var view=w.view
	if view.shoulder_weight<.02 or w.director.profile.reduce_motion:
		view.shoulder_side=1.
		choice=1.
		return
	var behind:=Vector2(sin(view.yaw),cos(view.yaw))
	var side:=Vector2(behind.y,-behind.x)
	var nearby:=false
	for trunk:Vector2 in [w.paths.TREE,w.paths.SAPLING]:
		if trunk==w.paths.TREE and w.paths.remaining<=0:continue
		if trunk==w.paths.SAPLING and not w.paths.sapling:continue
		var from_player:Vector2=trunk-w.at()
		var depth:=behind.dot(from_player)
		if depth< -1.87 or depth>view.distance+.66:continue
		var x:=side.dot(from_player)
		if absf(x)>1.83:continue
		nearby=true
		# Dead band prevents oscillation while passing the centre line.
		if x>.18:choice=-1.
		elif x<-.18:choice=1.
		break
	if not nearby:choice=1.
	view.shoulder_side=lerpf(view.shoulder_side,choice,1.-exp(-8.42*dt))

func screen_tree(tree:Node3D) -> void:
	# As in terraces, hide only a trunk between the lens and the player.
	# A trunk between the player and Tataka remains visible and solid.
	var camera:Vector3=w.view.camera.position
	var eye:=Vector2(camera.x,camera.z)
	var line:Vector2=w.at()-eye
	var delta:=Vector2(tree.position.x,tree.position.z)-eye
	var u:=delta.dot(line)/maxf(.01,line.length_squared())
	var gap:float=.59 if tree.visible else .74
	tree.visible=u>=.98 or (delta-line*clampf(u,.0,1.)).length_squared()>gap*gap

func foreground() -> void:
	# Keep the fork solid during the crouch lesson, but clear branches
	# between the orbit camera and the archer when he has passed them.
	roots.set_shader_parameter("archer",w.hero.position+Vector3.UP*1.24)
	if w.paths.sapling:screen_tree(sapling)
	for i in w.paths.remaining:screen_tree(branches[i])

func reset() -> void:
	first_steps=0
	shadow=.0
	w.district.grade.set_shader_parameter("dread",.0)
	choice=1.
	w.view.shoulder_side=1.
	minute=-1.
	warning.stop()
	for fragment in burst:fragment.hide()
	falling=null
	sapling.visible=w.paths.sapling
	sapling.position.y=.0
	sapling.rotation=Vector3(.0,-.61,-.043)
	for i in 2:
		branches[i].rotation=Vector3(.0,i*2.23,.093-i*.221)
		branches[i].position.y=.0
		branches[i].visible=i<w.paths.remaining
	brace_until=-1.
	counter_hit=false
	past=Vector3.INF

func sound_step(lane:int) -> void:
	# Use the same side and pulse as the visible subtitle and ground cue.
	warning.position=w.size*Vector2(.5+.422*lane,.5)
	warning.pitch_scale=.77+lane*.14
	warning.play()

# Feed the same short-lived ground events as a footfall. The strike
# off the bank and an unseen foot disturb real leaf litter at that point.
func disturb(spot:Vector3,direction:float,weight:float) -> void:
	var mark=w.district.footfalls
	var i:int=mark.cursor
	mark.mesh.show()
	mark.awake=true
	mark.batch.set_instance_transform(i,Transform3D(Basis(Vector3.UP,direction),spot))
	mark.batch.set_instance_custom_data(i,Color(mark.time,weight,1.,float(step_count%2)))
	mark.batch.visible_instance_count=mini(mark.CAPACITY,mark.batch.visible_instance_count+1)
	mark.cursor=(i+1)%mark.CAPACITY
	mark.end=mark.time+8.
	step_count+=1

func scatter(at:Vector3) -> void:
	grit=at
	minute=.0
	if grit.y<.3:
		for i in 6:disturb(Vector3(at.x,.014,at.z),TAU*i/6.,1.38)
	for shard in burst:
		shard.show()
		shard.position=grit

func chop(first:bool) -> void:
	if falling:falling.hide()
	elapsed=.0
	if first:
		falling=sapling
		w.paths.sapling=false
		axis=1.
	else:
		w.paths.remaining=maxi(0,w.paths.remaining-1)
		falling=branches[w.paths.remaining]
		axis=-1.
	falling.show()
	w.fx("promise-timbers",-4.,.78)

func effects(dt:float) -> void:
	kicked-=dt
	if w.leg==3 and w.phase=="windup" and kicked<=.0:
		var q:Vector3=w.battle.echo(w.battle.lane)
		var t:float=w.battle.age/w.battle.windup()
		var track:=Vector3(q.x+(.19 if step_count%2==0 else -.19),.016,q.z-2.21+2.21*t)
		disturb(track,.0,1.69)
		kicked=.154
	if falling:
		elapsed+=dt
		falling.rotation.z=axis*(.072+1.81*smoothstep(.0,.77,elapsed))
		falling.position.y=-2.4*smoothstep(.58,1.09,elapsed)
		if elapsed>1.09:
			falling.hide()
			falling.position.y=.0
			falling=null
	if minute<.0:return
	minute+=dt
	var t:=minute
	for i in burst.size():
		var shard:=burst[i]
		var angle:=i*2.4
		var amount:=1.78+1.28*cos(i*3.73)
		var v:=Vector3(sin(angle)*amount,.84+1.74*sin(i*.93),cos(angle)*amount)
		var at:=grit+v*t+Vector3.DOWN*(4.905*t*t)
		if at.y<-.1 or t>1.34:shard.hide()
		else:
			shard.position=at
			shard.rotate_y((4.+i)*dt)
	if minute>1.34:minute=-1.

func place_party() -> void:
	w.brother.position=Vector3(-1.26,0.,76.79) if w.leg==0 else Vector3(-4.7,0.,63.72)
	if w.leg>=5:w.brother.position=Vector3(-5.23,.0,54.79)
	w.brother.rotation.y=PI
	w.brother.show()
	w.brother.stop()
	if w.foe:position_visitors()
	reset()

func position_visitors() -> void:
	w.sage.position=Vector3(3.71,0.,74.12) if w.leg<5 else Vector3(1.84,.0,58.11)
	w.sage.rotation.y=PI
	w.foe.position=w.battle.RIDGE
	w.foe.rotation.y=.0
	w.sage.show()
	w.foe.hide()
	w.sage.stop()

func party(dt:float) -> void:
	var brother=w.brother
	var destination:=Vector3(-4.7,0.,63.72)
	if w.leg==0:
		if w.phase=="approach":
			# Lakshmana takes the open strip between the fig and arch.
			var approach_z:float=maxf(64.55,w.hero.position.z-1.21)
			var turn:=smoothstep(69.25,71.38,brother.position.z)
			destination=Vector3(lerpf(-3.72,-1.26,turn),.0,approach_z)
			if w.first_string.active:destination=brother.position
		else:destination=Vector3(-5.62,.0,63.46)
	elif w.phase=="counter":
		# Follow her actual flank. Either bank can be the last throwing site.
		destination=w.foe.position+Vector3(-signf(w.foe.position.x)*.74,.0,1.03)
	elif w.shower.active:
		destination=w.shower.partner_to
	elif w.leg==2:
		destination=Vector3(-4.31,.0,59.82)
	elif w.leg==3:
		destination=Vector3(-3.01,.0,51.37)
	elif w.leg>=4:destination=Vector3(-5.01,.0,54.75)
	var d:Vector3=destination-brother.position
	var velocity:=d.normalized()*minf(5.91 if w.phase=="counter" else 4.67,d.length()*4.)
	if w.phase=="counter" and d.length()<.39:
		if not counter_hit:
			counter_hit=true
			brother.stop()
			w.fx("promise-peg",-7.,1.19)
			scatter(w.foe.position+Vector3(0.,2.99,.33))
		var turn:Vector3=w.foe.position-brother.position
		brother.rotation.y=atan2(turn.x,turn.z)
		brother.acting("promise/Protect",dt,1.29+w.battle.age*.46,w.clock,{},.0,"resolve",w.foe.position+Vector3.UP*2.)
	elif w.clock<brace_until:
		brother.acting("promise/Protect",dt,.43+w.clock-brace_until+1.,w.clock,{},.0,"resolve",w.foe.position)
	else:
		var look:Vector3=w.foe.position if w.foe else w.battle.RIDGE
		brother.walk(velocity,dt,w.paths.LIMITS,w.clock,{},.0,look+Vector3.UP*2.)
	if not w.sage:
		w.paths.bodies=PackedVector2Array([Vector2(brother.position.x,brother.position.z)])
		return
	var sage=w.sage
	var next:=Vector3(3.71,0.,74.12) if w.leg==0 else Vector3(1.95,0.,73.6)
	if w.leg>=5:next=Vector3(1.84 if w.phase=="lesson" else 4.93,0.,58.11)
	var towards:Vector3=next-sage.position
	sage.walk(towards.normalized()*minf(1.49,towards.length()*2.3),dt,w.paths.LIMITS,w.clock,{},.0,w.hero.position+Vector3.UP*1.52)
	w.paths.bodies=PackedVector2Array([Vector2(brother.position.x,brother.position.z),Vector2(sage.position.x,sage.position.z)])

func hand() -> Vector3:
	var palm:Vector3=w.foe.palm(w.leg>=2)
	return palm+Vector3.UP*.19+Vector3.BACK*.21

func forest_answer(dt:float) -> void:
	var age:float=w.battle.age
	var darkness:=.0
	if w.phase=="answer":
		darkness=.79*smoothstep(.04,.93,age)*(1.-.44*smoothstep(1.21,3.22,age))
		# Loose leaves carry the sound from the trees to the ridge.
		# The last pulse lands under her planted foot before the heave.
		for i in 3:
			if i!=first_steps or age<[.29,.91,1.83][i]:continue
			first_steps+=1
			var p:Vector3=w.battle.RIDGE+Vector3([-.9,.66,-.37][i],.02,[-3.5,-2.2,.38][i])
			for n in 7:disturb(p,TAU*n/7.,1.46)
			w.fx("promise-timbers" if i==0 else "stone-step",-13.+3.*i,.58+i*.06)
			if i==2:
				w.fx("promise-tumble",-10.,.63)
				brace_until=w.clock+.77
		w.foe.position=w.battle.RIDGE+Vector3.FORWARD*2.15*(1.-smoothstep(.93,w.battle.HEAVE,age))
	elif w.leg==0 and w.phase=="flight":darkness=.44
	if darkness==shadow:return
	shadow=move_toward(shadow,darkness,dt*1.75)
	w.district.grade.set_shader_parameter("dread",shadow)

func foe_pose(dt:float) -> void:
	var foe=w.foe
	if w.leg==0 or shadow>.0:forest_answer(dt)
	foe.visible=w.phase in ["counter","charge","fall"] or (w.leg in [1,2] and w.phase!="down")
	if w.leg==0:foe.visible=(w.phase=="answer" and w.battle.age>=w.battle.EMERGE) or w.phase in ["flight","answer_end"]
	if not foe.visible:return
	var point:Vector3=w.hero.position+Vector3.UP*1.4
	if w.battle.protect:point=w.brother.position+Vector3.UP*1.3
	var d:Vector3=point-foe.position
	var yaw:=atan2(d.x,d.z)
	foe.rotation.y=lerp_angle(foe.rotation.y,yaw,1.-exp(-8.*dt))
	var age:float=w.battle.age
	var clip:="promise/Protect"
	var time:=.65+age*.53
	if w.shower.active and w.shower.relay in [w.shower.LIFT,w.shower.AIR]:
		clip="promise/Raise"
		time=.28+1.137*clampf(w.shower.age/maxf(.01,w.shower.tell),.0,1.) if w.shower.relay==w.shower.LIFT else 1.417+w.shower.age
	elif w.phase=="answer" and age<w.battle.HEAVE:
		clip="regent/PacePiper"
		time=(age-w.battle.EMERGE)*.76
	elif w.phase in ["answer","windup"]:
		clip="promise/Raise"
		var begin:float=w.battle.HEAVE if w.phase=="answer" else .0
		time=.28+1.137*clampf((age-begin)/maxf(.01,w.battle.windup()-begin),.0,1.)
	elif w.phase=="flight":
		clip="promise/Raise"
		time=1.417+age
	elif w.phase in ["charge","shift"]:
		clip="regent/PacePiper"
		if past.is_finite():stride+=past.distance_to(foe.position)*.31
		time=stride
	elif w.phase=="exposed":
		clip="promise/Balance"
		time=.24+age*.41
	elif w.phase=="fall":
		clip="promise/Protect"
		time=.84+age*.53
		var tilt:=-1.526*smoothstep(.06,.87,age)
		foe.rotation.x=tilt
		foe.position.y=.36*smoothstep(.06,.9,age)
	past=foe.position
	foe.acting(clip,dt,time,w.clock,{},.0,"resolve",point,true)
	guard.update(2 if w.phase=="counter" else clampi(w.leg-1,0,2))
	if w.phase in ["windup","answer"] and w.leg!=3:w.flight.put_stone(hand())
	if w.shower.active:w.shower.pose(w)

func actors(dt:float) -> void:
	if w.foe:foe_pose(dt)
	party(dt)
	effects(dt)
	for id in w.view.actors:
		var visible:bool=w.view.actors[id].visible
		if w.view.quality==0:w.view.shadow_planes[id].visible=visible
		if visible:w.view.sync_shadow(id)
