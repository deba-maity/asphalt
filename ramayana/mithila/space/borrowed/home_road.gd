extends RefCounted
# The pilgrimage follows the original Chapter II street and village meshes.
# Tapping a path uses the same navigation grid as walking. Optional visits are
# never a wall across the road. Passing a stop or pressing Lead on continues.
const LAMP=preload("res://mithila/space/kosala/lamplight.gd")
const ART=preload("res://mithila/space/borrowed/pushpaka.gd")
const GROVE=preload("res://mithila/space/borrowed/homegrove.gd")
const PORT=preload("res://mithila/space/borrowed/oldport.gd")
const RIVER:=PORT.RIVER
const ASHRAM:=GROVE.ASHRAM
const HILL:=Vector3(.0,.0,15.)
const FIELD:=Vector3(.0,.0,54.)
const TREES:=GROVE.TREES
const LANE:=[Vector3(.0,.0,59.),Vector3(4.,.0,49.),Vector3(-2.,.0,36.),Vector3(.0,.0,19.)]
const FERRY:=PORT.FERRY
const QUAY:=Vector3(-44.,.0,.0)
const FLOWERS:=Vector3(44.,.0,.0)
const WELCOME:=Vector3(.0,.0,24.)
const GATE:=Vector3(.0,.0,-24.)
const STEPS:=Vector3(.0,.0,-65.)
var h
var w
var key:String
var destination:=Vector3.ZERO
var at:=Vector3.ZERO
var assist:=false
var near:=false
var passing:=false
var optional:=-1
var visited:=false
var party:Array=[]
var stops:Array[Vector3]=[]
var ground:=PackedVector2Array()
var crumbs:Array[Vector3]=[]
var velocity:=Vector3.ZERO
var look:=Vector3.FORWARD
var route:=""
var held:MeshInstance3D
var harvest:Array[Node3D]=[]
var grip:=.0
var still:=.0
var end_text:=""
var vision:=.0
var last:=Vector3.ZERO
var pan:=.0

