extends "res://mithila/space/borrowed/rains.gd"

# The approach ends before Sita speaks. Her testimony, invocation and
# return with Agni run without any test, score, fail state or target.
const GROVE=preload("res://mithila/space/borrowed/grove.gd")
const SET=preload("res://mithila/space/borrowed/sundial.gd")
const DRESS=preload("res://mithila/space/borrowed/court_costume.gd")
const YARD=preload("res://mithila/space/borrowed/embassy_set.gd")
const DIA:={"vibhishana":"pilot","agni":"vasishtha","brahma":"sky","indra":"sky"}
const SEATS:=[Vector3(-3.317,.0,-1.827),Vector3(3.592,.0,-1.874),Vector3(-3.271,.0,1.337),Vector3(3.284,.0,.913)]
const AUDIENCE:=["hanuman","sugriva","jambavan","angada"]
var garden:=GROVE.new()
var mask:=DRESS.new()
var witness:=SET.new()
var person
var visitor
var elder
var younger
var bearer
var litter
var judge
var messenger
var hearth:=Vector3.ZERO
var sky:=Vector3.ZERO
var camera_eye:=Vector3.ZERO
var camera_at:=Vector3.ZERO
var figures:=[]
var worship:=[]
var hands_here:=.0
var grief:=.0
var grace:=.0
var moving:=false
var last_speaker:=""
var far:=.0
var distance:=1.141
var inclination:=.0
var together:=.0
var walked:=.0
var approach:=.0
var watch:=.0
var entrance:=.0
var silence:=.0
var fire_stage:=false
var light:OmniLight3D
var quiet:=false
var letter:=""
var celestial

func setup() -> void:
	for who in w.view.actors.values():who.hide()
	quiet=w.director.profile.steady_light
	if mode in ["news","mercy"]:
		garden.build(w,true)
		person=garden.sita
		messenger=garden.messenger
		messenger.scale=garden.hero_scale*.846
		return
	if mode=="escort":
		GROVE.courtyard(w,stage,true,true)
		base=GROVE.SPOT+Vector3(-.33,.0,.83)
		gather("sita",Vector3(.23,.0,.16))
		gather("pilot",Vector3(1.52,.0,2.1))
		gather("kaikeyi",Vector3(-1.46,.0,2.4))
		standing.kaikeyi.studio_fit.assign(standing.kaikeyi,"trijatalanka")
		person=standing.sita
		visitor=standing.pilot
		mask.fit(visitor,"vibhishana")
		return
	gather("sita",Vector3(.0,.0,.947))
	gather("rama",Vector3(.06,.0,-2.197))
	gather("lakshmana",Vector3(-1.441,.0,-2.504))
	gather("pilot",Vector3(2.746,.0,.19))
	person=standing.sita
	elder=standing.rama
	younger=standing.lakshmana
	visitor=standing.pilot
	mask.fit(visitor,"vibhishana")
	hearth=base+Vector3(-1.691,.0,.183)
	sky=base+Vector3(.0,9.111,-13.138)
	if mode in ["gods","rise"]:
		var guest:=preload("res://mithila/space/company/witness.gd").new()
		if guest.enter(stage,"Brahma" if mode=="gods" else "Indra"):
			celestial=guest
	if mode=="gate":
		litter=SET.palanquin(stage,base+Vector3(.153,.281,1.821))
		person.position=base+Vector3(.643,.0,1.017)
	if mode in ["oath","gods","agni"]:
		fire_stage=true
		witness.fire(stage,hearth)
		if mode!="oath":
			gather("vasishtha",Vector3(-1.716,.0,.74))
			judge=standing.vasishtha
			judge.studio_fit.assign(judge,"agni")
			judge.hide()
			light=OmniLight3D.new()
			stage.add_child(light)
			light.light_color=Color("ffcb7e")
			light.light_energy=1.481
			light.omni_range=3.171
			light.hide()
	if mode in ["father","rise","flight"]:
		YARD.camp(stage)
		person.position=base+Vector3(-.942,.0,.719)
		elder.position=base+Vector3(.621,.0,.612)
		younger.position=base+Vector3(1.946,.0,.271)
		visitor.position=base+Vector3(1.289,.0,-1.776)
		if mode=="father":
			gather("dasharatha",Vector3(-.207,.0,-1.913))
			bearer=standing.dasharatha
			visitor.hide()
			light=OmniLight3D.new()
			stage.add_child(light)
			light.light_color=Color("ffd9ae")
			light.light_energy=1.017
			light.omni_range=3.673
			light.position=bearer.position+Vector3(.841,1.777,.831)
	else:SET.assembly(stage,base,mode=="gate")
	for i in 4:
		gather(AUDIENCE[i],SEATS[i])
		figures.append(standing[AUDIENCE[i]])
	if mode=="rise":
		for j in 4:
			var ally=VANARA.spawn(stage,["mainda","nala","sushena","nila"][j])
			ally.position=base+Vector3((j-1.5)*2.653,.0,-4.671-1.316*cos(j*1.163))
			worship.append(ally)

