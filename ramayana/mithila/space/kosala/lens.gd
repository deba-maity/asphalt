extends RefCounted
# Plan a reverse once at the cut. Leave some space on the side of the
# speaker's gaze, and score both foreground and background clearances.
var arm:=Vector3.ZERO
var facing:=Vector3.ZERO
var frame_count:=0
var anchor:=Vector3.ZERO
var tracking:=Vector3.ZERO
var elevation:=.0
var tight:=false
var intimate:=false
var sita_reply:=false
var coverage:=.0

func score(take,group,face:Vector3,direction:Vector3,span:float,ideal:Vector3) -> float:
	var eye:=face+direction*span
	var length:=span
	if not take.scene in group.walk.props.INDOORS:
		var reach:Vector3=group.view.clear_sight(face,eye)
		length=reach.distance_to(face)
	var merit:=direction.dot(ideal)*1.55
	merit-=3.6*maxf(.0,.97-length/span)
	var margin:=direction.dot(take.front)
	if margin<.23:merit-=3.*(.23-margin)
	var tangent:=direction.cross(Vector3.UP)
	for id:String in take.names:
		if id==take.speaker:continue
		var who=group.cast[id]
		var relative:Vector3=who.eye_position()-face
		var u:=relative.dot(direction)
		var gap:=absf(tangent.dot(relative))
		var depth:float=(span-u)/span
		# A listener behind the subject must leave clear air around the
		# head. In front, allow a shoulder at the edge of the composition.
		if u<.0:
			merit-=6.2*maxf(.0,.381*depth+.139-gap)
		elif depth>-.36:
			merit-=9.1*maxf(.0,.39+.542*depth-gap)
			if gap>.68 and u<1.1 and take.listener==id:merit+=.068
		var around:=eye.distance_to(who.eye_position())
		if around<.74:merit-=7.*(.74-around)
	return merit

func cut(take,group,look:Vector3) -> void:
	var principal=group.cast[take.speaker]
	var other=group.cast[take.listener]
	var talk:Vector3=other.position-principal.position
	talk.y=.0
	if talk.length()<.1:talk=take.front
	tight=take.beat in ["ask","grief","fall","edict","firm","recall","pray","vow","kneel"]
	intimate=take.names.size()==2 and talk.length()>.58 and talk.length()<1.04 and take.scene in group.walk.props.INDOORS
	sita_reply=take.scene=="wife" and take.speaker=="sita"
	var axis:=talk.normalized()
	var across:float=signf(axis.dot(take.side))
	if across==.0:across=1.
	facing=take.side*across
	# The viewpoint stays in front of the line of action, including
	# when someone standing back from the two leads joins in.
	var wanted:Vector3=(axis*.68+take.front*(.46 if tight else .79)).normalized()
	if wanted.length()<.25:wanted=take.front
	var best:=-INF
	var span:=1.736 if tight else 2.16
	for deg in [8.,21.,32.,41.,49.,56.,63.,68.,73.]:
		var q:=deg_to_rad(deg)
		var direction:Vector3=take.front*cos(q)+facing*sin(q)
		var s:=score(take,group,look,direction,span,wanted)
		if s>best:
			best=s
			arm=direction*span
	# For a private conversation the near shoulder can frame the speaker.
	# A wide clearance test would push the lens square to both profiles.
	if intimate:
		var turn:=.762 if tight else .685
		if sita_reply:turn=.827
		arm=(axis*turn+take.front*sqrt(1.-turn*turn)).normalized()*(1.63 if tight else 1.87)
	coverage=best
	elevation=.035 if tight else -.026
	if take.beat in ["firm","edict"]:elevation=-.063
	if take.beat in ["grief","pray"]:elevation=.083
	anchor=look
	# Carry the previous eye position through Sita's consecutive lines.
	if not sita_reply or take.beat!="vow" or tracking.distance_to(look)>.18:
		tracking=look
	frame_count=0

func portrait(take,group,dt:float,t:float) -> Array:
	var actor=group.cast[take.speaker]
	var p:Vector3=actor.eye_position()
	if take.instant:cut(take,group,p)
	var desired:=anchor.lerp(p,.59)
	var displacement:=(p-anchor).length()
	if displacement>.27:desired=p
	tracking=tracking.lerp(desired,1.-exp(-dt*(14. if displacement>.26 else 6.3)))
	var axis:=arm.normalized()
	var across:=Vector3(axis.z,.0,-axis.x)
	if across.dot(facing)<.0:across=-across
	if intimate:
		var advance:=smoothstep(.0,.91,t)
		if sita_reply:
			# Stay near her eye level, with Rama's shoulder in the foreground.
			# Her answer and vow share one push before the cut to their hands.
			if take.beat=="firm":advance*=.5
			if take.beat=="vow":advance=.5+.5*advance
			var target:=tracking+across*(.119-.016*advance)-Vector3.UP*(.098-.020*advance)
			var camera:=tracking+arm*(1.-.061*advance)+Vector3.UP*.023
			camera+=across*(.039*advance-.019)
			return [camera,target,21.9-1.38*advance]
		var centre:=tracking+across*(.146-.026*advance)-Vector3.UP*(.131-.034*advance)
		var eye:=tracking+arm*(1.-.079*advance)+Vector3.UP*(elevation+.022*(1.-advance))
		eye+=across*(.091*advance-.036)
		return [eye,centre,(25.1 if tight else 28.1)-1.16*advance]
	var centre:=tracking+across*(.133 if tight else .217)-Vector3.UP*(.119 if tight else .226)
	var drift:=.045 if tight else .118
	var aim:=arm*(1.-t*(.097 if tight else .133))+Vector3.UP*elevation
	var eye:=tracking+aim+across*drift*(t-.5)
	frame_count+=1
	return [eye,centre,25.2 if tight else 31.14]