func setup(session) -> void:
	h=session
	w=h.w
	key=h.key
	h.mover="rama"
	if key in ["fruit","commission"]:GROVE.ripen(w.district.scenery,h.stage)
	if key in ["ferryman","guha"]:PORT.build(w.district.scenery,h.stage)
	match key:
		"blessing","commission":
			var at_hut:=ASHRAM if key=="blessing" else TREES[-1]
			h.actor("rama",at_hut+Vector3(-.782,.0,.317),1.357)
			h.actor("sita",at_hut+Vector3(-.678,.0,-.832),1.194)
			h.actor("lakshmana",at_hut+Vector3(-1.959,.0,.386),1.425)
			h.actor("bharadvaja",at_hut+Vector3(1.042,.0,-.861),-1.152)
			h.actor("hanuman",at_hut+Vector3(1.271,.0,.439),-1.632)
			h.faced.rama="bharadvaja" if key=="blessing" else "hanuman"
			h.faced.hanuman="rama"
			h.faced.bharadvaja="rama"
			w.props.part("reed_mat",h.stage,at_hut+Vector3(1.018,.008,-.874),.17,false)
			h.say(key)
			return
		"fruit":
			h.mover="sita"
			at=ASHRAM
			party=["tara","rama","lakshmana"]
			stops.assign(TREES)
			GROVE.fruit(w.district.scenery,h.stage,harvest)
			end_text="fruit"
		"ferryman":
			h.mover="ascetic"
			at=FERRY[0]
			stops.assign(FERRY.slice(1))
			h.actor("ferryman",FERRY[1]+Vector3(-1.128,.0,.876),1.982)
			h.actor("guha",RIVER+Vector3(-1.082,.0,-.614),1.157)
			w.props.part("riverboat",h.stage,Vector3(-23.,-.133,27.124),PI*.5,false)
			w.props.part("reed_mat",h.stage,RIVER+Vector3(.814,.014,-1.451),.0,false)
		"guha":
			h.mover="ascetic"
			h.actor("ascetic",RIVER+Vector3(.612,.0,.368),-1.943)
			h.actor("guha",RIVER+Vector3(-1.082,.0,-.614),1.157)
			h.actor("ferryman",RIVER+Vector3(-1.214,.0,1.563),2.37)
			h.faced={"ascetic":"guha","guha":"ascetic"}
			h.say("guha")
			return
		"disguise":
			h.mover="ascetic"
			at=LANE[0]
			stops.assign(LANE.slice(1))
			h.actor("potter",LANE[1]+Vector3(-2.153,.0,-.374),1.33)
			h.actor("sumantra",LANE[2]+Vector3(1.242,.0,-.61),-1.73)
			h.actor("bharata",Vector3(-1.164,.0,12.327),1.641)
			h.actor("shatrughna",Vector3(1.307,.0,12.148),-1.341)
		"signal":
			h.mover="ascetic"
			at=HILL
			var waterside:bool=w.chosen.get("supply","")=="barge"
			var sent:Vector3=Vector3(-11.,.0,18.) if waterside else Vector3(14.,.0,21.)
			stops.assign([sent,LANE[2],LANE[1]])
			h.actor("bharata",Vector3(-1.164,.0,12.327),1.641)
			h.actor("shatrughna",sent+Vector3(1.12,.0,-.733),-.843)
			h.actor("sumantra",LANE[1]+Vector3(-1.196,.0,-.787),1.11)
			w.props.part("kovidara",h.stage,sent+Vector3(-1.941,.0,-.171),.82)
			w.props.part("chhatra",h.stage,LANE[1]+Vector3(3.497,.731,-.967),.221)
			end_text="signal"
		"bring":
			h.mover="bharata"
			at=Vector3(.0,.0,12.64)
			stops.assign([LANE[3],LANE[2],LANE[1],FIELD])
			party=["shatrughna","sumantra"]
			held=w.props.sandals
			var craft:=ART.ship(w.district.scenery,h.stage,FIELD+Vector3(.0,ART.DECK_HEIGHT,8.78))
			craft.rotation.y=PI
			for i in stops.size()-1:
				for s:float in [-1.,1.]:
					w.props.part("kovidara",h.stage,stops[i]+Vector3(3.814*s,.0,-.314),-.328*s,false)
			end_text="bring"
		"lamp","choice","avenue","palace":
			party=["sita","lakshmana","bharata"]
			route=w.chosen.get("home_street",w.chosen.get("road","flowers"))
			if key=="lamp":
				at=Vector3(.0,.0,75.)
				stops.assign([Vector3(-.16,.0,48.),WELCOME])
				optional=0
				h.actor("potter",Vector3(-2.18,.0,46.692),1.246)
				h.actor("dipika",Vector3(-1.611,.0,48.412),1.747)
			elif key=="choice":
				at=WELCOME
				h.actor("warden",at+Vector3(-1.927,.0,-.871),1.177)
			elif key=="avenue":
				at=WELCOME
				var flowers:=route=="flowers"
				var stall:=FLOWERS if flowers else QUAY
				stops.assign([Vector3(stall.x,.0,24.),stall,Vector3(.0,.0,.0),GATE])
				optional=1
				h.actor("dipika" if flowers else "ferryman",stall+Vector3(1.267 if flowers else -1.267,.0,-.628),-1.227 if flowers else 1.227)
				var guest:="dyer" if flowers else "miller"
				if guest in w.view.actors:
					h.actor(guest,stall+Vector3(1.274 if flowers else -1.274,.0,1.138),-1.996 if flowers else 1.985)
					h.faced[guest]="rama"
			else:
				at=GATE
				stops.assign([Vector3(.0,.0,-48.),STEPS])
				h.actor("warden",Vector3(-1.773,.0,-65.368),1.142)
				end_text="palace"
			decorate()
			held=w.props.street.lamp
	h.actor(h.mover,at,PI)
	for i in party.size():
		var offset:=Vector3(1.016 if i==0 else -.973 if i==1 else .134,.0,.779 if i==0 else 1.143 if i==1 else 2.189)
		if key=="bring":offset.z*=-.73
		h.actor(party[i],at+offset,.0 if key=="bring" else PI)
	crumbs.append(at)
	if key=="choice":
		h.choose(["Quay","Flower stalls"],1 if route=="flowers" else 0)
	elif key=="disguise":h.say("disguise","road")
	else:resume("road")

