extends "res://mithila/space/borrowed/sequence.gd"

# A wave has a low shoulder and a high crest. A mountain can be cleared or
# rounded. No prescribed line of rings here. Each obstacle has its own wake,
# a separate restart and a safe route a player can ask the wind to follow.
const SEA=preload("res://mithila/space/borrowed/sea_stage.gd")
const STRAIT=preload("res://mithila/space/borrowed/strait.gd")
const VANARA=preload("res://mithila/space/borrowed/vanara.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const CHASE_DEPTH:=8.379
const CHASE_X:=.88
const LEFT:=Vector2(-13.31,1.631)
const RIGHT:=Vector2(13.31,16.16)
const CREST:=Color("d6f3e6")
const TROUGH:=Color("376576")
const SOUND:=[  # obstacle, lateral position, crown height, length of clear air, gust
	["surf",-5.,7.6,54.,.923],["surf",7.,10.6,51.,-1.57],
	["mist",2.54,9.,58.,-1.16],["surf",-7.916,11.,56.,1.74],
	["peak",-.3,11.52,54.,1.39],["mist",-.6,8.,52.,-.49],
	["surf",5.21,11.847,54.,-1.86],["surf",-6.,12.54,58.,1.96],
	["crest",.0,9.47,56.,1.42]]
const SQUALL:=[
	["spout",-3.,17.,54.,-1.84],["spout",4.,17.,48.,2.36],
	["mist",4.7,8.4,54.,-1.79],["peak",-.39,14.,53.,2.68],
	["spout",-6.71,17.,49.,-2.62],["surf",6.11,12.6,53.,-2.04],
	["clouds",-4.3,8.,49.,2.33],["spout",5.12,17.,51.,2.32],
	["peak",-2.,13.2,57.,-2.91],["mist",-3.71,9.31,47.,-1.94]]
const NORTH:=[
	["peak",3.741,13.95,64.,2.764],["spout",-4.57,17.,49.,-1.9],
	["clouds",5.3,9.5,52.,-2.37],["surf",-5.33,12.68,51.,-2.16],
	["mist",4.167,8.,48.,1.43],["spout",.19,17.,52.,2.51],
	["crest",.0,11.084,47.,-1.46]]
var sea:=SEA.new()
var hero
var state:=""
var course:=[]
var atmosphere:=[]
var sign:=1.
var obstacles:=[]
var surges:Dictionary[Node3D,ShaderMaterial]={}
var point_at:=0
var age:=.0
var position:=Vector2(.0,7.8)
var leave_from:=Vector2.ZERO
var exit_offset:=.0
var drift:=Vector2.ZERO
var rate:=.0
var range_left:=.0
var forward_run:=.0
var gust:=Vector2.ZERO
var spread:=true
var elapsed_wind:=.0
var pointer:=Vector2.INF
var goals:=Vector2.ZERO
var guided:=false
var retries:=0
var slips:=0
var moving_centres:=[]
var outline:=[]
var past:=[]
var north:=false
var home:=""
var tip:=""
var height:=.0
var blocked:=false

func setup() -> void:
	for actor in w.view.actors.values():actor.hide()
	for pad in w.view.shadow_planes.values():pad.hide()
	north=mode=="homewind"
	var id:String=w.chosen.get("vi_air","crests")
	home="high" if id=="high" else "foam"
	course=(NORTH if north else SQUALL if mode=="squall" else SOUND).duplicate(true)
	if north:
		# The old outward route is now the windward side of this front.
		sign=-1. if home=="high" else 1.
		if w.chosen.get("vi_shore","stones")=="sand":position.x=4.1
	elif mode=="backs":
		# Take the bearing of the first sheltered path across the Vindhyas.
		sign=-1. if w.chosen.get("vi_route","stones")=="fig" else 1.
	else:sign=-1. if home=="foam" else 1.
	sea.build(stage,.36 if north else .421 if mode=="squall" else .149)
	hero=VANARA.spawn(sea.root,"hanuman")
	build_course()
	for i in 12:
		if i%2==0:
			atmosphere.append(sea.cloud(w.district.scenery,sea.root,Vector3.ZERO,Vector3(4.97,1.62,4.17),i*.814))
			continue
		var g:=G.new()
		for j in 31:
			var start:=Vector3(.691*cos(j*1.41),.29+.62*sin(j*2.44),-.489*j)
			g.section(start,start+Vector3.FORWARD*.41,start+Vector3(.051,.03,-.41),start+Vector3(.063,.03,.0),CREST,TROUGH)
		atmosphere.append(g.finish(sea.root))
	leave_from=position
	bend("ready")

func build_course() -> void:
	for row:Array in course:
		row[1]*=sign
		row[4]*=sign
		obstacles.append(shape(row))
		moving_centres.append(float(row[1]))
		outline.append(float(row[2]))

func shape(row:Array) -> Node3D:
	var r:=Node3D.new()
	sea.root.add_child(r)
	var ridge:float=row[2]
	match row[0]:
		"surf","crest","spout":
			var funnel:bool=row[0]=="spout"
			var water:=ShaderMaterial.new()
			water.shader=preload("res://mithila/space/scenery/surge.gdshader")
			water.set_shader_parameter("foam_map",sea.water.get_shader_parameter("foam_map"))
			water.set_shader_parameter("evening",sea.water.get_shader_parameter("evening"))
			water.set_shader_parameter("crown",ridge)
			water.set_shader_parameter("unbroken",row[0]=="crest")
			water.set_shader_parameter("funnel",funnel)
			var surge:MeshInstance3D=w.district.scenery.prop(r,"Waterspout" if funnel else "Breaker",Vector3.ZERO)
			surge.material_override=water
			surge.extra_cull_margin=4.
			surges[r]=water
			if funnel:sea.cloud(w.district.scenery,r,Vector3(.0,20.17,.0),Vector3(13.3,5.815,12.76),.0,SEA.Bank.STORM)
		"peak":
			STRAIT.peak(w.district.scenery,sea,r,ridge)
			return r
		"mist","clouds":
			# Keep the lower edge at the playable altitude and leave the
			# sight line below it open as the bank moves with the gusts.
			for j in range(-3,4):
				var h:=4.68+.76*sin(2.73*j)
				var p:=Vector3(7.6*j,ridge+h-.137,-.97*sin(j*1.937))
				sea.cloud(w.district.scenery,r,p,Vector3(6.97,h,4.51),.211*cos(3.73*j),SEA.Bank.STORM)
			if row[0]=="clouds":
				STRAIT.passage(w.district.scenery,sea,r,ridge)
	return r

func waterline(at:float,crown:float,kind:String) -> float:
	if kind=="crest":return crown+.431*sin(at*.615)
	return lerpf(2.047,crown,smoothstep(1.27,8.43,absf(at)))

func bend(next:String) -> void:
	state=next
	age=.0
	match state:
		"ready","reset":
			position=leave_from
			range_left=course[point_at][3]
			drift=Vector2.ZERO
			guided=false
			cut=true
			pointer=Vector2.INF
			nearby()
		"fly":
			rate=6.731
		"swept":
			slips+=1
			retries+=1
			guided=false
			w.impact("swing",-17.,.714)

func nearby() -> void:
	var rock:=Vector4.ZERO
	for i in course.size():
		var moving=obstacles[i]
		moving.visible=i>=point_at-1 and i<=point_at+1
		if not moving.visible:continue
		var row:Array=course[i]
		var k:String=row[0]
		var z:=range_left
		if i==point_at-1:z-=float(course[point_at][3])
		elif i==point_at+1:z+=float(row[3])
		if z>63. or z< -11.:
			moving.hide()
			continue
		if surges.has(moving):
			surges[moving].set_shader_parameter("clock",elapsed)
			surges[moving].set_shader_parameter("distance_run",forward_run)
		var shift:=1.34*sin(elapsed_wind*1.174+i*2.3)
		moving_centres[i]=float(row[1])+shift if k in ["spout","clouds","surf"] else float(row[1])
		moving.position=Vector3(-moving_centres[i],.0,z)
		if k in ["surf","crest"]:
			moving.position.y=.432*sin(elapsed_wind*2.463+i*.631)
			outline[i]=float(row[2])+moving.position.y
		elif k=="spout":moving.rotation.y=elapsed_wind*1.731
		# The chase camera crosses the gate about a second after Hanuman.
		# Keep the cleared lane open behind him while he banks for the next.
		if i<point_at:
			var trail:=clampf(-z/CHASE_DEPTH,.0,1.)
			var lane:=-position.x*lerpf(1.,CHASE_X,trail)
			match k:
				"surf","crest":
					var foam:=smoothstep(.0,10.,-z)
					moving.scale.y=1.-.95*foam
					moving.position.y-=.86*foam
				"peak","spout":
					var side:=signf(exit_offset)
					moving.position.x=lane+side*maxf(absf(exit_offset),side*(moving.position.x-lane))
				"clouds":moving.position.x=lane+exit_offset
		if k in ["peak","clouds"] and (rock.w==.0 or absf(z)<absf(rock.y)):
			rock=Vector4(moving.position.x,z,1. if k=="peak" else -1.,row[2])
	sea.water.set_shader_parameter("flight_rock",rock)
	for i in atmosphere.size():
		var cloud=atmosphere[i]
		var z:=fposmod(11.7*i+37.-forward_run,76.)-14.
		var x:=19.461+3.462*sin(i*1.337)
		cloud.position=Vector3(x*(-1. if i%4<2 else 1.),13.3+.331*i if i%2==0 else .761,z)

func kind() -> String:return course[point_at][0]
func across() -> float:return position.x-float(moving_centres[point_at])

func measure() -> void:
	var row:Array=course[point_at]
	var x:float=moving_centres[point_at]
	var h:float=outline[point_at]
	var breadth:=absf(position.x-x)
	var bonus:=minf(1.771,.427*retries)
	var side:=1. if position.x>=x else -1.
	var easier_high:=position.y>h-1.234
	height=h
	match kind():
		"surf","crest":
			height=waterline(position.x-x,row[2],kind())+h-row[2]
			blocked=position.y<height+1.147-bonus
			if kind()=="surf" and not easier_high:
				goals=Vector2(x,5.613)
			else:goals=Vector2(clampf(position.x,-8.,8.),h+2.129)
			tip="Find the low shoulder or climb over the crest." if kind()=="surf" else "Climb over the crest of the wave."
		"mist","clouds":
			blocked=position.y>h-1.122+bonus or kind()=="clouds" and breadth>4.74+bonus
			goals=Vector2(x,h*.573)
			tip="Fly low between the rocks." if kind()=="clouds" else "Drop below the dark cloud."
		"peak":
			var edge:=maxf(.0,1.-breadth/9.16)
			height=.473+h*sqrt(edge)
			blocked=position.y<height+.64-bonus
			var round:=clampf(x+side*9.17,-11.,11.)
			if absf(round-x)<8.4:round=x-side*9.17
			goals=Vector2(round,7.479) if not easier_high else Vector2(x,minf(16.,h+1.661))
			tip="Round the point or clear its summit."
		"spout":
			var width:=3.29+position.y*.151
			blocked=breadth<width-bonus
			var outside:=x+side*(width+2.733)
			if absf(outside)>12.31:outside=x-side*(width+2.733)
			goals=Vector2(outside,8.73)
			tip="Bank away from the turning spray."
	goals=goals.clamp(LEFT+Vector2.ONE*.533,RIGHT-Vector2.ONE*.361)

func pose(dt:float,axis:Vector2) -> void:
	age+=dt
	elapsed_wind+=dt
	nearby()
	measure()
	if state=="fly":
		travel(dt,axis)
	elif state=="swept":
		position.y=maxf(2.911,position.y-dt*2.163)
		if age>1.11:bend("reset")
	if end_of_story:return
	var roll:=clampf(drift.x*.115,-.71,.71)
	if state=="swept":roll+=sin(age*PI)*.553
	hero.position=Vector3(-position.x,position.y-.431,.0)
	hero.rotation=Vector3(.777-drift.y*.061,-drift.x*.048,roll)
	hero.play(.564+.05*sin(elapsed*2.239),dt,"leap",SEA.HIGH+hero.position+Vector3.BACK*16.)
	sea.move(elapsed,forward_run,hero.position)
	var eye:=Vector3(-position.x*CHASE_X,position.y+2.762,-CHASE_DEPTH)
	var look:=Vector3(-position.x*.627,position.y+.183,10.64)
	frame(SEA.HIGH+eye,SEA.HIGH+look,58.73,dt)

func travel(dt:float,axis:Vector2) -> void:
	var hand:=Vector2(axis.x,-axis.y)
	if hand.length()>.126:
		guided=false
		pointer=Vector2.INF
	elif pointer.is_finite():
		hand=((pointer-position)*.88).limit_length(1.)
		if pointer.distance_to(position)<.361:pointer=Vector2.INF
	var strength:float=course[point_at][4]
	var tow:=clampf(1.-range_left/31.,.0,1.) if kind()=="spout" else .0
	gust=Vector2(strength*cos(elapsed_wind*1.353)-clampf(across(),-7.,7.)*.374*tow,.536*sin(elapsed_wind*1.752+point_at))
	if guided:
		spread=goals.y>position.y-.34
		var current_pull:=gust+Vector2(.0,.514 if spread else -1.314)
		hand=((goals-position)*.621-current_pull/6.164).limit_length(1.)
	var speed:=5.176 if spread else 6.724
	var intent:=hand*speed+gust+Vector2(.0,.514 if spread else -1.314)
	drift=drift.lerp(intent,1.-exp(-dt*4.68))
	position=(position+drift*dt).clamp(LEFT,RIGHT)
	rate=move_toward(rate,8.73 if spread else 12.614,dt*4.35)
	forward_run+=dt*rate
	range_left-=dt*rate
	measure()
	if range_left>.0:return
	if blocked:
		bend("swept")
		return
	if kind()=="surf" or kind()=="crest":past.append(1 if position.y>float(outline[point_at]) else 0)
	w.impact("wings",-22.,.82)
	guided=false
	pointer=Vector2.INF
	leave_from=position
	exit_offset=across()
	point_at+=1
	retries=0
	if point_at>=course.size():
		if mode=="backs":w.chosen.vi_air="high" if past.count(1)>past.count(0) else "foam"
		elif north:w.chosen.vii_homewind=true
		else:w.chosen.vi_squall=true
		point_at=course.size()-1
		finish()
		return
	range_left=course[point_at][3]
	nearby()
	measure()

func decide() -> void:
	if state in ["ready","reset"]:bend("fly")
	elif state=="fly":
		guided=false
		spread=not spread

func alternate() -> void:
	if state=="fly":
		guided=not guided
		pointer=Vector2.INF

func point(p:Vector2) -> void:
	if state!="fly":act()
	else:
		var offset:Vector2=(p-w.size*.5)/w.size.y
		pointer=(position+Vector2(offset.x,-offset.y)*20.).clamp(LEFT,RIGHT)
		guided=false

func advice() -> String:
	if state=="swept":return "Climb back into clean air."
	if state=="reset":return "Try this reach again. The wind can help with one turn."
	if state=="ready":
		if north:return "Watch for the two headlands. Keep the jewel close."
		if mode=="backs":return "Steer freely. Dive for speed or glide for height."
		return "Stay clear of the spouts. Use the gaps in the cloud."
	if guided:return "Riding this wind. Steer at any time to take over."
	return tip

func prompt() -> String:
	if state in ["ready","reset"]:return "Take wing"
	if state=="fly":return "Dive" if spread else "Glide"
	return ""

func secondary() -> String:
	if state!="fly":return ""
	return "Take over" if guided else "Ride wind"

func in_play() -> bool:return state=="fly"

func draw(g) -> void:
	if state!="fly":return
	var focus:=SEA.HIGH+Vector3(-goals.x,goals.y,maxf(6.,range_left))
	var point:Vector2=g.projected(focus)
	point=point.clamp(Vector2(61.,121.),g.size-Vector2(74.,164.))
	var active:Color=g.GOLD if blocked else g.MINT
	g.draw_arc(point,21.,.0,TAU,35,g.INK,6.1,true)
	g.draw_arc(point,21.,.0,TAU,35,active,2.63,true)
	var centre:=Vector2(g.size.x*.5,g.size.y*.198)
	g.draw_line(centre,centre+Vector2.RIGHT*gust.x*32.91,g.GOLD,3.71,true)
	g.text_ink("Wind   ·   %d / %d"%[point_at+1,course.size()],centre+Vector2.DOWN*29.,19,g.CREAM,221.,true,true)
	if blocked and range_left<15.:
		g.text_ink("Turn now",point+Vector2.DOWN*46.,19,g.GOLD,181.,true,true)

func sample(data:Dictionary) -> void:
	data.state=state
	var d:=goals-position
	data.air={"stage":point_at,"index":kind(),"x":position.x,"y":position.y,"delta":[d.x,d.y],"wind":[gust.x,gust.y],"glide":spread,"obstacle":blocked,"left":range_left,"misses":slips,"auto":guided,"crest":past}