func entered() -> void:
	last_speaker=speaking
	super.entered()
	speaking=DIA.get(speaking,speaking)
	cut=index==0 or last_speaker!=speaking
	if mode=="reply" and index in [4,5,7]:cut=true
	if mode=="agni" and index==4:cut=true
	if mode=="oath" and index>0:cut=false
	if mode=="gods" and index==3:cut=true
	if mode in ["news","mercy"]:garden.cut=cut
	if mode=="rise" and index==3:w.impact("wings",-17.,.653)

func pose(dt:float,_axis:Vector2) -> void:
	w.props.family.restore()
	hands.restore()
	if mode in ["news","mercy"]:
		garden.reunion(dt,elapsed,actor)
		if mode=="mercy" and index in [1,2,3]:
			var amount:=smoothstep(.0,.674,line_age)
			var palm:Vector3=person.to_global(Vector3(-.313,1.026,.231))
			hands.touch(person,false,palm,Vector3.RIGHT,Vector3.UP,.47*amount,.341)
		return
	if mode=="escort":
		present(dt)
		if index==0:frame(base+Vector3(3.414,1.723,1.088),base+Vector3(.0,1.193,1.407),43.,dt)
		elif speaking=="sita":
			var eyes:=sight("sita")
			frame(eyes+Vector3(1.234,.124,1.23),eyes-Vector3.UP*.144,36.,dt)
		elif speaking=="pilot":
			var eyes:=sight("pilot")
			frame(eyes+Vector3(-1.411,.123,-.867),eyes-Vector3.UP*.108,41.,dt)
		else:dialogue(dt)
		return
	if celestial:
		celestial.model.visible=mode=="rise" or index<3
		if celestial.model.visible:
			var above:=base+Vector3(.0,6.29,-13.138)
			sky=celestial.speak(above,1.59,sight("rama"),w.director.audio,elapsed,dt)
	if mode in ["father","rise","flight"]:afterward(dt)
	else:assembly(dt)

func turn_to(who,target:Vector3,dt:float) -> void:
	var delta:Vector3=target-who.position
	if Vector2(delta.x,delta.z).length_squared()<.01:return
	who.rotation.y=lerp_angle(who.rotation.y,atan2(delta.x,delta.z),1. if cut else 1.-exp(-5.473*dt))

func address(who,target:Vector3,dt:float,tone:String,gesture:=false) -> void:
	turn_to(who,target,dt)
	var clip:String="promise/Indicate" if gesture else who.rest_clip
	who.acting(clip,dt,line_age,w.clock,{},.0,tone,target,true)

func seat_allies(dt:float,focus_point:Vector3) -> void:
	for i in figures.size():
		var ally=figures[i]
		turn_to(ally,focus_point,dt)
		var mood:="bow" if mode=="oath" else "talk" if AUDIENCE[i]==speaking else "idle"
		ally.play(elapsed+i*.241,dt,mood,focus_point,.613)

func fold_hands(actor_here,amount:float) -> void:
	if amount<.008:return
	for j in 2:
		var point_at:Vector3=actor_here.to_global(Vector3(.027 if j else -.027,1.259,.29))
		hands.touch(actor_here,j==0,point_at,Vector3.BACK,Vector3.UP,amount,.118)

