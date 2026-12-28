extends RefCounted
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const ARROW=preload("res://scripts/arrow.gd")
const FOE:={"rescue":"guha","spear":"guha","grip":"guha","steel":"guha","intercept":"kaikeyi",
	"flank":"pilot","axle":"guha","club":"guha","commanders":"pilot","circuit":"guha","triple":"guha",
	"barrage":"warden","wheel":"warden","mace":"warden","tree":"warden","last":"warden"}
const CART:=["axle","circuit","wheel","barrage"]
const MASS:=["fourteen","flank","gandharva","storm","captains"]
var w
var stage:Node3D
var army
var wagon
var rider
var herd
var shots:Array[Node3D]=[]
var volley:MultiMeshInstance3D
var storm
var tool:Node3D
var sala
var enemy
var fighters:Array=[]
var defenders:Array=[]
var flags:Array[Node3D]=[]
var base:Vector3
var mode:String
var struggle:=preload("res://mithila/space/dandaka/struggle.gd").new()

func weapon(kind:String) -> Node3D:
	var g:=FORM.new()
	var bronze:=Color("e5b560")
	var timber:=Color("764627")
	var metal:=Color("bec7c8")
	if kind in ["mace","club"]:
		g.rod(Vector3.DOWN*.83,Vector3.UP*1.32,.043,.069,timber)
		g.oval(Vector3.UP*1.217,Vector3(.31,.351,.31),bronze if kind=="mace" else metal)
		for i in 12:
			var rad:=Vector3(sin(i*PI/6.),.0,cos(i*PI/6.))
			g.rod(rad*.301+Vector3.UP*1.22,rad*.477+Vector3.UP*1.22,.084,.004,metal,6)
	else:
		g.rod(Vector3.DOWN*1.66,Vector3.UP*1.447,.029,.039,timber)
		for i in range(5):g.rod(Vector3.UP*(1.22+i*.047),Vector3.UP*(1.247+i*.047),.055,.055,bronze)
		g.rod(Vector3.UP*1.45,Vector3.UP*1.6,.036,.121,metal,6)
		g.rod(Vector3.UP*1.6,Vector3.UP*2.24,.121,.002,metal,6)
	return g.finish(stage)

func create(walk,kind:String,point:Vector3) -> void:
	w=walk
	base=point
	mode=kind
	stage=w.props.bundle(w.district.root,point)
	for id in w.view.actors:w.acting.showing(id,id==w.view.lead)
	if kind in FOE:
		enemy=w.view.actors[FOE[kind]]
		w.acting.showing(FOE[kind],true)
		enemy.stop()
		enemy.rotation.y=.0
	if kind in CART:
		wagon=preload("res://mithila/space/kosala/coach.gd").new()
		wagon.build(w.props)
		wagon.cart.reparent(stage,false)
		wagon.cart.rotation.y=PI*.5
		rider=preload("res://mithila/space/dandaka/chariot.gd").new()
		rider.set_up(self)
	if kind in MASS:
		army=preload("res://mithila/space/dandaka/formation.gd").new()
		var count:=7 if kind=="fourteen" else 6 if kind=="captains" else 15
		army.form(w,stage,count,2 if count<10 else 7,"captains" if kind=="captains" else "ChariotGuard")
	if kind=="spear":tool=weapon(kind)
	if kind=="tree":
		sala=preload("res://mithila/space/dandaka/sala.gd").new()
		tool=sala.build(w,stage)
	if kind in ["flank","commanders"]:
		for id in ["pilot","warden","ferryman"]:
			var person=w.view.actors[id]
			secondary(id,person)
			defenders.append(person)
			if kind=="commanders":person.studio_fit.assign(person,{"pilot":"mahakapala","warden":"sthulaksha","ferryman":"pramathi"}[id])
			var hand:=preload("res://mithila/space/dandaka/combatant.gd").new()
			hand.build(w,person,["trident","sword","axe"][fighters.size()] if kind=="commanders" else "bow",stage)
			fighters.append(hand)
	elif kind in ["circuit","triple","barrage","axle","wheel","club"]:
		var hand:=preload("res://mithila/space/dandaka/combatant.gd").new()
		hand.build(w,enemy,"bar" if kind=="club" else "bow",stage)
		fighters.append(hand)
	if kind=="antlers":
		herd=preload("res://mithila/space/dandaka/charge.gd").new()
		herd.build(self)
	if kind in ["rescue","intercept","grip"]:
		w.acting.showing("sita",true)
		if kind=="grip":w.acting.showing("lakshmana",true)
	for i in 3:
		var shot:=ARROW.new()
		stage.add_child(shot)
		shot.get_child(0).material_override=w.props.shafts
		shot.scale=Vector3(3.,3.,1.74)
		shot.hide()
		shots.append(shot)
	if army:
		make_volley()
		if mode in ["storm","gandharva"]:
			storm=preload("res://mithila/space/dandaka/volley.gd").new()
			storm.build(self)

