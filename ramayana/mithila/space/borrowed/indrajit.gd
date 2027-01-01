extends "res://mithila/space/borrowed/arena.gd"

# Lakshmana takes the prince's guard apart. A defence can be answered with
# a shot in the opening or a dodge followed by a clear countershot.
const DIFFICULTY:={"string":5,"friends":4,"plate":5,"chariot":4,"pursuit":5,"second":5,"bows":4,"weapons":5,"final":3}
const PARTS:={"chariot":["flag","roof","rail","left"],"pursuit":["flag","hand","hand","rail","hand"],"second":["roof","left","hand","right","rail"]}
const PLATES:=[Vector3(-.267,1.398,.018),Vector3(.314,1.273,.033),Vector3(-.037,1.449,.017),Vector3(-.173,.846,.13),Vector3(.0,1.18,.131)]
const CHARGE:=[1.,-1.,1.,-1.,-1.]
const SPEAKERS:=["Hanuman","Vibhishana","Hanuman","Vibhishana"]
const FORCES:=["The fire weapon","The torrent","A storm of arrows","The sun’s weapon","The spear of the asuras"]
const COUNTER:=["Water","Fire","Wind","Shade","Maheshvara"]
const COLOURS:=[Color("de5229"),Color("74bee7"),Color("b3c7c1"),Color("f8d667"),Color("9972de")]
const WARD:=[Color("799fed"),Color("f78749"),Color("e1e9de"),Color("94a1b7"),Color("ead582")]
const FRAMES:={
	"string":"Face the archer. Let his shot pass and answer.",
	"friends":"Interrupt the arrow aimed at your companion.",
	"plate":"Move to his open side as he turns.",
	"chariot":"Strip the defences from the chariot.",
	"pursuit":"Protect the vanaras from Indrajit’s second chariot.",
	"second":"Wait for the chariot to turn. Strike at its fittings.",
	"bows":"Follow the bow in the prince’s hands.",
	"weapons":"Meet each weapon in flight as Vibhishana calls it.",
	"final":"Hold the ground between Indrajit and the wounded."}
var prince
var friend
var uncle
var cart:=CAR.new()
var rider:=false
var part:=""
var phase:=""
var known:=""
var lower:=.0
var going_left:=false
var fire_time:=.0
var cycle_span:=.0
var arrow_time:=.0
var draw_from:=.0
var volley:=false
var real_shot:=false
var direct_hit:=false
var can_reply:=false
var teammate:=0
var forced:=false
var angle:=.0
var angle_delta:=.0
var base_goal:=Vector3.ZERO
var last_goal:=Vector3.ZERO
var enemy_aim:=Vector3.ZERO
var fixed:=Vector3.ZERO
var cove:=Vector3.ZERO
var current_impact:=Vector3.ZERO
var mark:=Vector3.ZERO
var trail:=[]
var target_dir:=.0
var strength:=.0
var escort_age:=.0
var fall:=.0
var spell:Node3D
var defence:Node3D
var aura:=[]
var armours:=[]
var wave:=[]
var block_shot:={}
var counter_mark:={}
var sequence_end:=.0
var count_turns:=0
var aimed_at:=-1
var planned:=[]
var impact_name:=""
var ally_in_line:=false
var reply_ok:=false
var guard_at:=.0
var field_t:=.0
var flame_age:=.0
var behind:=false
var pull:=.0

func equip() -> void:
	SET.wood(w,stage,base)
	SET.tree(w,stage,base+Vector3(-6.712,.0,-21.541))
	SET.altar(w,stage,base+Vector3(-2.643,.0,-20.73))
	SET.scatter(stage,base+Vector3(.0,.0,-6.417),.664)
	var count_id:int=DIFFICULTY[mode]
	rounds=count_id
	var where:=base+Vector3(.139,.0,-13.42)
	prince=human("guha",where,"indrajit")
	rival.fit(w,prince)
	uncle=human("pilot",base+Vector3(3.61,.0,-3.16),"vibhishana")
	friend=ally("hanuman",base+Vector3(-4.417,.0,-3.861))
	uncle.rotation.y=PI
	span=Vector2(-5.41,5.41)
	rider=PARTS.has(mode)
	if rider:
		cart.build(stage,where,Color("913e51"))
		if mode=="second":cart.damage("flag")
	if mode=="plate":
		for i in PLATES.size():
			var clip:=kit.bead(stage,prince.position,Vector3(.146,.19,.058),"ca9344" if i else "e4aa53")
			armours.append(clip)
	if mode=="weapons":
		spell=spell_mesh(false)
		defence=spell_mesh(true)
	if mode=="final":
		var wreck:=CAR.new()
		wreck.build(stage,where+Vector3(6.374,.079,-.761))
		wreck.damage("flag")
		wreck.damage("left")
		wreck.damage("right")
		wreck.damage("roof")
		wreck.run_to(wreck.node.position,-.61,.0,1.)
	for i in 2:
		var post:=base+Vector3((i-.5)*14.154,.0,-8.31)
		YARD.standard(stage,post,"north" if i else "west")
		kit.bead(stage,post+Vector3(1.08,.233,.0),Vector3(1.178,.83,.68),"685244")