func decorate() -> void:
	for side:float in [-1.,1.]:
		for j in 6:
			var p:=Vector3(2.72*side,.0,-14.-9.924*j)
			w.props.part("kalasha",h.stage,p,.14*j,false)
			w.props.part("flower_bowl",h.stage,p+Vector3(.0,.0,.644),-1.848*side,false)
		var parasol:MeshInstance3D=w.props.part("chhatra",h.stage,Vector3(2.41*side,.831,-63.11))
		parasol.rotation.z=.071*side

func resume(tag:String) -> void:
	if tag=="after_stop":
		h.faced.clear()
		h.poses.clear()
		passing=false
		next_stop()
		return
	h.enter("road")
	destination=stops[h.phase]
	directions()

func flat(p:Vector3) -> Vector2:return Vector2(p.x,p.z)

func directions() -> void:
	ground=w.paths.route(flat(at),flat(destination))
	if ground.size() and ground[0].distance_to(flat(at))<.541:ground.remove_at(0)
	if ground.is_empty() or ground[-1].distance_to(flat(destination))>.109:ground.append(flat(destination))
	near=at.distance_to(destination)<.877
	still=.0

func next_stop() -> void:
	if h.phase+1>=stops.size():
		if end_text!="":
			if key=="signal":
				h.cast.shatrughna.global_position=at+Vector3(1.34,.0,.133)
				h.faced.shatrughna="sumantra"
				h.faced.sumantra="shatrughna"
			if key=="palace":h.faced={"rama":"sita","sita":"rama"}
			if key=="fruit":h.faced={"tara":"sita","sita":"tara"}
			h.say(end_text)
		else:h.enter("end")
		return
	h.phase+=1
	destination=stops[h.phase]
	directions()
	h.enter("road",false)

func verb() -> String:
	if h.state!="road":return ""
	if near:
		if h.phase==optional:return "Take lamp" if key=="lamp" else "Visit"
		if key=="fruit":return "Gather"
		if key=="signal":return "Call"
		if key=="ferryman" and h.phase==0:return "Ask"
		return "Continue"
	return "Pause" if assist else "Walk"

func extra() -> String:
	if h.state=="road" and optional>=0 and h.phase<=optional:return "Lead on"
	return ""

func hint() -> String:
	if h.state=="choose":
		if w.chosen.get("road","")=="flowers":return "You came by the flower stalls years ago. Either road leads home."
		if w.chosen.get("road","")=="quay":return "Last time you walked by the quay. Either road leads home."
		return "Meet the ferryman or collect jasmine for Kausalya."
	if h.state=="pluck":return "Gather a share for those who follow."
	if h.phase==optional:return "Stop for Dipika’s lamp or keep walking." if key=="lamp" else "An old neighbour is waiting. Visit or lead on."
	if key=="fruit":return "Gather fruit for the travellers.   %d / 3"%h.phase
	if key=="signal":return ["Find Shatrughna beside the standard.","Carry the news to the next bend.","Tell Sumantra to send for the mothers."][h.phase]
	if key=="disguise":return "Approach on foot as a traveller.   %d / 3"%h.phase
	if key=="ferryman":return ["Ask the ferryman about Guha.","Follow the bend at the ghat.","Find Guha by the old camp."][h.phase]
	if key=="bring":return "Follow the standards with the sandals held high."
	if key=="avenue" and h.phase==0:return "Walk east to the flowers." if route=="flowers" else "Walk west to the quay."
	if key=="palace":return "Lead the family up the royal avenue."
	return "Follow the road to the next crossing."

func accept(index:int) -> void:
	w.chosen.home_street="flowers" if index==1 else "quay"
	h.enter("end")

func other() -> void:
	if h.phase>optional:return
	h.phase=optional
	passing=true
	next_stop()
	assist=true

func tap(p:Vector2) -> void:
	if h.state=="road" and not near:
		if p.distance_to(w.guide.projected(destination+Vector3.UP*.428))<121.:
			assist=true
			return
		var view=w.view.camera
		var p2:Vector2=p/Vector2(w.guide.size)*Vector2(w.view.viewport.size)
		var point:Variant=Plane(Vector3.UP).intersects_ray(view.project_ray_origin(p2),view.project_ray_normal(p2))
		if point is Vector3 and w.paths.clear_floor(flat(point)):
			ground=w.paths.route(flat(at),flat(point))
			assist=true
			return
	press()