func secondary(id:String,person) -> void:
	w.acting.showing(id,true)
	person.stop()
	person.rotation.y=.0

func make_volley() -> void:
	volley=MultiMeshInstance3D.new()
	stage.add_child(volley)
	volley.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	volley.material_override=w.props.shafts
	var mm:=MultiMesh.new()
	mm.mesh=shots[0].get_child(0).mesh
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.instance_count=army.total if army.total<20 else 91 if w.view.quality==0 else 158
	volley.multimesh=mm
	volley.hide()

func release_flight(f:float) -> void:
	if not volley:return
	if storm:
		storm.blast(self,f)
		return
	volley.show()
	var g:=volley.multimesh
	for j in g.instance_count:
		var end:Vector3=army.stations[j%army.total]+army.root.position+Vector3.UP
		var t:=clampf(f*1.72-float(j%17)*.022,.0,1.)
		var start:Vector3=w.hero.position-base+Vector3.UP*1.49
		var p:=start.lerp(end,t)
		p.y+=sin(t*PI)*(1.+float(j%8)*.71)
		var axis:Vector3=end-start+Vector3.UP*cos(t*PI)*(3.+float(j%8)*2.)
		if t>=1.:p.y=-4.
		var facing:=Basis.looking_at(axis,Vector3.UP,true).scaled(Vector3(2.41,2.41,1.27))
		g.set_instance_transform(j,Transform3D(facing,p))
	army.fallen=maxf(army.fallen,(f-.31)*1.61)
	army.advance(.0,.0)
	army.root.position.z-=12.9

func opponent(who,at:Vector3,dt:float,age:float,attack:float,charge:=false) -> void:
	who.position=base+at
	var direction_to:Vector3=w.hero.position-who.position
	who.rotation.y=atan2(direction_to.x,direction_to.z)
	var clip:String=who.pace_clip if charge else "promise/Indicate" if attack>.26 else "promise/Study"
	if not who.player.has_animation(clip):clip=who.rest_clip
	who.acting(clip,dt,age*1.55 if charge else attack*1.92,w.clock,{},.0,"resolve",w.hero.eye_position(),true)
	w.view.sync_shadow(who.name.to_lower())