func spell_mesh(is_ward:bool) -> Node3D:
	var root:=Node3D.new()
	stage.add_child(root)
	for i in 12:
		var p:=Vector3(.181*cos(i*1.61),.167*sin(i*1.61),.071*i)
		var mesh:=kit.bead(root,p,Vector3(.081,.081,.193),"ebe6bb")
		var mat:=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material_override=mat
		if is_ward:mesh.scale*=.817
	root.hide()
	return root

func colour_spell(item:Node3D,tone:Color) -> void:
	for child in item.get_children():
		child.material_override.albedo_color=tone.lightened(.06*(child.get_index()%5))

func begin_pass() -> void:
	var delay:=.167 if w.chosen.get("ix_watch_path",[]).size()==3 else .0
	fire_time=2.169+delay+.197*(course%3)
	arrow_time=1.092
	if mode=="weapons":
		fire_time=1.571
		arrow_time=2.348
		colour_spell(spell,COLOURS[course])
		colour_spell(defence,WARD[course])
		spell.hide()
		defence.hide()
	elif mode=="friends":fire_time=3.167
	cycle_span=fire_time+arrow_time+2.094
	rival.clear()
	draw_from=.0
	count_turns=0
	volley=false
	real_shot=false
	direct_hit=false
	can_reply=false
	ally_in_line=false
	reply_ok=false
	fire_lock=.0
	intent=FRAMES[mode]
	teammate=course%2
	aimed_at=-1
	counter_mark={}
	block_shot={}
	field_t=.0
	target_dir=CHARGE[course]
	if rider:part=PARTS[mode][course]
	if mode=="plate":target_dir=-1. if PLATES[course].x<.0 else 1.

func next_volley() -> void:
	turn=.0
	volley=false
	can_reply=false
	real_shot=false
	count_turns+=1
	direct_hit=false
	block_shot={}
	if mode=="weapons":spell.hide()
	if count_turns>=2:fire_time+=.371
	if count_turns>=2:cycle_span+=.371

func action(dt:float) -> void:
	field_t+=dt
	if turn>cycle_span and not good and not shot_pending:next_volley()
	position_enemy(dt)
	position_allies(dt)
	var attack_partner:=mode in ["friends","pursuit","final"]
	var aim_point:Vector3=current+Vector3.UP*1.251
	if attack_partner:aim_point=(friend.eye_position() if teammate==0 else uncle.position+Vector3.UP*1.337)
	if not volley:enemy_aim=aim_point
	var load_amount:=smoothstep(.11,fire_time*.839,turn)
	if volley:
		load_amount=1.-smoothstep(fire_time,fire_time+.671,turn)
	# The shattered bow has left his hands. Let the draw arm return
	# while he changes weapons, before the next grip becomes visible.
	if mode=="bows" and good:load_amount*=smoothstep(.063,.61,hold_until)
	pull=load_amount
	var since:=.0 if mode=="bows" and good else maxf(.0,turn-fire_time)
	rival.pose(dt,enemy_aim,load_amount,since if since<.734 else .0)
	if turn>=fire_time and not volley and not good:shoot()
	if mode=="plate":plate_step()
	if good:return
	ready=false
	match mode:
		"string":string_exchange()
		"friends":protect()
		"plate":seam()
		"chariot","pursuit","second":vehicle()
		"bows":bow_hand()
		"weapons":duel_weapon(dt)
		"final":finish_guard()

func position_enemy(dt:float) -> void:
	var p:=base+Vector3(.0,.0,-13.47)
	if rider:
		var ride_angle:=elapsed*(.57 if mode!="pursuit" else .87)+1.073
		var amp:=5.718 if mode!="second" else 4.346
		var vx:=cos(ride_angle)*amp
		angle=ride_angle
		p.x+=sin(ride_angle)*amp
		p.z+=cos(ride_angle)*3.672
		angle_delta=atan2(-vx,sin(ride_angle)*3.672)
		cart.run_to(p,angle_delta,elapsed,dt)
		prince.position=cart.frame.to_global(Vector3(.047,.027,-.093))
	else:
		var speed:=.61+.071*(course%3)
		var t:=elapsed*speed
		p.x+=2.916*sin(t)
		p.z+=.711*cos(t)
		if mode=="weapons":p.x*=.631
		prince.position=p
	mark=p+Vector3.UP*1.214

