extends "res://mithila/space/borrowed/embassy_stage.gd"
# The return has consequences for the next chapter. A priority gets
# the carried supplies now. The other is to be sent when the road clears.
const DITCH:=Vector3(.0,.0,4.19)
const SUPPLIES:=[Vector3(7.414,.0,-12.918),Vector3(-7.113,.0,-10.939)]
var service:=0
var runners:=[]
var order:=[]
var lead_beam:Node3D
var helper
var litter:Node3D
var destination_gate:="north"
var stand:Node3D
var staged:=false
var arrived:=false

func leader() -> String:return "angada"

func setup() -> void:
	wall=SET.rampart(stage)
	camp=SET.camp(stage)
	actor("rama","rama",COUNCIL+Vector3(.0,.0,-1.238),.0)
	actor("lakshmana","lakshmana",COUNCIL+Vector3(-1.615,.0,-.686),.657)
	actor("vibhishana","pilot",COUNCIL+Vector3(1.721,.0,-1.072),-.939)
	lead.position=COUNCIL+Vector3.BACK*1.147
	listener="rama"
	match mode:
		"embassy_rally":
			lead.position=Vector3(.0,.0,7.)
			for j in 3:
				var post:=Vector3((-1. if j==1 else 1.)*1.124,.0,1.13-4.228*j)
				order.append(post)
				runners.append(friend(["nila","hanuman","sugriva"][j],post,PI))
			tell("arrival","rally")
		"embassy_report":enter("reply")
		"embassy_ready":
			prepare()
			helper=friend("nila",Vector3(2.304,.0,-8.417),PI)
			tell("morning","choice")

func prepare() -> void:
	var cradle:=G.new()
	var jug:=G.new()
	for s:float in [-1.,1.]:
		var p:=Vector3(.372*s,.0,.0)
		cradle.rod(p-Vector3.BACK*1.291,p+Vector3.BACK*1.291,.041,.041,SET.TIMBER,7)
		var a:=Vector3(.218*s,.0,.0)
		jug.oval(a,Vector3(.21,.274,.205),Color("bb6d45"),10)
		jug.rod(a+Vector3.UP*.163,a+Vector3.UP*.351,.122,.081,Color("aa5428"),9)
		jug.rod(a+Vector3.UP*.336,a+Vector3.UP*.38,.108,.124,SET.BRASS,9)
		jug.rod(a+Vector3.UP*.38,a+Vector3.UP*.384,.087,.087,Color("4d92ac"),8)
	for i in 9:
		var a:=Vector3(-.365,.0,-.908+i*.204)
		cradle.section(a,a+Vector3.RIGHT*.732,a+Vector3(.732,.0,.178),a+Vector3.BACK*.178,Color("b49165"),Color("f5dca2"))
	litter=cradle.finish(stage,SUPPLIES[1]+Vector3.UP*.11)
	lead_beam=jug.finish(stage,SUPPLIES[0]+Vector3.UP*.291)

func arrive(phase:String) -> void:
	match phase:
		"rally":
			seek(order[number]+Vector3.BACK*1.387)
			waypoint=["Nila","Hanuman","Sugriva"][number]
		"clear":origin=runners[number].position
		"reach":seek(COUNCIL+Vector3.BACK*1.147)
		"reply":options=["Ravana’s order","The defences"]
		"choice":options=["Water for the line","A path for litters"]
		"get":seek(SUPPLIES[service])
		"deliver":
			destination_gate="south" if service==0 else "west"
			var dx:=5.661 if service==0 else -5.66
			seek(Vector3(dx,.0,-21.179))
			stand=flag(mark+Vector3(.94,.0,-.483),destination_gate)
			origin=lead.position
			helper.position=origin+Vector3.BACK*2.279

