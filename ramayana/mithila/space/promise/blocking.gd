extends RefCounted
# Traveller blocking uses a short history of Rama's actual footsteps. It follows bends,
# doubles back on bridges and keeps the conversation partner on the open side of a shot.
var walk
var view
var cast: Dictionary
var hero
var companions: Array[String]=[]
var invited: Array[String]=[]
const DUTIES=preload("res://mithila/space/promise/duties.gd")
var hosts:Dictionary={}
var principal: Array[String]=[]
var speech:=""
var partner:=""
var sita_memory:=false
var shared:=false
var mark_positions: Dictionary={}
var before: Dictionary={}
var lens_axis:=Vector3.RIGHT
var look_side:=1.
var camera_change:=false
var focus_delay:=0.
var near_clip:=false
var arrival:=0.
var brothers:=false
var ensemble:=false
var arrival_yaw:=0.
var lens_adjustment:=.0
const ACTING:={
	"ford":["promise/River","promise/Answer","promise/Indicate"],
	"drummer":["promise/RestDrummer","promise/Listen","promise/RestDrummer","promise/Answer"],
	"choice":["promise/Indicate","promise/Listen","promise/River"],
	"stones":["promise/River","promise/Answer"],
	"reed":["promise/Listen","promise/RestDrummer"],
	"gates":["promise/Indicate","promise/River"],
	"sister":["promise/Call","promise/RestDrummer","chapter/SitaInCourt","promise/Answer"],
	"reunion":["chapter/SitaInCourt","promise/Indicate","promise/RestPiper"],
	"threshold":["chapter/RestVishvamitra","promise/Salute","chapter/RestVishvamitra"],
	"city":["promise/Call","promise/Listen","chapter/SitaInCourt"],
	"shade":["promise/RestPiper","promise/River","promise/Answer"],
	"welcome":["promise/RestDrummer","promise/Answer","promise/Call"],
	"palace":["promise/Call","promise/Salute","promise/RestPiper"],
	"pool":["promise/Indicate","promise/River","promise/Listen"],
	"blue":["chapter/SitaInCourt","promise/Father","promise/Promise"],
	"assembly":["chapter/SitaInCourt","promise/Father","promise/Promise"],
	"return":["chapter/SitaInCourt","promise/Father","promise/Promise","promise/Blessing"],
	"evening":["promise/Listen","promise/Indicate"],
	"father":["promise/Father","promise/Salute","promise/RestElder"],
	"escort":["promise/RestElder","promise/Indicate","promise/Father"],
	"household":["promise/Father","promise/RestElder","promise/Indicate"],
	"lamps":["promise/Call","promise/Answer","promise/RestPiper"],
	"quiet":["promise/RestDrummer","promise/Word","promise/RestDrummer"],
	"home":["promise/Call","promise/Answer","promise/RestPiper"]
}
var look_history: Dictionary={}

var portrait:=preload("res://mithila/space/promise/focus.gd").new()

func start(owner) -> void:
	walk=owner
	view=owner.view
	hero=owner.hero
	cast=view.actors
	portrait.fit(view.camera)
	if view.quality==2:
		# Warm the same depth pass underneath the loading card.
		portrait.glass.set_shader_parameter("stop",.0)
		portrait.plane.show()

func showing(id: String,on: bool) -> void:
	cast[id].visible=on
	view.shadow_planes[id].visible=on and view.quality==0

# The quarter compiler reserves 2.1 m around each conversation. A
# second setup (checkpoint, camera reset) must not reject the host's
# own reserved place as a pedestrian obstruction.
static func host_mark(paths,target:Dictionary) -> Vector3:
	var at:=Vector3(target.x,0.,target.z)
	var wing:=Vector3(-1.19,0.,.27)
	if target.scene=="palace":wing=Vector3(1.22,0.,-.21)
	elif target.person=="dasharatha":wing=Vector3(1.13,0.,.28)
	elif target.person=="janaka":wing=Vector3(.25,0.,-1.13)
	var beside:=at+wing
	return beside if paths.clear_floor(Vector2(beside.x,beside.z)) else at