func animate(dt:float,age:float,attack:float,index:int,aim_x:float) -> Vector3:
	var target:=Vector3(0,1.18,-9.3)
	if army:
		target=army.order(mode,index,attack,aim_x,dt)
		if storm and index==2:
			# One arrow crosses this point as it becomes the full flight.
			target=Vector3(.13*sin(attack*PI),2.39,-6.37)
	if rider:
		target=rider.follow(self,dt,attack,index,aim_x)
	elif mode=="antlers":
		target=herd.chase(self,dt,attack,index,aim_x)
	elif mode=="vines":
		target=w.props.snag.mark(index)-base
	elif enemy:
		var point:=Vector3(.0,.0,-7.9)
		var charge:=mode in ["club","flank","commanders","last"]
		if charge:point.z+=attack*5.28
		if mode=="intercept":point=Vector3(3.7-attack*6.73,.0,-4.)
		if mode=="grip":point.z=-3.65
		if mode=="spear":point.z=-7.2+attack*2.66
		if mode=="rescue":point.z=-9.
		if mode in ["flank","commanders"]:
			enemy=defenders[index]
			for i in defenders.size():
				var active:=i==index
				var actor=defenders[i]
				var pos:=Vector3(-3.41+i*3.41,.0,-9.41+.342*sin(age+i))
				if active:
					var reach:float=[4.33,5.83,6.08][i] if mode=="commanders" else 1.81
					pos.z+=attack*reach
					pos.x=lerpf(pos.x,aim_x,smoothstep(.25,.82,attack)*.63)
					point=pos
				actor.visible=i>=index
				if actor.visible:opponent(actor,pos,dt,age,attack if active else .0,active)
				fighters[i].arm(dt,age,attack,active)
		else:
			opponent(enemy,point,dt,age,attack,charge)
			if mode in ["grip","rescue","spear"]:
				enemy.rotation.y=.061*sin(age*1.73)
				enemy.rotation.x=.021*sin(age*3.42)-.04*attack
		target=point+Vector3.UP*(2.49 if mode in ["spear","rescue"] else 1.247)
		if mode in ["rescue","grip","intercept"]:
			var captive=w.view.actors.sita
			var pos:=point+Vector3(-1.,.69,.47) if mode=="rescue" else Vector3(-2.73,.0,-4.41)
			captive.position=base+pos
			captive.rotation.y=1.1
			captive.acting("promise/HearCall",dt,age,w.clock,{},.0,"alarm",enemy.eye_position(),true)
			if mode=="grip":
				for id in ["rama","lakshmana"]:
					var who=w.view.actors[id]
					var clip:String="promise/Protect" if who.player.has_animation("promise/Protect") else who.rest_clip
					who.acting(clip,dt,age,w.clock,{},.0,"resolve",enemy.eye_position(),true)
				target=struggle.brothers(w,enemy,age,attack,index)-base
			elif mode=="intercept":target=Vector3(-.74,1.,-3.95)
			else:
				struggle.seize(w,enemy,age,attack)
				target.x=.62
		if mode=="tree":target=sala.pose(enemy,age,index,attack,base+Vector3.RIGHT*aim_x)-base
		if mode=="spear":target=struggle.spear(w,enemy,tool,age,attack)-base
	if fighters.size()==1 and not (rider and rider.shaft_down):
		fighters[0].arm(dt,age,attack,true)
		if rider:target=rider.aim_at(self)
	if rider:rider.observe(self,base+target,dt)
	for i in shots.size():
		var shaft:Node3D=shots[i]
		shaft.visible=mode!="barrage" and not (rider and (rider.shaft_down or rider.current=="charge")) and mode not in ["fourteen","captains","intercept","grip","rescue","vines","club","mace","tree","spear","antlers","commanders","last"] and attack>.54 and (i==0 or mode in ["triple","circuit","barrage"])
		if shaft.visible:
			var width:=2.31 if mode=="barrage" and index==2 else 1.43
			var end:=Vector3(aim_x+(width if i==1 else -width if i==2 else .0),1.12,.0)
			var start:=target+Vector3(i*.12,.16,.0)
			if not fighters.is_empty():
				var archer=fighters[index] if fighters.size()>1 else fighters[0]
				if archer.kind=="bow":start=archer.weapon_tip-base
			if rider and rider.wreck:
				rider.wreck.incoming(self,shaft,i,attack,start,end)
				continue
			shaft.position=start.lerp(end,smoothstep(.54,1.,attack))
			shaft.basis=Basis.looking_at(end-start,Vector3.UP,true).scaled(Vector3(3.7,3.7,1.74))
	return target+base

func release_grip(f:float,age:float) -> void:
	var drop:=smoothstep(.0,.87,f)
	if mode=="grip":
		struggle.brothers(w,enemy,age,1.,1,drop)
		enemy.rotation.x=.41*drop
	else:
		struggle.seize(w,enemy,age,.18,drop)
		enemy.rotation.x=-.089*sin(PI*f)

func clear() -> void:
	w.props.hands.restore()
	for fighter in fighters:fighter.clear()
	if mode=="commanders" and defenders.size()==3 and is_instance_valid(defenders[1]):
		defenders[1].studio_fit.assign(defenders[1],"khara")
	stage.queue_free()