func press() -> void:
	if h.state!="road":return
	if not near:
		if not assist:directions()
		assist=not assist
		return
	if h.phase==optional:
		visited=true
		if key=="lamp":
			w.chosen.home_lamp=true
			h.faced={"dipika":"sita","sita":"dipika","potter":"rama","rama":"dipika"}
			h.poses.rama="promise/Salute"
			h.say("lamp","after_stop")
		else:
			w.chosen.home_present=route
			h.faced.rama="dipika" if route=="flowers" else "ferryman"
			h.faced[h.faced.rama]="rama"
			h.say(route,"after_stop")
		return
	if key=="fruit":
		h.enter("pluck")
		h.faced.sita=""
		return
	if key=="signal" and h.phase==0:
		h.faced={"shatrughna":"ascetic","ascetic":"shatrughna"}
		h.poses.shatrughna="promise/Salute"
		h.say("signalgate","after_stop")
		return
	if key=="ferryman" and h.phase==0:
		h.faced={"ferryman":"ascetic","ascetic":"ferryman"}
		h.poses.ferryman="promise/Indicate"
		h.say("landing","after_stop")
		return
	next_stop()

func update(dt:float,axis:Vector2) -> void:
	if h.state=="pluck":
		h.turn("sita",harvest[h.phase].position,dt)
		if h.t>1.196:
			harvest[h.phase].hide()
			next_stop()
		return
	var motion:=axis
	if key=="bring":motion*=-1.
	if axis.length()>.13:
		assist=false
		if vision<=.0:
			directions()
			vision=.357
	vision-=dt
	if assist and not ground.is_empty():
		var diff:=ground[0]-flat(at)
		if diff.length()<.231:
			ground.remove_at(0)
			if ground.is_empty():assist=false
		else:motion=(diff*2.22).limit_length()
	var speed:=1.861 if key=="fruit" else 3.39 if key=="bring" else 4.72 if key=="avenue" else 4.236
	var wish:=Vector3(motion.x,.0,motion.y).limit_length()*speed
	velocity=velocity.move_toward(wish,dt*(24. if assist else 16.2))
	var start:=at
	at=w.paths.slide(start,start+velocity*dt)
	if assist and at.distance_to(start)<.006 and dt>.0:
		still+=dt
		if still>.31:directions()
	else:still=.0
	if at.distance_to(start)>.006:look=(at-start).normalized()
	h.distance+=at.distance_to(start)
	var pace:Vector3=(at-start)/maxf(dt,.001)
	h.step(h.mover,at,pace,dt)
	# A fixed distance on the path keeps the procession together at both
	# high and low framerates, especially at the first turn into the grove.
	while at.distance_to(crumbs[-1])>.151:
		crumbs.append(crumbs[-1].move_toward(at,.15))
		if crumbs.size()>86:crumbs.pop_front()
	for j in party.size():
		var id:String=party[j]
		var person=h.cast[id]
		var from:Vector3=person.global_position
		var dest:=from
		var wait:=8+8*j
		if crumbs.size()>wait:
			dest=crumbs[-1-wait]
			var offset:Vector3=Vector3.RIGHT*(1.064 if j==0 else -.749 if j==1 else .637)
			if key in ["lamp","palace"] and w.paths.clear_floor(flat(dest+offset)):dest+=offset
		var to:=from.move_toward(dest,dt*(speed+.293))
		for i in j+1:
			var ahead:Vector3=at if i==0 else h.cast[party[i-1]].global_position
			var delta:Vector3=to-ahead
			delta.y=.0
			if delta.length()>=.849:continue
			var edge:=ahead+delta.normalized()*.849
			if w.paths.clear_floor(flat(edge)):to=edge
		h.step(id,to,(to-from)/maxf(.001,dt),dt)
	near=at.distance_to(destination)<.892
	if near and assist:
		assist=false
		velocity=Vector3.ZERO
	if near and h.phase!=optional and h.phase+1<stops.size() and key not in ["fruit","signal","ferryman"]:
		next_stop()
	elif h.phase==optional and (key=="lamp" and at.z<44.82 or key=="avenue" and absf(at.x)<38. and absf(at.z)<2.82):
		next_stop()
	h.busy=assist