func change_cast(first: bool) -> void:
	companions=["lakshmana"]
	invited=[]
	var count: int=walk.step_id()
	match walk.area:
		"vigil":
			if count>=6: companions.append("dasharatha")
			if count>=9: companions.append("janaka")
	for target in walk.options:
		var id: String=target.person
		if target.scene=="threshold":id="vishvamitra"
		if id.is_empty() or id in companions or id in invited: continue
		invited.append(id)
		var who=cast[id]
		var at:=host_mark(walk.paths,target)
		who.walk_clearance=walk.paths
		if id=="malini" and hosts.has(id) and target.scene=="palace" and not first:
			hosts[id].relocate=at
			continue
		var duty:=DUTIES.new()
		hosts[id]=duty
		var heading:=atan2(hero.position.x-at.x,hero.position.z-at.z)
		duty.arrive(who,at,heading+.43,target.scene=="palace")
	for id: String in cast:
		showing(id,id=="rama" or id in companions or id in invited)
		cast[id].set_meta("waiting_host",id in invited)
		if id in companions and (first or cast[id].position.distance_to(hero.position)>9.):
			var n:=companions.find(id)
			cast[id].position=arrival_mark(n)
			cast[id].rotation.y=hero.rotation.y
		if id in companions: cast[id].walk_clearance=walk.paths

# At a boundary, clamping each actor to the nearest floor can put several
# bodies on the same square. Reserve a place for each arrival in turn.
func arrival_mark(n: int) -> Vector3:
	var across: Vector3=hero.global_basis.x.normalized()*(-1. if n%2==0 else 1.)
	var behind: Vector3=-hero.global_basis.z.normalized()
	var span:=1.24 if n<2 else 1.88
	var back:=1.04+.77*n
	var best: Vector3=hero.position
	var best_score:=-INF
	for wing in [span,span+.78,-span,-span-.84,.0]:
		for depth in [back,.16,-1.13,2.76,-2.24]:
			var mark: Vector3=safe_mark(hero.position+across*float(wing)+behind*float(depth))
			var gap: float=hero.position.distance_squared_to(mark)
			for j in n:
				gap=minf(gap,cast[companions[j]].position.distance_squared_to(mark))
			if gap>1.11:return mark
			if gap>best_score:
				best_score=gap
				best=mark
	return best

func safe_mark(at: Vector3) -> Vector3:
	var p:=Vector2(at.x,at.z)
	if walk.paths.can_stand(p): return at
	var point: Vector2=Vector2(walk.paths.nearest(p))*.5
	return Vector3(point.x,0.,point.y)

func mark_for_brother(anchor:Vector3,forward:Vector3) -> Vector3:
	# At a hard cut, settle the speaker across from the listener. A narrow
	# bridge or crowd may leave room only on the other side of the path.
	var best:=safe_mark(anchor+forward*1.66)
	var best_score:=-INF
	for angle:float in [.0,.46,-.46,.95,-.95,1.42,-1.42,2.19,-2.19,PI]:
		var mark:=safe_mark(anchor+forward.rotated(Vector3.UP,angle)*1.66)
		var gap:=mark.distance_to(anchor)
		var score:=-absf(gap-1.66)*3.-absf(angle)*.35
		for id:String in cast:
			if id in ["rama","lakshmana"] or not cast[id].visible:continue
			score-=maxf(.0,1.14-mark.distance_to(cast[id].position))*6.
		if score>best_score:
			best=mark
			best_score=score
		if score>-.02:return best
	return best

func room_for_cast(place:Vector3,anchor:Vector3,marks:Array[Vector3]) -> Vector3:
	# The nearest walkable cell may already be occupied, especially in a
	# narrow lane. Seat speakers first, then fit listeners around them.
	var arm:=place-anchor
	if arm.length()<.65:arm=lens_axis*1.7
	var best:=place
	var score:=-INF
	for angle:float in [.0,.47,-.47,.88,-.88,1.31,-1.31,1.85,-1.85,2.4,-2.4,PI]:
		for radius:float in [1.,1.43,.74,1.96]:
			var point:=safe_mark(anchor+arm.rotated(Vector3.UP,angle)*radius)
			var gap:=INF
			for other in marks:
				gap=minf(gap,point.distance_to(other))
			var merit:=minf(1.31,gap)-.06*point.distance_to(place)
			if merit>score:
				best=point
				score=merit
			if gap>=1.31 and angle==.0 and radius==1.:return point
	return best

