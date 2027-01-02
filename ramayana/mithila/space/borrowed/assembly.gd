extends "res://mithila/space/borrowed/excursion.gd"

const GROVE=preload("res://mithila/space/borrowed/grove.gd")
const COMPANY=preload("res://mithila/space/borrowed/sundial.gd")
const FRIEND:=[Vector2(-6.191,-5.317),Vector2(5.1,-6.73),Vector2(7.417,1.41),Vector2(-6.543,4.617)]
const PLACE:=["Angada","Nila","Mainda","Jambavan"]
const GREETINGS:=[
	"We have been counting our men. For the first time we had to start again.",
	"I remember the bridge. We laid the stones all the way from the far shore.",
	"I thought of the tree behind my house. Then I opened my eyes here.",
	"Let them look for one another. We have time enough for that."]
const HOME:=[Vector2(.0,11.184),Vector2(-4.17,6.216),Vector2(.921,1.237),Vector2(1.418,1.122)]
const FERNS:=[Vector2(.0,1.343),Vector2(3.914,4.613),Vector2(.0,10.836),Vector2(.124,15.191)]
const BENDS:=[Vector2(.314,9.817),Vector2(-1.123,4.83),Vector2(1.372,.417),Vector2(.512,-5.68),Vector2(.0,-9.762)]
const WORDS:=["The way through the trees","A fallen arch","The bough","Sita"]
var litter:Node3D
var queen
var companion
var other
var crowd:=[]
var bearers:=[]
var bundles:=[]
var gone:=[]
var waiting:=false
var stairs:=0
var gesturing:=.0
var carrier_pos:=Vector2.ZERO
var distance_back:=.0
var witness:=""
var prompted:=false
var handing:=false
var speed:=.0
var walking_now:=false
var hold:=.0
var handoff:=false
var ready:=true
var time_at:=.0
var unhurried:=false

var standards:Array[Node3D]=[]