func assembly(dt:float) -> void:
	var origin:=base+Vector3(.0,.0,.947)
	var emerge:=mode=="agni" or mode=="gods" and index>=3
	var blessing:=mode=="oath"
	var in_fire:=mode=="gods" and not emerge
	person.visible=not in_fire
	var flame_level:=.0
	if fire_stage:
		flame_level=.631
		if mode=="oath":
			var last_line:=index==2
			var t:=smoothstep(duration*.721,duration,line_age) if last_line else .0
			person.position=origin.lerp(hearth+Vector3(.47,.0,.293),t)
			flame_level=.817+t*1.041
		elif in_fire:flame_level=1.417
		elif emerge:
			var step_out:=smoothstep(.0,2.171,line_age) if mode=="gods" else 1.
			judge.show()
			judge.position=hearth+Vector3(-.613,.0,1.074+step_out*.551)
			person.position=hearth+Vector3(.716+step_out*.33,.0,1.041+step_out*.594)
			light.show()
			light.position=judge.position+Vector3(1.073,1.847,.373)
			flame_level=.744-.371*step_out
	var aim_at:Vector3=sight("sita")
	if in_fire:aim_at=hearth+Vector3.UP*1.641
	var gaze:Vector3=sight("rama")
	if blessing:gaze=hearth+Vector3.UP*.831
	if mode=="reply" and index in [5,6]:gaze=sight("lakshmana")
	if mode=="gate" and index==0:gaze=sight("pilot")
	if mode=="agni" and index<=1:gaze=sight("vasishtha")
	if mode=="agni" and index==4:gaze=base+Vector3(-2.617,1.637,-2.829)
	var face:="tender" if mode in ["words","gate"] and index<1 else "loss" if mode=="words" or mode=="reply" and index==3 else "resolve"
	if not in_fire:
		address(person,gaze,dt,face)
		if blessing:fold_hands(person,.771*smoothstep(.0,1.017,elapsed))
	var see:Vector3=sky if in_fire else sight("vasishtha") if emerge and speaking=="vasishtha" else aim_at
	address(elder,see,dt,"loss" if mode in ["reply","gods","oath"] else "resolve")
	address(younger,sky if in_fire else aim_at,dt,"loss")
	address(visitor,sight("rama") if mode=="gate" else aim_at,dt,"resolve",mode=="gate" and index==0)
	if emerge:address(judge,sight("rama"),dt,"resolve",mode=="agni" and index==1)
	if mode=="reply" and index>=5:
		w.props.family.body(younger).bend("Head",-.246)
	if mode=="oath":w.props.family.body(younger).lower(.633,.273,true,false)
	seat_allies(dt,aim_at)
	compose(dt)
	if fire_stage:
		witness.move(dt,elapsed,camera_eye,flame_level,quiet)
		if emerge:witness.crown(judge,camera_eye)

func lens(eye:Vector3,focus_point:Vector3,fov:float,dt:float) -> void:
	camera_eye=eye
	camera_at=focus_point
	frame(eye,focus_point,fov,dt)

func heaven(dt:float) -> void:
	# Keep the shot on the speaker at the start of the address. Cut
	# back down for Rama's answer and the vanaras rising behind him.
	var side:=1. if mode=="gods" else -1.
	var drift:=smoothstep(.0,4.5,line_age)
	var seat:=sky+Vector3(1.29*side,-.927,4.281-.354*drift)
	lens(seat,sky-Vector3.UP*.449,34.,dt)

func face_to(player,target:Vector3,side:float,lens_distance:float,dt:float) -> void:
	var at:Vector3=player.position+Vector3.UP*1.513
	var toward:=target-at
	toward.y=.0
	toward=toward.normalized()
	var across:=Vector3(-toward.z,.0,toward.x)
	lens(at+toward*lens_distance+across*side+Vector3.UP*.047,at-Vector3.UP*.109,38.,dt)