func begin_shot() -> void:
	shared=walk.target.scene in ["assembly","return","blue"]
	before.clear()
	principal.clear()
	mark_positions.clear()
	for data in walk.lines:
		var id:=str(data[0]).to_lower()
		if id not in principal: principal.append(id)
	var anchor: Vector3=hero.position
	var facing: Vector3=walk.place(walk.target_point)-anchor
	if facing.length()<.32: facing=hero.global_basis.z.normalized()
	else: facing=facing.normalized()
	if shared:
		anchor=Vector3(0,0,-60) if walk.area=="court" else Vector3(0,0,-48)
		facing=Vector3.FORWARD
		for id: String in cast:
			before[id]=cast[id].transform
			showing(id,id in principal)
		if walk.target.scene=="blue":
			walk.stitch.open(self)
			return
	else:
		if "rama" not in principal: principal.append("rama")
		principal.erase("rama")
		principal.push_front("rama")
	brothers=principal.size()==2 and principal[1]=="lakshmana" and walk.lines[0][0]=="Lakshmana"
	ensemble="ketu" in principal or "malini" in principal
	# Keep the guide beside the road where Rama met her. Recentring
	# her in the lane here would put her in his first running stride.
	var corner:=false
	if walk.target.scene=="city":
		var toward:Vector3=cast.malini.position-anchor
		corner=toward.length()>=1.09 and toward.length()<=2.76
		if corner:facing=toward.normalized()
	var marks:Array[Vector3]=[]
	arrival_yaw=hero.rotation.y
	var selected:=anchor
	if brothers:
		selected=mark_for_brother(anchor,facing)
		if selected.distance_to(anchor)>.1:facing=(selected-anchor).normalized()
	lens_axis=Vector3(-facing.z,0.,facing.x)
	look_side=-1. if walk.leg%2==0 else 1.
	for i in principal.size():
		var id:=principal[i]
		var place:=anchor
		if i==1: place+=facing*1.66
		elif i==2: place+=facing*.74+lens_axis*look_side*1.26
		elif i==3: place+=facing*.81-lens_axis*look_side*1.37
		if ensemble:
			if corner and id=="malini":place=cast.malini.position
			elif i>0:place=room_for_cast(place,anchor,marks)
			marks.append(place)
		else:
			place=selected if brothers and i==1 else safe_mark(place)
		mark_positions[id]=place
		var person=cast[id]
		person.stop()
		if brothers or ensemble:
			person.travelling=false
		if brothers or ensemble or shared or not person.visible or person.position.distance_to(place)>5.5:
			person.position=place
			person.rotation.y=atan2(facing.x,facing.z)+(PI if i>0 else 0.)
		if ensemble and i>0:
			person.rotation.y=atan2(anchor.x-place.x,anchor.z-place.z)
		showing(id,true)
		if shared: person.rotation.y=PI if i==0 else .0
	if ensemble:
		for id:String in cast:
			var extra=cast[id]
			if id in principal or not extra.visible:continue
			var place:Vector3=extra.position
			for other in marks:
				if place.distance_to(other)>1.08:continue
				place=room_for_cast(place,anchor,marks)
				extra.position=place
				extra.rotation.y=atan2(anchor.x-place.x,anchor.z-place.z)
				extra.stop()
				extra.travelling=false
				break
			marks.append(place)
	arrival=0.

func end_shot() -> void:
	var stitching:bool=walk.target.scene=="blue"
	if stitching:walk.stitch.finish(self)
	portrait.plane.hide()
	if view.picture.material is ShaderMaterial:
		(view.picture.material as ShaderMaterial).set_shader_parameter("sita_portrait",0)
	if portrait.glass:portrait.glass.set_shader_parameter("palace_portrait",false)
	if brothers or walk.target.scene=="city":
		hero.rotation.y=arrival_yaw
		brothers=false
	for id: String in before: cast[id].transform=before[id]
	for id: String in cast:
		showing(id,id=="rama" or id in companions or id in invited)
		cast[id].stop()
	if shared: view.has_shown=false
	shared=false
	view.manual_camera=false
	view.pitch=.19
	view.distance=3.81
	view.yaw=wrapf(hero.rotation.y+PI,-PI,PI)
	if stitching:walk.stitch.across(walk,.0)

func speaker_changed() -> void:
	sita_memory=false
	var last:=speech
	speech=str(walk.lines[walk.line][0]).to_lower()
	partner=principal[0]
	if speech==partner and principal.size()>1: partner=principal[1]
	if walk.line>0 and last!=speech and last in principal: partner=last
	if walk.line==0 and walk.lines.size()>1 and str(walk.lines[1][0]).to_lower()!=speech:
		partner=str(walk.lines[1][0]).to_lower()
	focus_delay=.09
	camera_change=true