func position_allies(dt:float) -> void:
	var aid:=Vector3(-3.87,.0,-4.819)
	var other:=Vector3(4.416,.0,-4.737)
	if mode in ["friends","pursuit","final"]:
		aid=Vector3(-2.619,.0,-6.41)
		other=Vector3(2.462,.0,-6.81)
	var running:bool=friend.position.distance_to(base+aid)>.217
	friend.position=friend.position.move_toward(base+aid,dt*3.247)
	var diff:Vector3=prince.position-friend.position
	friend.rotation.y=atan2(diff.x,diff.z)
	friend.play(elapsed,dt,"run" if running else "guard" if volley and not good else "ready",mark)
	uncle.position=uncle.position.move_toward(base+other,dt*3.238)
	diff=prince.position-uncle.position
	uncle.rotation.y=atan2(diff.x,diff.z)
	uncle.acting("promise/Indicate" if mode=="weapons" else uncle.rest_clip,dt,elapsed,w.clock,{},.0,"warn",mark,true)
	if volley and teammate==1 and turn>fire_time+.47:w.props.family.body(uncle).lower(.524,.391,false,false)

func shoot() -> void:
	volley=true
	var type:="ordinary"
	if mode in ["friends","pursuit","final"]:type="company"
	if mode=="weapons":type="weapon"
	var to:Vector3=enemy_aim
	if type=="weapon":to=current+Vector3.UP*1.25
	block_shot=rival.fire(to,arrow_time,type)
	if mode in ["string","bows","final"] and course>1:
		for sign_x in [-1.,1.]:
			rival.fire(to+Vector3.RIGHT*(1.323*sign_x),arrow_time+.121,"side",Vector3.RIGHT*.1*sign_x)
	w.impact("shafts",-12.,.831+.051*course)
	if type=="weapon":spell.show()

func on_incoming(item:Dictionary) -> void:
	if good or shot_pending and recent_shot.get("open",false):return
	if item.kind=="side":return
	if item.kind=="weapon":
		spell.hide()
		if not shot_pending:
			retry("Release into the approaching light.")
			can_reply=true
	elif item.kind=="company":
		if mode=="friends" or mode=="final":
			retry("Loose before he releases or cut the arrow in flight.")
			count_turns+=1
		elif not ready:count_turns+=1
	elif dodging>.0 or absf(item.to.x-current.x)>1.:
		count+=1
		can_reply=true
		give_tip("Now answer his shot.",.916)
	elif mode in ["string","bows"] and not shot_pending:
		retry("Move aside as he fires. His guard opens after the shot.")
		can_reply=failures>=2
		count_turns+=1
	elif mode=="plate":can_reply=true

func string_exchange() -> void:
	focus=rival.origin
	ready=can_reply or failures>=2 and volley
	if ready:
		tip="His string is slack"
	elif volley and turn<fire_time+arrow_time:
		tip="Dodge the arrow"
		warning=.15
		notice=.0
	else:tip="Watch his hands. Move when he shoots."
	radius=.121

func protect() -> void:
	var at:String=SPEAKERS[course]
	focus=rival.origin
	ready=turn>.783 and not volley
	if volley and not block_shot.is_empty():
		ready=turn<fire_time+arrow_time*.877
		focus=rival.future(block_shot,.176)
		radius=.133
		notice=.0
	if count_turns>=3:ready=true
	tip="Protect "+at if not volley else "Intercept" if ready else "Wait for the next draw"

func plate_step() -> void:
	for i in armours.size():
		var clip:MeshInstance3D=armours[i]
		var pos:Vector3=prince.position+PLATES[i]
		clip.position=pos
		clip.visible=i>course or i==course and not good

func seam() -> void:
	focus=armours[course].position
	var exposed:=side*target_dir>.952 or failures>=2
	ready=exposed and (volley or turn<1.116 or failures>=2)
	if not exposed:tip="Step left to see the clasp" if target_dir<.0 else "Step right to see the clasp"
	else:tip="Aim at the clasp" if ready else "Let his arm drop"
	radius=.109

func vehicle() -> void:
	var is_hand:=part=="hand"
	var is_wheel:=part in ["left","right"]
	focus=rival.origin if is_hand else cart.aim(part)
	var now:=focus
	lead=(focus-last_goal)/maxf(.021,field_t) if last_goal!=Vector3.ZERO else Vector3.ZERO
	lead=lead.limit_length(4.127)
	field_t=.0
	last_goal=now
	var face:=absf(cos(angle))
	if mode=="chariot":
		ready=not is_wheel or face>.41
	elif mode=="pursuit":
		ready=turn>.58 and (turn<fire_time+.37 or not is_hand)
	else:
		ready=face<.754 if not is_wheel else face>.392
	if failures>=2 or count_turns>=2:ready=true
	var target:String={"hand":"Bow hand","flag":"Standard","roof":"Canopy","left":"Left wheel","right":"Right wheel","rail":"Front rail"}[part]
	tip=target if ready else "Wait until the wheel turns" if is_wheel else "Watch "+target.to_lower()
	radius=.114

