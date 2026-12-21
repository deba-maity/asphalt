extends "res://mithila/space/kosala/direction.gd"

const ROLES:={"atri":"valmiki","anasuya":"mother","viradha":"guha","tumburu":"prince",
	"sharabhanga":"valmiki","sutikshna":"bharadvaja","mala":"potter","venu":"pilot",
	"agastya":"vasishtha","shurpanakha":"kaikeyi","khara":"warden","dushana":"guha","trishira":"guha"}
const STAGING:={
	"fabric":["sita","mother"],"seizure":["rama","guha","lakshmana","sita"],
	"boonv":["guha","rama","sita","lakshmana"],"steelv":["guha","rama","lakshmana","sita"],
	"releasev":["guha","rama","lakshmana","prince"],"brotherv":["potter","pilot","sita","rama"],
	"agastyabow":["vasishtha","rama","sita","lakshmana"],
	"wing":["rama","lakshmana","sita"],"perch":["sita","rama","lakshmana"],
	"stranger":["kaikeyi","rama","lakshmana","sita"],"scars":["kaikeyi","rama","lakshmana","sita"],
	"appeal":["kaikeyi","warden"],"secondappeal":["kaikeyi","warden"],
	"axe":["guha"],"iron":["guha","rama"],"trio":["rama","pilot","ferryman","warden"],
	"captains":["warden"],"three":["guha","rama","warden"],"onfoot":["guha","rama"],
	"challenge":["warden","rama"],"shattered":["rama","warden"],"brokenwheel":["rama","warden"],
	"sala":["warden","rama"],"indra":["rama","warden"],"quiet":["rama","warden"],
	"recovery":["rama","sita","lakshmana"],"embersv":["sita","rama","lakshmana"]}

const MOMENTS=preload("res://mithila/space/dandaka/passages.gd")
var moment
var struggle:=preload("res://mithila/space/dandaka/struggle.gd").new()

func gather(group) -> Array:
	if scene in STAGING:return STAGING[scene]
	var actors:Array=[]
	for row in group.walk.lines:
		var id:String=row[0].to_lower()
		id=ROLES.get(id,id)
		if id in group.cast and id not in actors:actors.append(id)
	for id in [group.view.lead]+Array(group.companions):
		if id not in actors and actors.size()<4:actors.append(id)
	return actors

func begin(group) -> void:
	var w=group.walk
	scene=w.passage
	names=gather(group)
	previous.clear()
	anchor=w.props.stage(scene,w.place(w.target_point))
	front=Vector3.BACK
	side=Vector3.RIGHT
	var marks:=[Vector2(-.814,.0),Vector2(.815,.0),Vector2(-1.88,-.79),Vector2(1.91,-.59)]
	if names.size()==1:marks[0]=Vector2.ZERO
	if scene in ["fabric","recovery","homev","warning","brotherv","embersv","agastyabow"]:
		marks=[Vector2(-.46,.043),Vector2(.46,.0),Vector2(-1.49,-.62),Vector2(1.55,-.79)]
	if scene=="listenbow":
		# The cave lip reaches past the dialogue point at forehead height.
		# Keep Sita on the same mark outside it throughout both shots.
		marks[names.find("sita")]=Vector2(1.106,.336)
	if scene in ["seizure","boonv","steelv","releasev"]:
		marks=[Vector2(-1.28,.51),Vector2(1.32,-.81),Vector2(-2.41,.23),Vector2(2.75,-.47)]
	if scene in ["challenge","brokenwheel","onfoot","sala","indra","shattered","quiet"]:
		marks=[Vector2(-1.86,.452),Vector2(1.95,-1.75),Vector2(-2.91,-.67)]
	for id:String in group.cast:
		var who=group.cast[id]
		previous[id]=[who.transform,who.visible]
		group.showing(id,id in names)
		if id not in names:continue
		var p:Vector2=marks[names.find(id)]
		who.stop()
		who.position=anchor+side*p.x+front*p.y
		who.set_meta("waiting_host",false)
		who.rotation.y=atan2(-p.x,.21)
		who.pose(who.rest_clip,.03,.0)
	if scene=="homev" and w.props.bench:w.props.bench.staged()
	if scene=="warning":
		moment=preload("res://mithila/space/dandaka/parable.gd").new()
		moment.start(w,scene,anchor)
	elif scene=="tenrains":
		moment=preload("res://mithila/space/dandaka/tenrains.gd").new()
		moment.start(w,scene,anchor)
	elif scene=="fabric":
		moment=preload("res://mithila/space/dandaka/silk.gd").new()
		moment.start(w,scene,anchor)
	elif scene in MOMENTS.SCENES:
		moment=MOMENTS.new()
		moment.start(w,scene,anchor)
	w.view.has_shown=false
	w.view.manual_camera=false
	w.district.crowd.direct(true)
	shot=-1
	speaker=""