func portrait_space(eye:Vector3,subject:String) -> float:
	# Project the cast into the line of sight at the cut. Pay special
	# attention to a traveller standing beside the camera, where the
	# silhouette of his shoulders can fill the entire foreground.
	var target:Vector3=cast[subject].eye_position()
	var ray:=target-eye
	var square:=maxf(.01,ray.length_squared())
	var clearance:=2.
	for id:String in cast:
		if id==subject or not cast[id].visible:continue
		var other=cast[id]
		var anchor:Vector3=other.position+Vector3.UP*1.51
		var u:=clampf((anchor-eye).dot(ray)/square,.0,1.)
		var radius:=.345 if id in ["rama","lakshmana"] else .303
		var gap:=eye.lerp(target,u).distance_to(anchor)-radius
		if id in ["rama","lakshmana"]:
			var shoulder:Vector3=other.to_global(Vector3(.20,1.67,-.175))
			var v:=clampf((shoulder-eye).dot(ray)/square,.0,1.)
			gap=minf(gap,eye.lerp(target,v).distance_to(shoulder)-.282)
		clearance=minf(clearance,gap)
	return clearance

func clear_portrait(focus:Vector3,eye:Vector3,both:bool) -> float:
	var arm:=eye-focus
	var best:=.0
	var score:=-INF
	for arc:float in [.0,.17,-.17,.36,-.36,.58,-.58,.83,-.83,1.12,-1.12,1.61,-1.61]:
		var trial:Vector3=view.clear_sight(focus,focus+arm.rotated(Vector3.UP,arc))
		var room:=portrait_space(trial,speech)
		if both:room=minf(room,portrait_space(trial,partner))
		var shortening:=maxf(.0,arm.length()*.94-trial.distance_to(focus))
		var merit:=minf(.145,room)-.094*absf(arc)-shortening*.40
		if merit>score:
			score=merit
			best=arc
		if room>.149 and shortening<=.001:break
	return best