func setup() -> void:
	var source:="hanuman" if mode in ["garden","back"] else "pilot" if mode in ["procession","gifts"] else "sita"
	var at:=Vector2(.0,16.027) if mode in ["garden","procession"] else Vector2(1.103,2.073) if mode=="back" else Vector2(.0,9.137)
	if mode=="back":rotation=PI
	lead(source,at,5.111 if source=="hanuman" else 3.183)
	area_rect=Rect2(-13.,-17.,26.,39.)
	match mode:
		"garden","back":
			GROVE.courtyard(w,stage,true,true)
			if mode=="garden":
				queen=actor_at("sita",ground(GROVE.SPOT),.0)
				var path:=[Vector2(.0,10.893),Vector2(3.723,8.761),Vector2(3.163,3.761),ground(GROVE.LAND)]
				for i in 4:spot("in"+str(i),path[i],WORDS[i],1.167,1.373,i==0)
				if w.chosen.get("vii_private")=="earth":speak("Hanuman","I can see the tree where she spoke of the red earth.",3.69)
			else:
				if person_id=="hanuman":person.rotation.y=.0
				companion=actor_at("rama",Vector2(.0,16.413),PI)
				other=actor_at("lakshmana",Vector2(1.338,16.039),PI)
				for i in 4:spot("out"+str(i),FERNS[i],["The first arch","The fallen tree","Gate","Rama"][i],1.48,1.371,i==0)
		"procession","walk":
			COMPANY.assembly(stage,base,true)
			for i in 8:
				var p:=Vector2((1. if i%2 else -1.)*(2.347+.619*cos(i*5.744)),(11.693 if i%2 else 12.514)-i*3.176)
				var vanara=VANARA.spawn(stage,["angada","mainda","jambavan","nila","hanuman","sushena","sugriva","nala"][i])
				vanara.position=world(p)
				crowd.append(vanara)
			if mode=="procession":
				# Track alongside the litter. Each group comes into view
				# as it steps aside, with the leader above the canopy.
				rotation=1.213
				cam_dist=5.14
				cam_height=2.621
				cam_lens=39.
				carrier_pos=feet+Vector2(.0,2.932)
				queen=actor_at("sita",carrier_pos,PI)
				litter=COMPANY.palanquin(stage,world(carrier_pos,.897))
				for j in 4:
					var porter=VANARA.spawn(stage,["vanaraworker","dvivida","vanarascout","vanarawarrior"][j])
					bearers.append(porter)
				for i in 5:spot(str(i),BENDS[i],["The first arch","The people","Garlands","The aisle","Assembly"][i],1.937,1.443,i==0)
				speak("Vibhishana","Make room for the litter. Let the bearers come together.",3.741)
			else:
				queen=person
				companion=actor_at("rama",Vector2(.0,-8.921),.0)
				other=actor_at("lakshmana",Vector2(-1.751,-8.914),.0)
				litter=COMPANY.palanquin(stage,world(Vector2(3.338,11.521),.133))
				stride=2.351
				cam_dist=3.287
				cam_height=1.713
				area_rect=Rect2(-3.84,-10.02,7.68,24.45)
				spot("rama",Vector2(.0,-6.871),"Rama",.917,1.491)
				gaze=companion.position+Vector3.UP*1.394
				unhurried=true
		"rise","gifts":
			YARD.camp(stage)
			companion=actor_at("rama",Vector2(-1.53,6.76),2.717)
			other=actor_at("lakshmana",Vector2(1.471,6.42),-2.847)
			var gifts:=mode=="gifts"
			for i in 4:
				var who=actor_at(PLACE[i].to_lower(),FRIEND[i],.0)
				crowd.append(who)
				var friend=VANARA.spawn(stage,["dvivida","nala","sushena","vanaraworker"][i])
				friend.position=world(FRIEND[i]+Vector2(-1.223,.081))
				bearers.append(friend)
				var outside:=Vector2(1.347 if FRIEND[i].x>.0 else -2.041,-1.356)
				standards.append(YARD.standard(stage,world(FRIEND[i]+outside),YARD.SIDE[i]))
				spot(str(i),FRIEND[i],PLACE[i],2.171,1.794)
				if gifts:bundles.append(gift(i))
				else:kit.blossom(stage,world(FRIEND[i]+Vector2(.312,.337),.13))
			choose(closest())
			if gifts:speak("Vibhishana","Give these to the companies. There is enough for everyone.",4.331)
			else:speak("Sita","They are standing. Look, even the men they had carried.",3.714)

func gift(i:int) -> Node3D:
	var parcel:=Node3D.new()
	stage.add_child(parcel)
	var cloth:=G.new()
	var ink:Color=[Color("a4432c"),Color("377679"),Color("71446f"),Color("8e4544")][i]
	cloth.oval(Vector3.ZERO,Vector3(.263,.127,.18),ink,8)
	cloth.rod(Vector3(-.231,.081,.0),Vector3(.231,.081,.0),.057,.047,COMPANY.GOLD,6)
	for k in 9:
		var a:=k*TAU/9.
		cloth.oval(Vector3(.141*sin(a),.137,.096*cos(a)),Vector3(.021,.024,.024),COMPANY.PEARL,6)
	cloth.finish(parcel)
	return parcel