func carry(dt:float) -> void:
	var lift:=smoothstep(.0,.427,time)
	lead.bear(w.props.family.body(lead),lift)
	if service==0:
		var target:Vector3=lead.to_global(Vector3(.0,1.101,.439))
		lead_beam.global_transform=Transform3D(lead.global_basis,target)
		lead.hands.carry(lead,target,.361,lift,.694)
		return
	var desired:=Vector3(.0,.0,2.279)
	var v:Vector3=lead.position+desired-helper.position
	helper.position+=v.limit_length(dt*4.411)
	helper.play(time,dt,"run" if playing else "idle",lead.eye_position(),.574)
	helper.bear(w.props.family.body(helper),lift)
	var mid:Vector3=lead.position.lerp(helper.position,.5)
	var axis:Vector3=lead.position.direction_to(helper.position)
	# The bearers sidestep together while steering. Turning the lead
	# independently would pull one wrist through the opposite handle.
	lead.rotation.y=atan2(-axis.x,-axis.z)
	helper.rotation.y=lead.rotation.y
	var ortho:=Vector3.UP.cross(axis).normalized()
	if ortho.length()>.1:litter.global_basis=Basis(ortho,Vector3.UP,axis).orthonormalized()
	litter.position=mid+Vector3.UP*lerpf(.743,.919,lift)
	for side:float in [-1.,1.]:
		var p:Vector3=litter.to_global(Vector3(side*.372,.0,-1.204))
		var q:Vector3=litter.to_global(Vector3(side*.372,.0,1.032))
		var across:Vector3=-ortho*side
		lead.hands.touch(lead,side<.0,p,across,Vector3.DOWN,lift,.97)
		helper.hands.touch(helper,side<.0,q,across,Vector3.DOWN,lift,.97)

func step(dt:float,axis:Vector2) -> void:
	for id in ["rama","lakshmana","vibhishana"]:face(id,lead.eye_position(),dt)
	match state:
		"rally","reach":
			run(axis,dt,FIELD,5.629)
			for j in runners.size():face(["nila","hanuman","sugriva"][j],lead.eye_position(),dt)
			if state=="reach" and distance<.912:
				w.tasks.complete()
				return
			pace_camera(dt,4.695,3.041,2.395,53.)
		"clear":
			var u:=smoothstep(.0,.711,time)
			var dx:=1.877*signf(origin.x)
			var body=runners[number]
			body.position=origin+Vector3.RIGHT*dx*u
			body.play(time,dt,"run",lead.position,.659)
			body.face_direction(Vector3.RIGHT*dx,dt,7.561)
			lead.play(time,dt,"talk",body.position)
			pace_camera(dt)
			if u>=1.:
				number+=1
				enter("reach" if number==3 else "rally",false)
		"reply","choice":
			lead.play(time,dt,"idle",eye("rama"))
			lens(COUNCIL+Vector3(-2.912,2.317,4.226),COUNCIL+Vector3.UP*1.331,43.,dt)
		"get","deliver":
			w.props.family.body(lead).restore()
			w.props.family.body(helper).restore()
			run(axis,dt,FIELD,5.32 if state=="get" else 3.22)
			if state=="deliver":carry(dt)
			else:face("nila",lead.eye_position(),dt)
			pace_camera(dt,5.612,4.312,2.061,56.)
			if state=="deliver" and distance<1.18:
				lead_beam.position=mark+Vector3.UP*.282 if service==0 else lead_beam.position
				litter.position=mark+Vector3.UP*.104 if service==1 else litter.position
				w.chosen.viii_support="water" if service==0 else "litters"
				w.props.family.body(lead).restore()
				w.props.family.body(helper).restore()
				lead.position=COUNCIL+Vector3.BACK*1.087
				lead.rotation.y=PI
				lead.play(.0,.159,"idle",eye("rama"))
				tell("close","finish")
				conversation(.0)

func press() -> void:
	match state:
		"rally":
			if toward(mark,.966):enter("clear",false)
		"reach","deliver":destination=mark
		"reply":
			w.chosen.viii_report="ravana" if selected==0 else "defences"
			tell("orders+walls" if selected==0 else "walls+orders","finish")
		"choice":
			service=selected
			enter("get")
		"get":
			if toward(mark,1.031):enter("deliver",false)

func hint() -> String:
	match state:
		"rally":return "Call to %s and clear a way through the ranks." % waypoint
		"reach":return "Join Rama at the command post."
		"reply":return "What should the council hear first?"
		"choice":return "There is time to send help to one company before the gates open."
		"get":return "Lift the water jars." if service==0 else "Take the litter with Nila."
		"deliver":return "Carry the jars to the southern line." if service==0 else "Bring the litter to the western line."
	return ""

func verb() -> String:
	match state:
		"rally":return "Call" if distance<.966 else "Go"
		"reach":return "Join"
		"reply":return "Report"
		"choice":return "Choose"
		"get":return "Lift" if distance<1.031 else "Approach"
		"deliver":return "Carry"
	return ""