func frame_scene(dt: float) -> void:
	if walk.target.scene=="blue":
		walk.stitch.frame(self,dt)
		return
	var subject=cast[speech]
	var listener=cast[partner]
	var h: Vector3=subject.position
	var l: Vector3=listener.position
	var gaze: Vector3=l-h
	if gaze.length()<.01: gaze=subject.global_basis.z
	gaze=gaze.normalized()
	var across:=Vector3(-gaze.z,0.,gaze.x)
	if across.dot(lens_axis)<0.: across=-across
	across*=-look_side
	var t:=smoothstep(.0,walk.line_time,walk.line_clock)
	var paired:=false
	var group: bool=(walk.line==0 and walk.target.scene not in ["home","return","sister","father","welcome","household","drummer","potter","weaver","lamps","palace","shade","flowers"]) or (walk.line==walk.lines.size()-1 and principal.size()>2)
	# Hold the two-shot until she begins to describe the sound of the
	# court. Cut once and let her close and reopen her eyes in frame.
	if speech=="sita" and walk.target.scene=="blue" and walk.line==0 and walk.line_clock>=1.94:
		group=false
		if not sita_memory:
			sita_memory=true
			camera_change=true
	var focus: Vector3
	var eye: Vector3
	var fov:=36.
	if speech=="ketu" and not group:
		var height:float=subject.eye_position().y
		if walk.target.scene=="drummer" and walk.line==0:
			# Start on his drum and the hand that keeps the beat. Push
			# closer as he explains why his sister is out of sight.
			var ease_in:=smoothstep(.071,.973,t)
			focus=h+Vector3.UP*(height-.30+.167*ease_in)+.12*gaze
			eye=h+across*(1.23-.317*ease_in)+gaze*(1.917-.521*ease_in)+Vector3.UP*(height+.041)
			fov=34.92-5.64*ease_in
		else:
			focus=h+Vector3.UP*(height-.142)+.07*gaze
			eye=h+across*(.863+.169*t)+gaze*(1.462-.20*t)+Vector3.UP*(height+.061-.022*t)
			fov=29.35
	elif speech=="malini" and not group:
		# Start low enough to see what she was holding. During her
		# first line the hand comes up as she remembers the refrain.
		var height:float=subject.eye_position().y
		if walk.target.scene=="sister" and walk.line==0:
			var advance:=smoothstep(.056,.726,t)
			focus=h+Vector3.UP*(height-.274+.156*advance)+.094*gaze
			eye=h+across*(.926-.17*advance)+gaze*(2.17-.737*advance)+Vector3.UP*(height+.043-.021*advance)
			fov=34.2-7.38*advance
		elif walk.target.scene in ["palace","weaver","shade","lamps","flowers"] and walk.line==0:
			focus=h+Vector3.UP*(height-.177+.104*t)+.079*gaze
			eye=h+across*(.704+.114*t)+gaze*(1.88-.293*t)+Vector3.UP*(height+.012)
			fov=32.74-.7*t
		else:
			focus=h+Vector3.UP*(height-.116)+.086*gaze
			eye=h+across*(.809-.103*t)+gaze*(1.507-.086*t)+Vector3.UP*(height+.047-.037*t)
			fov=27.59
	elif speech=="sita" and not group and walk.target.scene in ["return","assembly","blue"]:
		# Keep her opening gesture in view, then ease closer as she
		# answers her father. Leave room in the direction of his face.
		var height:float=subject.eye_position().y
		var answer:bool=walk.line==2
		var push:=smoothstep(.075,.925,t)
		var lift:=.241-.099*push if answer else .187-.062*push
		focus=h+Vector3.UP*(height-lift)+(.121-.041*push)*gaze
		eye=h+across*(.892-.121*push)+gaze*(1.74-.41*push)+Vector3.UP*(height+.039-.043*push)
		fov=lerpf(32.4 if answer else 29.3,25.6,push)
		if sita_memory:
			focus=h+Vector3.UP*(height-.073)+.211*gaze-.049*across
			eye=h+across*(.538-.09*push)+gaze*(1.766-.386*push)+Vector3.UP*(height+.106-.048*push)
			fov=17.25
	elif brothers and walk.line==0 and walk.target.scene in ["pool","drums","evening","sun","stones","gates"]:
		# After the two-shot at the ford the brothers already have their
		# places on screen. Hold this side of the line through the reply.
		group=false
		var height:float=clampf(subject.eye_position().y,1.41,1.77)
		if walk.target.scene=="evening":
			# Give the riders a little space, then stay with the change
			# in his face when he mentions his father's chariot.
			var move:=smoothstep(.015,.86,t)
			focus=h+Vector3.UP*(height-.206+.103*move)+gaze*(.161-.074*move)
			eye=h+across*(1.18-.46*move)+gaze*(1.77-.28*move)+Vector3.UP*(height+.048-.059*move)
			fov=31.42-7.14*move
		elif walk.target.scene in ["drums","pool"]:
			# The palms come up in the question. Open on the whole
			# gesture and let the smile finish it.
			var move:=smoothstep(.148,.974,t)
			focus=h+Vector3.UP*(height-.225+.095*move)+gaze*(.136-.044*move)
			eye=h+across*(.913+.045*move)+gaze*(1.926-.493*move)+Vector3.UP*(height+.035-.041*move)
			fov=32.4-5.26*move
		else:
			# Keep the pointing hand in shot at the channels and the
			# embroidered sign. Leave room in the direction of his look.
			var move:=smoothstep(.0,.83,t)
			focus=h+Vector3.UP*(height-.251+.053*move)+gaze*(.238-.061*move)
			eye=h+across*(1.48-.309*move)+gaze*(1.973-.241*move)+Vector3.UP*(height+.116-.056*move)
			fov=32.79-1.63*move
	elif brothers and walk.line==0:
		paired=true
		# First establish both travellers, then edge towards the speaker.
		# Keep space between the hands and the caption panel.
		var distance:=h.distance_to(l)
		var height:float=clampf(subject.eye_position().y,1.45,1.76)
		var travel:=smoothstep(.04,.96,t)
		focus=h+gaze*distance*(.47-.039*travel)+Vector3.UP*(height-.274+.077*travel)
		eye=h+across*(2.97-.19*travel)+gaze*(1.68+.43*travel)+Vector3.UP*(height+.018)
		fov=35.5-.91*travel
	elif group:
		var midpoint: Vector3=h.lerp(l,.5)
		if principal.size()>2: midpoint=midpoint.lerp(cast[principal[2]].position,.16)
		focus=midpoint+Vector3.UP*(1.21+.073*t)
		eye=midpoint+across*(3.62-.43*t+clampf(h.distance_to(l)-1.6,0.,1.86))+.61*gaze+Vector3.UP*1.58
		eye+=gaze*(.43*t-.21)
		fov=36.8-1.13*t
	else:
		var height: float=clampf(subject.eye_position().y,1.37,1.78)
		focus=h+Vector3.UP*(height-.185)+.13*gaze
		eye=h+gaze*(1.56-.19*t)+across*(.87+.115*t)+Vector3.UP*(height+.054-.041*t)
		fov=30.8-2.82*t
		if speech=="lakshmana" and walk.target.scene in ["ford","choice","reunion","shade","pool","lotus","household"]:
			focus+=.109*gaze-Vector3.UP*.044
			eye+=across*.42+gaze*.24
			fov=32.8
	if camera_change:lens_adjustment=clear_portrait(focus,eye,group)
	if not is_zero_approx(lens_adjustment):
		eye=focus+(eye-focus).rotated(Vector3.UP,lens_adjustment)
	var checked: Vector3=view.clear_sight(focus,eye)
	if checked.distance_to(focus)<1.18:
		var opposite: Vector3=view.clear_sight(focus,eye-across*(eye-focus).dot(across)*2.)
		if opposite.distance_to(focus)>checked.distance_to(focus): checked=opposite
	view.frame(checked,focus,fov,dt,camera_change and (walk.line>0 or shared or brothers or ensemble or sita_memory))
	# During a cut keep the leading face in focus. Establishing shots
	# and wide two-shots retain both characters and their surroundings.
	var frame_width:=.0
	if view.quality>=1 and not group and not paired:
		var rack:=smoothstep(.0,.38,walk.line_clock) if walk.line==0 else 1.
		frame_width=rack*(.919 if fov>30. else 1.126)
	portrait.glass.set_shader_parameter("street_portrait",speech=="malini")
	portrait.rack(view,subject.eye_position(),frame_width)
	if view.picture.material is ShaderMaterial:
		(view.picture.material as ShaderMaterial).set_shader_parameter("sita_portrait",3 if sita_memory and speech=="sita" else 0)
	if portrait.glass:portrait.glass.set_shader_parameter("palace_portrait",sita_memory and speech=="sita")
	camera_change=false