func end(group) -> void:
	if moment:
		moment.leave()
		moment=null
	super.end(group)

func change(group) -> void:
	var last:=speaker
	super.change(group)
	speaker=ROLES.get(speaker,speaker)
	if last!=speaker and last in names:listener=last
	elif listener==speaker and names.size()>1:listener=names[1]
	if scene=="releasev":
		var freed:bool=group.walk.line>=3
		group.showing("guha",not freed)
		group.showing("prince",freed)
		if freed:
			group.cast.prince.position=anchor-side*1.28
			listener="rama"
	if scene=="quiet":group.showing("warden",false)

func sita_reply(group,dt:float,t:float) -> void:
	# Stay on the open side of the eyeline. Leave room toward Anasuya
	# or Rama on the right, and toward Lakshmana on the left in the cave.
	var w=group.walk
	var eyes:Vector3=group.cast.sita.eye_position()
	var axis:=Vector3(.875,.0,.484)
	var advance:=t
	if scene=="warning":
		# Keep Lakshmana clear of her silhouette beyond the near bank.
		axis=Vector3(.669,.0,.743)
		advance=smoothstep(.22,.96,t)
	elif scene=="listenbow":
		axis=Vector3(-.918,.0,.397)
	var room:=Vector3(axis.z,.0,-axis.x)*signf(axis.x)
	var height:=.097 if scene=="warning" else .031
	var span:=lerpf(1.542,1.339,advance)
	if scene=="warning":span+=.079
	var camera:=eyes+axis*span+Vector3.UP*height
	var aim:=eyes+room*lerpf(.102,.078,advance)-Vector3.UP*lerpf(.097,.076,advance)
	w.view.frame(camera,aim,24.5,dt,instant or shot!=w.line)
	group.portrait.rack(w.view,eyes,1.13)
	instant=false
	shot=w.line

func camera(group,dt:float) -> void:
	var w=group.walk
	var t:=smoothstep(.0,w.line_time,w.line_clock)
	if moment:
		var frame:Array=moment.lens(w.line,t)
		if not frame.is_empty():
			w.view.frame(frame[0],frame[1],frame[2],dt,instant or frame[3])
			# Release focus for the wide handover after Sita's memory.
			if scene=="fabric" and w.line==4:group.portrait.plane.hide()
			instant=false
			return
	if speaker=="sita" and (scene=="listenbow" or (scene=="fabric" and beat=="smile") or (scene=="warning" and beat=="warn")):
		sita_reply(group,dt,t)
		return
	if scene in ["seizure","steelv"] and (w.line==0 or speaker=="guha"):
		var face:Vector3=group.cast.guha.eye_position()
		var general:bool=w.line==0 and scene!="releasev"
		var centre:Vector3=anchor+Vector3.UP*1.89 if general else face-Vector3.UP*.256
		var offset:=Vector3(1.-t*1.33,.02,8.-.51*t) if general else Vector3(1.7 if scene!="seizure" else -1.7,-.76,2.74-.54*t)
		w.view.frame(centre+offset,centre,36.,dt,instant)
		instant=false
		return
	if scene=="shattered":
		var archer=group.cast.rama
		var target:Vector3=archer.eye_position()-Vector3.UP*.253
		if w.line==0:
			var side:=smoothstep(.323,.782,t)
			var lens:=Vector3(1.319+.54*side,.13-.217*side,3.097-2.19*side)
			w.view.frame(target+lens,target+Vector3(.369-.261*side,-.117*side,.0),36.,dt,instant)
		else:
			w.view.frame(target+Vector3(1.67,-.26,1.719-.351*t),target+Vector3.UP*.156,33.,dt,instant)
		instant=false
		return
	super.camera(group,dt)

func play(group,dt:float) -> void:
	super.play(group,dt)
	var w=group.walk
	var f:=smoothstep(.0,w.line_time,w.line_clock)
	if moment:
		moment.pose(f)
	elif scene=="embersv":
		w.props.bench.seated()
	elif scene=="agastyabow":
		w.props.heirloom.offer(anchor,w.line,f)
	elif scene=="shattered":
		w.props.heirloom.break_bow(w.line,f)
		if w.line==0:w.props.plate.shatter(f)
		else:w.props.plate.discard()
	elif scene=="seizure":
		var giant=group.cast.guha
		giant.rotation.y=-.461
		struggle.seize(w,giant,w.acting_clock,.186+.177*sin(w.acting_clock*1.544))
	elif scene=="steelv":
		var giant=group.cast.guha
		giant.rotation.y=.461
		struggle.brothers(w,giant,w.acting_clock,.253+.195*sin(3.4*w.acting_clock),0)
	elif scene in ["perch","wing"] and w.props.eagle:
		for id in names:
			var who=group.cast[id]
			var toward:Vector3=w.props.eagle.position-who.position
			who.rotation.y=rotate_toward(who.rotation.y,atan2(toward.x,toward.z),dt*3.)