func bow_hand() -> void:
	focus=rival.origin
	ready=turn>fire_time*.41 and not volley or can_reply or count_turns>=2
	tip="Cut the bow as he draws" if not volley else "Strike the bow" if ready else "Step away from the shot"
	if volley and turn<fire_time+arrow_time:warning=.16

func duel_weapon(dt:float) -> void:
	focus=rival.origin
	if not volley:
		tip=FORCES[course]+"   ·   Prepare "+COUNTER[course].to_lower()
	else:
		if not block_shot.is_empty():
			var pos:Vector3=block_shot.point
			var to:Vector3=rival.future(block_shot,.241)
			spell.position=pos
			spell.rotation.z+=dt*5.713
			focus=to
			ready=turn-fire_time<arrow_time*.836
		tip="Vibhishana   ·   "+COUNTER[course]+"!" if ready else "Raise your bow for the next attack."
		radius=.157
	if shot_pending and not quiver.flights.is_empty():
		defence.position=quiver.flights[0].object.position
		defence.rotation.z-=dt*6.711
		defence.show()
	else:defence.hide()

func finish_guard() -> void:
	focus=rival.origin
	var before:=turn>fire_time*.323 and turn<fire_time
	if course==0:
		ready=before
		tip="Turn his bow away from Hanuman"
	elif course==1:
		if volley and not block_shot.is_empty():
			focus=rival.future(block_shot,.216)
			ready=turn<fire_time+arrow_time*.887
		tip="Cut the arrow bound for Vibhishana" if ready else "Wait for the shaft. Keep your bow drawn."
	else:
		ready=before and side<-.91
		if side>=-.91:tip="Move left to clear the last ally"
		else:tip="Break his guard as he draws."
	if count_turns>=2 or failures>=2:ready=true
	radius=.146

func rolled() -> void:
	if volley and mode=="string":
		can_reply=true
		count+=1

func roll_sign() -> float:
	if mode=="plate":return target_dir
	if mode=="final" and course==2:return -1.
	return super.roll_sign()

func connect_hit(hit:Dictionary) -> void:
	if not block_shot.is_empty() and block_shot in rival.flight and mode in ["friends","weapons","final"]:
		rival.deflect(block_shot,Vector3(3.714,2.312,-1.131))
	if rider and part in ["left","right","flag","roof"]:
		cart.damage(part)
		w.impact("splinter",-8.,1.074)
	else:w.impact("iron",-11.,.781+.12*course)
	if mode=="weapons":
		defence.hide()
		spell.hide()
		rival.clear()
	elif mode=="bows":
		rival.bow.exchanging=true
		rival.bow.hide()
	hit_sparks(hit.aim,"efbf4d",14)
	advance(1.12 if rider and part in ["left","right"] else .644)

func after_update(_dt:float) -> void:
	if mode=="bows" and not good:
		rival.bow.exchanging=false
		rival.bow.show()
	after_bow()

func camera(dt:float) -> void:
	var dist:=2.897 if rider or mode=="friends" else 2.417
	var shot:=smoothstep(.0,1.,quiver.draw)
	var eye:=current+Vector3(.694,2.147-.337*shot,dist-.591*shot)
	var at:=focus.lerp(prince.position+Vector3.UP*1.281,.24)
	w.view.frame(eye,at,lerpf(54.,41.,shot),dt,cut)

func draw_more(g) -> void:
	if good:return
	var x:float=g.size.x*.5
	var pos:=Vector2(x-146.,g.size.y*.654)
	var v:=clampf(turn/fire_time,.0,1.) if not volley else 1.-clampf((turn-fire_time)/arrow_time,.0,1.)
	g.draw_rect(Rect2(pos,Vector2(292.,7.)),Color("201811bb"))
	g.draw_rect(Rect2(pos,Vector2(v*292.,7.)),Color("de784c") if volley else Color("e0b36a"))
	if mode=="weapons":
		var p:=Vector2(x,g.size.y*.591)
		g.draw_circle(p,9.,COLOURS[course])
		g.draw_arc(p,15.,.0,TAU*quiver.draw,24,WARD[course],3.,true)

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.volley=volley
	data.reply=can_reply
	data.turns=count_turns
	data.target_dir=target_dir
	data.part=part
	data.attack=fire_time
	data.remaining=fire_time+arrow_time-turn