func follow_mark(index: int) -> Vector3:
	if walk.area=="ford" and walk.crossing_party.active:return walk.crossing_party.partner
	var route: PackedVector3Array=walk.footpath
	var at: Vector3=hero.position
	var heading: Vector3=hero.global_basis.z.normalized()
	var rung:=1.11+index*.95
	var trail:=at-heading*rung
	if route.size()>3:
		var i:=maxi(0,route.size()-1-roundi(rung/.326))
		trail=route[i]
		heading=(route[mini(i+3,route.size()-1)]-trail).normalized()
	var wing:=Vector3(-heading.z,0.,heading.x)
	var wide: float=[1.19,-1.27,1.94][mini(index,2)]
	if walk.area=="ford" and ((trail.z>20. and trail.z<44.) or (trail.z> -23. and trail.z<8.) or (trail.z> -65. and trail.z< -44.)):
		wide=0.
	var point:=trail+wing*wide
	if walk.paths.can_stand(Vector2(point.x,point.z)): return point
	if wide!=.0:
		# Keep the trailing pair apart at the edge of a street or courtyard.
		var shoulder: Vector3=safe_mark(point)
		if shoulder.distance_squared_to(at)>1. and shoulder.distance_squared_to(point)<12.25:return shoulder
	return safe_mark(trail)

func room_to_pass(id: String,person,wish: Vector3) -> Vector3:
	var correction:=Vector3.ZERO
	for actor: String in cast:
		var other=cast[actor]
		if actor==id or not other.visible: continue
		var space: Vector3=person.position-other.position
		space.y=.0
		var gap:=space.length()
		if gap>1.88:continue
		var closing: Vector3=space+(wish-other.velocity)*.21
		var separation:=.93 if actor=="ketu" or id=="ketu" else .79
		if gap<separation:
			var side: Vector3=space/gap if gap>.002 else (Vector3.RIGHT if actor<id else Vector3.LEFT)
			correction+=side*(separation-gap)*(4.4 if actor==view.lead else 2.96)
		elif closing.length_squared()<separation*separation and closing.dot(space)>.0:
			correction+=space.normalized()*(separation-closing.length())*3.47
	return (wish+correction).limit_length(3.37)