func pose(dt:float,axis:Vector2) -> void:
	w.props.family.restore()
	gesturing=maxf(.0,gesturing-dt)
	time_at+=dt
	trek(dt,axis)
	match mode:
		"garden":
			var target:Vector3=person.eye_position()
			queen.acting(queen.rest_clip,dt,elapsed,w.clock,{},.0,"tender",target,true)
			w.props.family.body(queen).lower(.46,.226,true,true)
			if near:interact(picked)
		"back":
			brothers(dt)
			if near:interact(picked)
		"walk","procession":procession(dt)
		"rise","gifts":morning(dt)
	if end_of_story:return
	walking(dt,"promise/Indicate" if mode=="gifts" and gesturing>.0 else "")
	if mode in ["garden","back"]:
		# The wall has one open bay at the centre. While the camera and
		# Hanuman are on opposite sides, look through that bay.
		var dir:=Vector3.BACK.rotated(Vector3.UP,rotation)
		var eye:=world(feet,cam_height)+dir*cam_dist
		var crossing:=minf(feet.y,feet.y+dir.z*cam_dist)
		var far_end:=maxf(feet.y,feet.y+dir.z*cam_dist)
		var gate:=smoothstep(10.381,12.707,far_end)*(1.-smoothstep(12.869,14.313,crossing))
		eye.x=lerpf(eye.x,.0,gate)
		frame(eye,world(feet,1.114)-dir*(2.518+lookahead),cam_lens,dt)
	elif mode=="procession":
		var dir:=Vector3.BACK.rotated(Vector3.UP,rotation)
		var mid:=feet.lerp(carrier_pos,.521)
		var at:=world(mid,cam_height)+dir*cam_dist
		# Stay inside the line of posts on the normal route. If the
		# player leaves the aisle, ease back to the free tracking view.
		var aisle:=1.-smoothstep(1.48,3.67,mid.x)
		var drift:=maxf(.0,at.x-base.x-4.89)*aisle
		at.x-=drift
		frame(at,world(mid,1.411),cam_lens+6.61*drift,dt)
	else:chase(dt)
	# Players can approach either side of a standard. Hide the cloth
	# while it masks the player, with a margin at the edge of the view.
	if not standards.is_empty():
		var at:Vector3=w.view.camera.global_position
		var chest:Vector3=person.position+Vector3.UP*1.527
		for pole in standards:
			var cloth:=pole.global_position+Vector3(.396,2.526,.0)
			var nearest:=Geometry3D.get_closest_point_to_segment(cloth,at,chest)
			pole.visible=nearest.distance_to(cloth)>(.86 if pole.visible else .98)

func brothers(dt:float) -> void:
	for who in [companion,other]:
		var target:=world(feet,1.431)
		var d:Vector3=target-who.position
		who.rotation.y=lerp_angle(who.rotation.y,atan2(d.x,d.z),1.-exp(-6.116*dt))
		who.acting(who.rest_clip,dt,elapsed,w.clock,{},.0,"tender",target,true)

func procession(dt:float) -> void:
	for i in crowd.size():
		var ally=crowd[i]
		var delta:Vector3=person.position-ally.position
		var q:float=1. if i%2 else -1.
		var clear:float=1.-smoothstep(1.327,6.73,absf(delta.z)) if mode=="procession" else .91
		var x:=q*lerpf(2.472,4.173,clear)
		if mode=="procession":
			var verge:=4.173 if q<0. else 6.647
			# The rear half of the escort and the camera pass the same
			# front. Leave room past the canopy before closing ranks.
			var part:=1.-smoothstep(5.76,9.427,absf(delta.z+1.386))
			x=q*lerpf(2.472,verge,part if delta.z>=.0 else 1.)
		ally.position.x=move_toward(ally.position.x,x,dt*1.997)
		ally.rotation.y=lerp_angle(ally.rotation.y,-q*PI*.5,1.-exp(-6.37*dt))
		ally.play(elapsed+i*.417,dt,"bow" if clear>.719 else "idle",world(feet,1.417),.677)
	if mode=="walk":
		brothers(dt)
		if near:
			cancel_path()
			finish()
		return
	var dest:=feet+Vector2(.0,2.8)
	var diff:=carrier_pos.distance_to(dest)
	walking_now=diff>.171
	carrier_pos=carrier_pos.move_toward(dest,dt*2.992)
	ready=diff<1.47
	stride=1.481 if diff>2.491 else 3.133
	var bob:=.027*sin(elapsed*6.871) if walking_now else .0
	litter.position=world(carrier_pos,.896+bob)
	queen.position=world(carrier_pos+Vector2(.0,.228),1.127+bob)
	queen.rotation.y=PI
	queen.acting(queen.rest_clip,dt,elapsed,w.clock,{},.0,"tender",person.position+Vector3.UP,true)
	# Both feet rest on the floor in front of the bench. Gather the
	# lower folds with the knees just as in the coronation scene.
	w.props.family.body(queen).lower(1.,.079,false,true)
	var cast=queen.get_node_or_null("CampaignCast")
	if cast:cast.sitting=1.
	for j in 4:
		var porter=bearers[j]
		porter.position=world(carrier_pos+Vector2(.98 if j%2 else -.98,1.613 if j>=2 else -1.613))
		porter.rotation.y=PI
		porter.play(elapsed+.16*(j%2),dt,"run" if walking_now else "idle",world(feet,1.21),.569)
		var side:=1. if j%2 else -1.
		var hold:Vector3=litter.to_global(Vector3(.576*side,.014,(1.613 if j>=2 else -1.613)-.084))
		porter.hands.handle(porter,side>0.,hold,Basis(Vector3.LEFT,Vector3.FORWARD,Vector3.DOWN))
	if near and ready:interact(picked)
	if not ready and near:speak("Vibhishana","Let the bearers catch up.",1.4)

