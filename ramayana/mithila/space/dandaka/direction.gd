extends "res://mithila/space/kosala/direction.gd"

const ROLES:={"atri":"valmiki","anasuya":"mother","viradha":"guha","tumburu":"prince",
	"sharabhanga":"valmiki","sutikshna":"bharadvaja","mala":"potter","venu":"pilot",
	"agastya":"vasishtha","shurpanakha":"kaikeyi","khara":"warden","dushana":"guha","trishira":"guha"}
const STAGING:={
	"fabric":["sita","mother"],"seizure":["rama","guha","lakshmana","sita"],
	"boonv":["guha","rama","sita","lakshmana"],"steelv":["guha","rama","lakshmana","sita"],
	"releasev":["guha","rama","lakshmana","prince"],"brotherv":["potter","pilot","sita","rama"],
	"wing":["rama","lakshmana","sita"],"perch":["sita","rama","lakshmana"],
	"stranger":["kaikeyi","rama","lakshmana","sita"],"scars":["kaikeyi","rama","lakshmana","sita"],
	"appeal":["kaikeyi","warden"],"secondappeal":["kaikeyi","warden"],
	"axe":["guha"],"iron":["guha","rama"],"trio":["rama","pilot","ferryman","warden"],
	"captains":["warden"],"three":["guha","rama","warden"],"onfoot":["guha","rama"],
	"challenge":["warden","rama"],"shattered":["rama","warden"],"brokenwheel":["rama","warden"],
	"sala":["warden","rama"],"indra":["rama","warden"],"quiet":["rama","warden"],
	"recovery":["rama","sita","lakshmana"],"embersv":["sita","rama","lakshmana"]}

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
	if scene in ["fabric","recovery","homev","warning","brotherv","embersv"]:
		marks=[Vector2(-.46,.043),Vector2(.46,.0),Vector2(-1.49,-.62),Vector2(1.55,-.79)]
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
	w.view.has_shown=false
	w.view.manual_camera=false
	w.district.crowd.direct(true)
	shot=-1
	speaker=""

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

func camera(group,dt:float) -> void:
	var w=group.walk
	var t:=smoothstep(.0,w.line_time,w.line_clock)
	if scene in ["seizure","boonv","steelv","releasev"] and (w.line==0 or speaker=="guha"):
		var face:Vector3=group.cast.guha.eye_position()
		var general:bool=w.line==0 and scene!="releasev"
		var centre:Vector3=anchor+Vector3.UP*1.89 if general else face-Vector3.UP*.256
		var offset:=Vector3(1.-t*1.33,.02,8.-.51*t) if general else Vector3(1.7 if scene!="seizure" else -1.7,-.76,2.74-.54*t)
		w.view.frame(centre+offset,centre,36.,dt,instant)
		instant=false
		return
	super.camera(group,dt)

func play(group,dt:float) -> void:
	super.play(group,dt)
	var w=group.walk
	var f:=smoothstep(.0,w.line_time,w.line_clock)
	if scene=="seizure":
		var giant=group.cast.guha
		giant.rotation.y=-.461
		struggle.seize(w,giant,w.acting_clock,.186+.177*sin(w.acting_clock*1.544))
	elif scene=="steelv":
		var giant=group.cast.guha
		giant.rotation.y=.461
		struggle.brothers(w,giant,w.acting_clock,.253+.195*sin(3.4*w.acting_clock),0)
	elif scene=="releasev" and w.line<3:
		var giant=group.cast.guha
		giant.rotation.z=1.31
		giant.position.y=-.17-(3.72*f if w.line==2 else 0.)
	elif scene=="scars" and w.line>0:
		group.cast.kaikeyi.rotation.y=lerp_angle(-1.61,-2.38,f)
	elif scene in ["perch","wing"] and w.props.eagle:
		for id in names:
			var who=group.cast[id]
			var toward:Vector3=w.props.eagle.position-who.position
			who.rotation.y=rotate_toward(who.rotation.y,atan2(toward.x,toward.z),dt*3.)