func outside_shot(point:Vector3, planes:Array[Plane]) -> bool:
	# Check the full silhouette. The head or the hands can still be on
	# screen when a single point at chest height has left the frame.
	for plane in planes:
		if plane.distance_to(point+Vector3.UP*.99)>.66+.86*absf(plane.normal.y):return true
	return false

func catch_up(person,mark:Vector3) -> bool:
	var planes:Array[Plane]=view.camera.get_frustum()
	if not outside_shot(person.position,planes):return false
	# Re-enter on foot. If the usual place is visible, use a clear step
	# behind the camera from the route the player has already walked.
	if not outside_shot(mark,planes):
		var path:PackedVector3Array=walk.footpath
		var limit:float=person.position.distance_squared_to(mark)
		var found:=false
		for i in range(path.size()-1,-1,-1):
			var p:=path[i]
			if p.distance_squared_to(mark)>=limit or not outside_shot(p,planes):continue
			if not walk.paths.can_stand(Vector2(p.x,p.z)):continue
			mark=p
			found=true
			break
		if not found:return false
	person.stop()
	person.position=mark
	return true

func update(dt: float,initial:=false) -> void:
	if walk.phase=="scene":
		while_speaking(dt)
		return
	if walk.area=="court":walk.stitch.on_bank(self,dt)
	for id: String in cast:
		if walk.area=="court" and id in ["sita","janaka","vishvamitra"]:continue
		if id==view.lead:
			if initial: hero.walk(Vector3.ZERO,0.,walk.paths.LIMITS,0.)
			continue
		var person=cast[id]
		if not person.visible: continue
		var amount: float=view.performance_delta(id,dt,false)
		if amount<0.: continue
		var wish:=Vector3.ZERO
		if id in companions:
			var mark:=follow_mark(companions.find(id))
			var gap: Vector3=mark-person.position
			if gap.length()>.19 and not (gap.length()>5.15 and catch_up(person,mark)):
				wish=gap.normalized()*minf(6.1 if id=="lakshmana" else 3.17,gap.length()*2.18)
			wish=room_to_pass(id,person,wish)
			if wish.length()<.14:wish=Vector3.ZERO
		else:
			person.spoken_line=-1
			hosts[id].work(person,hero,amount,walk.clock,view.camera)
			if view.shadow_planes[id].visible:view.shadows[id].sample(person.position)
			continue
		person.spoken_line=-1
		var resting:bool=wish.length()<.51
		var attention:Vector3=hero.eye_position() if resting else Vector3.INF
		if walk.phase=="roam":
			person.response.companion.notice(person,id,hero,cast,companions,invited,walk.area,amount)
		if resting and id in ["janaka","dasharatha"]:
			var tick:float=walk.clock+(1.16 if id=="janaka" else .0)
			if sin(.73*tick)>.08:
				attention=person.to_global(Vector3(1.51*sin(.87*tick),1.47+.24*sin(1.75*tick),2.6))
		person.walk(wish,amount,walk.paths.LIMITS,walk.clock,{},0.,attention)
		if view.shadow_planes[id].visible: view.shadows[id].sample(person.position)

	keep_space(dt,initial)

# The animation owns the feet during a pivot, so intention-based steering
# alone cannot keep a follower clear when someone doubles back. Resolve only
# the remaining overlap. Never move Rama, a quest destination, or a set piece.
func keep_space(dt: float,initial: bool) -> void:
	if companions.is_empty(): return
	var limit:=1. if initial else clampf(2.55*dt,.015,.21)
	for k in 2:
		var bumped:=false
		for i in companions.size():
			var id:=companions[i]
			var actor=cast[id]
			if not actor.visible:continue
			for other_id: String in cast:
				if other_id==id or not cast[other_id].visible: continue
				var j:=companions.find(other_id)
				if j>=0 and j<i:continue
				var other=cast[other_id]
				var gap: Vector3=actor.position-other.position
				var clearance:=.81 if id=="ketu" or other_id=="ketu" else .695
				if gap.length_squared()>=clearance*clearance:continue
				var d:=gap.length()
				var axis: Vector3=gap/d if d>.002 else (Vector3.RIGHT if i%2==0 else Vector3.LEFT)
				var push:=minf(limit,clearance-d)
				var solved:=move_clear(actor,axis,push if j<0 else .5*push)
				if j>=0:
					solved+=move_clear(other,-axis,push-solved)
					if push>solved+.005:move_clear(actor,axis,push-solved)
				elif push>solved+.01:
					# Step sideways around a column when backing away is impossible.
					var side:=Vector3(-axis.z,0,axis.x)
					if actor.velocity.dot(side)<.0:side=-side
					if move_clear(actor,side,push)<.005:move_clear(actor,-side,push)
				bumped=true
		if not bumped:break