func compose(dt:float) -> void:
	var toward:=sight("rama")
	match mode:
		"gate":
			if index<2:lens(base+Vector3(4.681,2.818,5.817),base+Vector3(.0,1.117,-.216),49.,dt)
			else:face_to(standing[speaking],sight("sita") if speaking=="rama" else toward,.631,1.863,dt)
		"words":
			if index==0:lens(base+Vector3(3.23,1.771,-.78),base+Vector3(.0,1.173,-.751),52.,dt)
			elif index in [3,5,6]:face_to(person,toward,.53,1.594,dt)
			else:face_to(elder,sight("sita"),-.737,1.91,dt)
		"reply":
			if index==6:face_to(younger,sight("sita"),.664,1.947,dt)
			elif index in [4,5]:lens(base+Vector3(2.814,1.681,-1.214),sight("sita").lerp(sight("lakshmana"),.234)-Vector3.UP*.243,41.,dt)
			else:face_to(person,toward,.596,1.702-.133*smoothstep(.0,duration,line_age),dt)
		"oath":
			var t:=smoothstep(.0,duration,line_age) if index==2 else .0
			var eye:=base+Vector3(-1.694,1.494,-1.663)
			var aim_point:=sight("sita")-Vector3.UP*.096
			# The foreground flames take the frame. Cut away to the people
			# listening before returning to Agni and Sita, both unharmed.
			lens(eye.lerp(hearth+Vector3(.36,1.018,-1.14),t),aim_point.lerp(hearth+Vector3.UP*1.073,t),38.,dt)
		"gods":
			if speaking=="sky" and celestial:heaven(dt)
			# Go inside Vibhishana's mark for Rama's answer. From the
			# outer rank his shoulder fills the whole reverse angle.
			elif index<3:lens(base+Vector3(-.957,2.197,-3.982),sight("rama")-Vector3.UP*.082,33.,dt)
			else:lens(base+Vector3(1.342,1.822,-2.871),hearth+Vector3(.0,1.17,1.117),41.,dt)
		"agni":
			if index==0 or index==1:lens(base+Vector3(1.337,1.921,-1.178),hearth+Vector3(.071,1.127,1.48),42.,dt)
			elif index==4:face_to(person,base+Vector3(-2.617,1.637,-2.829),.639,1.643,dt)
			else:face_to(elder,sight("sita"),-.613,1.944,dt)

func afterward(dt:float) -> void:
	var eyes:Vector3=sky if speaking=="sky" else sight(speaking)
	for id in ["rama","lakshmana","sita","pilot","dasharatha"]:
		if id not in standing:continue
		var who=standing[id]
		if not who.visible:continue
		var target:Vector3=eyes
		if speaking==id:
			if mode=="father":target=sight("dasharatha") if id!="dasharatha" else sight("sita") if index==3 else sight("rama")
			elif mode=="rise":target=sky
			else:target=sight("pilot") if id=="rama" else sight("rama")
		address(who,target,dt,"tender" if mode!="rise" else "resolve")
	if mode=="father" and index==1:fold_hands(elder,smoothstep(.0,.781,line_age))
	seat_allies(dt,eyes)
	if mode=="rise":
		for i in worship.size():
			var who=worship[i]
			var awake:=.0
			if index==3:awake=smoothstep(.151*i,.84+.271*i,line_age)
			elif index>3:awake=1.
			who.rotation.y=sin(i*.73)
			who.play(elapsed+i*.361,dt,"down" if awake<.97 else "idle",sight("rama"),1.-awake)
		if index==0 and celestial:
			heaven(dt)
			return
		if index in [0,3,4]:
			lens(base+Vector3(4.632,3.163,4.91),base+Vector3(.0,.932,-2.27),54.,dt)
			return
	if mode=="flight" and not index:
		lens(base+Vector3(3.416,2.173,4.678),base+Vector3(.0,.937,-.133),48.,dt)
	elif mode=="father" and index==0:lens(base+Vector3(-3.113,1.914,3.417),base+Vector3(.0,1.293,-.538),46.,dt)
	elif speaking in standing:
		var listener:=sight("rama") if speaking!="rama" else sight("dasharatha") if mode=="father" else sight("pilot")
		face_to(standing[speaking],listener,.74,2.017,dt)
	else:lens(base+Vector3(-2.917,2.41,4.671),base+Vector3.UP*1.26,43.,dt)

func result() -> void:
	if mode=="mercy":w.chosen.x_mercy=true
	if mode=="agni":w.chosen.x_testimony=true
	if mode=="father":w.chosen.x_forgiven=true
	if mode=="rise":w.chosen.x_living=true

func end() -> void:
	w.props.family.restore()
	hands.restore()
	if mode in ["news","mercy"]:garden.end()
	else:mask.end()