func render(dt:float) -> void:
	if key=="bring":h.held(h.cast.bharata,held,.164,-.093,-.034)
	elif held:
		if w.chosen.get("home_lamp",false) and not (h.state=="talk" and h.scene=="lamp" and h.line==0):
			LAMP.hold(w.props,held,h.cast.sita)
		elif key=="lamp" and not passing:LAMP.hold(w.props,held,h.cast.dipika)
		else:held.hide()
	if h.state=="talk":
		if key=="bring":h.frame(dt,FIELD+Vector3(-6.117,3.885,-4.534),FIELD+Vector3(.0,2.111,3.141),48.)
		elif key=="lamp" and h.speaker() in ["dipika","sita"]:
			# Keep the camera inside the triangle, in front of the listener's quiver.
			var member=h.cast[h.speaker()]
			var point:Vector3=member.eye_position()-Vector3.UP*.11
			var axes:Basis=member.global_basis.orthonormalized()
			var side:=1. if h.speaker()=="sita" else -1.
			h.frame(dt,point+axes.z*1.341+axes.x*side*.423+Vector3.UP*.079,point,38.)
		elif key=="signal" and h.speaker()=="sumantra":
			var focus:Vector3=h.cast.sumantra.eye_position()-Vector3.UP*.116
			h.frame(dt,focus+Vector3(1.599,.064,-.668),focus,37.)
		else:h.face(dt,-1. if h.line%2 else 1.,2.16)
		return
	if h.state=="pluck":
		var target:Vector3=harvest[h.phase].position
		var take:=smoothstep(.0,.461,h.t)*(1.-smoothstep(.81,1.182,h.t))
		h.hands.touch(h.cast.sita,false,target,Vector3.UP,Vector3.FORWARD,take,.313)
		h.frame(dt,at+Vector3(-2.083,1.841,.618),at.lerp(target,.5)+Vector3.UP*.599,42.)
		return
	if h.state=="choose":
		h.frame(dt,at+Vector3(-2.621,2.13,-3.366),at+Vector3(.0,1.114,.462),43.)
		return
	var sign_z:float=-1. if key=="bring" else 1.
	var ahead:=Vector3(.0,.0,-sign_z)
	var offset:=Vector3(.38*sign_z,3.108,4.768*sign_z)
	if key=="bring":
		# Start between the garlands, on the party's side of the parasol.
		offset=Vector3(.233,2.779,-2.584).lerp(Vector3(.197,3.618,-4.377),smoothstep(13.,18.,at.z))
	var focus:=at+Vector3(.0,.743,.0)+ahead*1.247
	var eye:=at+offset
	# Keep the viewing ray on the same street when turning past a wall.
	var tail:=at
	for j in range(1,11):
		var next:=at.lerp(eye,j*.1)
		if not w.paths.clear_floor(flat(next)):break
		tail=next
	var shortfall:float=1.-minf(1.,tail.distance_to(at)/offset.length())
	eye=tail+Vector3.UP*shortfall*6.87
	h.frame(dt,eye,focus,49.+shortfall*5.)

func paint(g) -> void:
	if h.state!="road":return
	var target:=destination+Vector3.UP*.428
	var delta:=flat(destination-at)
	var bearing:=delta
	if ground.size()>0:
		var i:=0
		while i<ground.size()-1 and flat(at).distance_to(ground[i])<.99:i+=1
		bearing=ground[i]-flat(at)
	for j in range(1,4):
		var point:=at+Vector3(bearing.x,.015,bearing.y).limit_length(j*1.434)
		var p:Vector2=g.projected(point)
		if p.y>155. and p.y<g.size.y-161.:g.diamond(p,6.,g.GOLD,true)
	if key=="bring":bearing*=-1.
	if not near:g.arrow(bearing.normalized(),39.,Vector2(g.size.x*.5,177.),g.GOLD)
	h.mark(g,target,near,"%.0f m"%delta.length() if not near else verb())

func sample(data:Dictionary) -> void:
	data.at=[at.x,at.z]
	data.goal=[destination.x,destination.z]
	data.near=near
	data.assist=assist
	data.visited=visited
	data.route=route

func end() -> void:
	if held and key!="bring":held.hide()
	h=null