func move_clear(person,axis: Vector3,amount: float) -> float:
	var old: Vector3=person.position
	var next: Vector3=walk.paths.slide(old,old+axis*amount)
	if next==old:return .0
	person.position=next
	var into: float=person.velocity.dot(axis)
	if into<0.:person.velocity-=axis*into
	return clampf((next-old).dot(axis),.0,amount)

func while_speaking(dt: float) -> void:
	if walk.target.scene=="blue":
		walk.stitch.act(self,dt)
		return
	arrival+=dt
	var data: Array=walk.lines[walk.line]
	var voice: Dictionary=walk.director.audio.take(data[2])
	var speech_at: float=walk.director.audio.dialogue_seconds(walk.line_clock)
	for id: String in cast:
		var person=cast[id]
		if not person.visible: continue
		var leading:=id==speech
		var other=cast[partner if leading else speech]
		var gaze: Vector3=other.eye_position()
		var delta: Vector3=other.position-person.position
		var wanted:=atan2(delta.x,delta.z)
		var offset: Vector3=mark_positions.get(id,person.position)-person.position
		var line: int=walk.line
		person.spoken_line=-1
		person.response.cue(id,walk.target.scene,line,speech,"",speech_at,voice)
		if id!="rama" and offset.length()>.13 and arrival<2.62:
			person.walk(offset.normalized()*minf(offset.length()*2.47,1.63),dt,walk.paths.LIMITS,walk.clock,voice if leading else {},speech_at,gaze)
		else:
			if person.travelling or person.pivot_span>0.:
				person.stop()
				person.travelling=false
			var error: float=angle_difference(person.rotation.y,wanted)
			if absf(error)>.26:
				var goal:=wanted-clampf(error,-.198,.198)
				person.rotation.y=lerp_angle(person.rotation.y,goal,1.-exp(-4.35*dt))
			var take: String=person.rest_clip
			if leading:
				var list: Array=ACTING.get(walk.target.scene,[])
				take=list[line] if line<list.size() else {"rama":"promise/Answer","sita":"chapter/SitaInCourt","malini":"chapter/SitaInCourt","janaka":"chapter/Welcome","ketu":"promise/RestDrummer","lakshmana":"promise/Listen"}.get(id,person.rest_clip)
			# Let a listener respond to the line after hearing the opening
			# words. Keep the speaking actor's authored hand and face tracks.
			var listening:=not leading and id in ["janaka","dasharatha","vishvamitra","malini"]
			var cue_time:float=walk.line_clock-(.47+.18*float(line%3))
			if listening and cue_time>.0 and cue_time<3.21:
				take={"janaka":"chapter/WitnessJanaka","dasharatha":"promise/WitnessElder",
					"vishvamitra":"promise/Listen","malini":"promise/RestPiper"}[id]
				if cue_time<.58:gaze=other.palm(true).lerp(gaze,smoothstep(.0,.58,cue_time))
			if leading and person.phrases and person.phrases.available(voice):
				take=person.rest_clip
			if not person.player.has_animation(take): take=person.rest_clip
			var mood: String="warm" if walk.area!="vigil" else "tender"
			var at: float=speech_at if leading else walk.clock
			if listening and take!=person.rest_clip:at=cue_time
			if leading and take!=person.rest_clip:
				var span: float=person.player.get_animation(take).length
				at=clampf(speech_at/maxf(1.,walk.line_time-.42),0.,1.)*span
			if id=="sita":person.phrases.cue(walk.target.scene,line,walk.line_clock)
			person.acting(take,dt,at,walk.clock,voice if leading else {},speech_at,mood,gaze,take==person.rest_clip)
		if view.shadow_planes[id].visible: view.shadows[id].sample(person.position)