func morning(dt:float) -> void:
	brothers(dt)
	for j in 4:
		var ally=crowd[j]
		var kin_here=bearers[j]
		var target:=world(feet,1.37)
		var to:Vector3=target-ally.position
		var called:bool=j in gone
		ally.rotation.y=lerp_angle(ally.rotation.y,atan2(to.x,to.z),1.-exp(-7.214*dt))
		ally.play(elapsed,dt,"talk" if witness==PLACE[j] and read_time>.0 else "idle",target,.874)
		kin_here.rotation.y=PI*.5
		kin_here.play(elapsed+j*.366,dt,"bow" if called else "idle",ally.eye_position(),.683)
		if mode=="gifts":
			var parcel=bundles[j]
			parcel.visible=called or picked==j
			parcel.position=ally.palm("l") if called else person.palm(false)
	if handing and time_at>1.117:
		w.chosen["x_"+mode+"_seen"]=gone.duplicate()
		finish()

func interact(i:int) -> void:
	if i<0 or hold_time>.0 or handing:return
	if mode in ["garden","back","procession","walk"]:
		if mode=="procession" and not ready:return
		stairs+=1
		if stairs==trail.size():
			finish()
			return
		trail[stairs].active=true
		arrive(i)
		if mode=="garden" and stairs==2:speak("Hanuman","The tree is still standing.",2.64)
		if mode=="back" and stairs==3:speak("Hanuman","She asks only to see you.",2.96)
		return
	if i in gone:return
	gone.append(i)
	gesturing=.941
	hold_time=.473
	if mode=="rise":
		witness=PLACE[i]
		speak(witness,GREETINGS[i],4.331)
	else:
		speak("Vibhishana","For "+PLACE[i]+" and all who fought beside you.",2.697)
	arrive(i)
	if gone.size()==4:
		handing=true
		time_at=.0
		steering=false

func prompt() -> String:
	if handing:return ""
	match mode:
		"walk":return "Walk" if not travelling else ""
		"procession":return "Lead on" if ready else ""
		"rise":return "Greet" if near else "Approach"
		"gifts":return "Give" if near else "Approach"
	return "Continue"

func advice() -> String:
	match mode:
		"garden":return "Return to the tree where you gave Sita the ring."
		"back":return "Carry her words back to Rama."
		"walk":return ""
		"procession":return "Lead the bearers. The people will make room."
		"gifts":return "Give Vibhishana’s gifts to the captains."
	return "Walk among those who have returned to their friends."

func draw(g) -> void:
	if mode=="walk":return
	super.draw(g)

func sample(data:Dictionary) -> void:
	super.sample(data)
	data.seen=gone
	data.stairs=stairs
	data.waiting=handing
	data.ready=ready

func end() -> void:
	if is_instance_valid(queen) and mode=="procession":
		var cast=queen.get_node_or_null("CampaignCast")
		if cast:cast.sitting=.0
	w.props.family.restore()
	super.end()
