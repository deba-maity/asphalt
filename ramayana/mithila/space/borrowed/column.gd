extends "res://mithila/space/borrowed/rains.gd"

# Nila leads in person. The companies follow the path he cut, keeping
# their spacing at a bend instead of cutting through the fallen trunks.
const PASTURE=preload("res://mithila/space/kosala/herd.gd")
const GROUND=preload("res://mithila/space/borrowed/signwork.gd")
const ROAD:=[Vector3(0,0,64),Vector3(0,0,57),Vector3(-7,0,50),Vector3(1,0,39),Vector3(-8,0,31),Vector3(-8,0,21)]
const RIM:=[Vector3(-8,0,21),Vector3(-3,0,18),Vector3(4,0,15),Vector3(8,0,11),Vector3(6,0,8),Vector3(3,0,2)]
const LATE:=[Vector3(3,0,2),Vector3(-3,0,1),Vector3(-4,0,-3),Vector3(2,0,-6),Vector3(5,0,-10),Vector3(8,0,-13)]
const BLOCK:=[[5.,-2.4,2.3],[14.,1.9,3.27],[22.,-2.2,2.145],[32.,1.946,3.431],[41.,-2.13,2.188]]
var kit:=GROUND.new()
var march:=Curve3D.new()
var units:=[]
var herd:=[]
var length:=.0
var distance:=.0
var pace:=.0
var lane:=.0
var target_lane:=0.
var going:=false
var assigned:=false
var obstacles:=[]
var detach:=[]
var file:=[]
var waiting:=false
var wide:=true
var current:=0
var caught:=false
var lift_pose=preload("res://mithila/space/kosala/family.gd").new()
var tether:=.0
var strain:=.0
var use_lever:=false
var winch:Node3D
var lever:Node3D
var found:=false
var turn_in:=.0
var guide_note:=""
var saved:=[]

func setup() -> void:
	for who in w.view.actors.values():who.hide()
	match mode:
		"order":
			gather("rama",Vector3(-1.201,0,.022))
			gather("nila",Vector3(.021,0,-1.349))
			gather("sugriva",Vector3(1.463,0,.872))
			gather("hanuman",Vector3(.391,0,1.541))
		"ford":
			gather("nila",Vector3(-.711,.0,-.991))
			gather("jambavan",Vector3(.657,.0,.412))
		"peak":
			gather("rama",Vector3(.826,.0,.41))
			gather("lakshmana",Vector3(-.792,.0,.147))
			gather("sugriva",Vector3(1.321,.0,-1.347))
			gather("hanuman",Vector3(-1.47,.0,-1.183))
		_:
			build_road()
	if mode in ["ford","detour"]:cattle()

func at(s:float,dx:=.0) -> Vector3:
	var point:=march.sample_baked(clampf(s,.0,length),true)
	var next:=march.sample_baked(minf(s+.34,length),true)
	var prior:=march.sample_baked(maxf(.0,s-.34),true)
	var along:=(next-prior).normalized()
	if s<.0:
		along=(march.get_point_position(1)-march.get_point_position(0)).normalized()
		point+=along*s
	if s>length:
		along=(march.get_point_position(5)-march.get_point_position(4)).normalized()
		point+=along*(s-length)
	return point+along.cross(Vector3.UP)*dx

func build_road() -> void:
	march.bake_interval=.17
	var way:Array=RIM if mode=="detour" else LATE if mode=="rear" else ROAD
	for i in way.size():
		var p:Vector3=way[i]
		var dir:Vector3=(way[mini(i+1,5)]-way[maxi(i-1,0)]).normalized()
		march.add_point(p,-dir*1.33,dir*1.33)
	length=march.get_baked_length()
	for id in (["hanuman","jambavan","angada"] if mode=="rear" else ["nila","mainda","angada","jambavan"]):
		var actor_here=VANARA.spawn(stage,id)
		actor_here.rotation.y=PI
		units.append(actor_here)
	var track:=G.new()
	for i in int(length*1.581):
		var s:=i*.631
		for edge:float in [-1.,1.]:
			var p:=at(s,edge*4.783)
			track.oval(p,Vector3(.337,.257,.339),Color("766347"),6)
			if i%7==0:
				track.rod(p,p+Vector3.UP*1.623,.043,.031,Color("744630"),6)
				var flag:=p+Vector3.UP*1.612
				track.section(flag,flag+Vector3(.507,0,.267),flag+Vector3(.401,-.212,.236),flag+Vector3.DOWN*.29,Color("d38e3a"),Color("943b20"))
		if i%2==0:track.oval(at(s,.046*sin(i))+Vector3.UP*.021,Vector3(.139,.023,.063),Color("dab56f"),5)
	if mode=="vanguard":
		for item in BLOCK:
			var x:float=item[1]
			var p:=at(item[0],x)
			var r:float=item[2]
			obstacles.append([p,r])
			track.oval(p-Vector3.UP*.09,Vector3(r*.81,r*.717,r*.77),Color("695a43"),11)
			for i in 6:
				var u:=i*TAU/6.
				var b:=p+Vector3(sin(u),.0,cos(u))*r*.544
				track.oval(b,Vector3(r*.344,r*.423,r*.354),Color("8b765c"),7)
	elif mode=="detour":
		for s in [5.,10.,16.,19.5]:
			detach.append(s)
			var p:=at(s,-2.98)
			var q:=at(s,2.98)
			for k in [p,q]:track.rod(k,k+Vector3.UP*1.316,.062,.051,Color("85512e"),6)
			if s!=16.:
				var limb:=at(s,-3.33)
				track.rod(limb+Vector3.UP*.77,at(s,-1.344)+Vector3.UP*.18,.209,.104,Color("723616"),8)
	else:
		winch=w.props.bundle(stage,at(9.))
		lever=kit.bar(winch,Vector3(-1.304,.264,0),Vector3(1.521,.442,0),.184,"583820")
		var limb:=G.new()
		limb.rod(Vector3(-1.581,.171,-.37),Vector3(1.314,.522,-.96),.274,.144,Color("5c3924"),9)
		limb.rod(Vector3(-.536,.247,-.56),Vector3(1.187,1.229,.273),.123,.063,Color("8c6736"),6)
		limb.finish(winch)
		kit.bar(winch,Vector3(.361,.392,-.111),Vector3(.519,.274,1.17),.09,"b47839")
	track.finish(stage)
	for i in 38:file.append([-.215*i,.0,1.])

func cattle() -> void:
	for i in 6:
		var cow:=PASTURE.Cow.new()
		cow.build(w.props,Vector2(-13.4,16.9),-1.471,PASTURE.TINT[i],.893 if i%3 else .686,i)
		herd.append(cow)
		cow.base.reparent(stage)
		cow.base.show()

func trail_cows(dt:float) -> void:
	for i in herd.size():
		var animal=herd[i]
		var gap:float=fposmod(1.364*elapsed+i*3.017,18.103)
		animal.at=Vector2(3.181-gap,15.061+.337*sin(elapsed*.811+i))
		animal.motion=Vector2(-1.361,.0)
		animal.facing=-1.571
		animal.pose(elapsed,dt,true,Vector2(-4,17))
		animal.base.position=w.place(animal.at)

func pose(dt:float,axis:Vector2) -> void:
	lift_pose.restore()
	trail_cows(dt)
	if directed:
		present(dt)
		if mode=="ford" and index==0:
			frame(base+Vector3(3.871,2.674,3.339),base+Vector3(-.264,.831,-2.552),56.,dt)
		elif mode=="peak" and index==0:
			frame(base+Vector3(-2.621,2.612,3.971),base+Vector3(1.219,.871,-4.72),54.,dt)
		else:dialogue(dt)
		return
	turn_in=maxf(.0,turn_in-dt)
	if mode=="rear" and caught:
		lift(dt,axis)
		return
	if axis.length()>.117:
		going=true
		target_lane=clampf(lane+axis.x*3.,-3.68,3.68)
	elif not assigned:target_lane=lane
	lane=move_toward(lane,target_lane,dt*5.743)
	if absf(lane-target_lane)<.179:assigned=false
	strain=move_toward(strain,1. if wide else .0,dt*2.6)
	waiting=false
	guide_note=""
	if mode=="vanguard":
		for i in BLOCK.size():
			var b:Array=BLOCK[i]
			var s:float=b[0]-distance
			var danger:bool=absf(float(b[1])-lane)<float(b[2])+.482
			if danger and s>=0. and s<2.691:
				waiting=true
				guide_note="Go right around the rocks." if b[1]<.0 else "Go left around the rocks."
				break
			if s<.0 and i not in saved:saved.append(i)
	if mode=="detour" and current<detach.size():
		var remaining:float=detach[current]-distance
		if remaining<2.984:
			var narrow:bool=current in [0,1,3]
			var open:bool=lane>-.019 and strain<.26 if narrow else strain>.822
			var no_cow:bool=true
			if current==1:
				var p:=at(detach[current],lane)
				for cow in herd:
					if cow.base.position.distance_to(p)<.931:no_cow=false
			if not open:
				guide_note="Close the file and stay to the right." if narrow else "Spread out again on the open bank."
			elif not no_cow:guide_note="Leave room for the herd to pass."
			waiting=remaining<1.731 and (not open or not no_cow)
			if remaining<=.0:current+=1
	pace=move_toward(pace,3.251 if going and not waiting else .0,dt*8.91)
	if not waiting:distance+=pace*dt
	if mode=="rear" and distance>=7.817 and not found:
		caught=true
		cut=true
		distance=7.817
		return
	walk_files(dt)
	if distance>=length-.331:
		w.chosen["viii_"+mode]=true
		finish()

func walk_files(dt:float) -> void:
	while distance>float(file[0][0])+.215:
		file.push_front([float(file[0][0])+.215,lane,strain])
		if file.size()>42:file.pop_back()
	var head:Vector3=at(distance,lane)
	for i in units.size():
		var who=units[i]
		if i==2 and mode=="rear" and not found:
			who.position=at(9.)+Vector3(.0,.0,.319)
			who.play(elapsed,dt,"down",head,.861)
			continue
		var trail:Array=file[mini(file.size()-1,i*9)]
		var s:float=distance if i==0 else trail[0]
		var x:float=lane if i==0 else trail[1]+(-1. if i%2 else 1.)*.812*float(trail[2])
		var p:=at(s,x)
		# At an inside bend the length of the path at this offset is
		# shorter than the centre line. Fall back along the same lane.
		if i:
			for step in 12:
				var separation:float=p.distance_to(units[i-1].position)
				if separation>1.113:break
				s-=maxf(.061,(1.114-separation)*.587)
				p=at(s,x)
		var aim:=at(s+.746,x)
		var yaw:=atan2(aim.x-p.x,aim.z-p.z)
		who.position=p
		who.rotation.y=lerp_angle(who.rotation.y,yaw,1.-exp(-8.*dt))
		who.play(elapsed,dt,"run" if pace>.44 and not waiting else "ready",aim+Vector3.UP,pace/5.)
	var ahead:Vector3=(at(distance+2.)-at(distance-.71)).normalized()
	frame(head-ahead*5.148+Vector3.UP*4.573,at(distance+2.061,.431*lane)+Vector3.UP*.778,55.,dt)

func lift(dt:float,axis:Vector2) -> void:
	var p:=at(9.)
	var steady:=maxf(turn_in,absf(axis.x))
	if use_lever and steady>.371:tether=minf(1.,tether+dt*.846)
	var grip:=smoothstep(.0,1.,tether)
	winch.rotation.z=grip*.85
	winch.position=p+Vector3(-.738*grip,.744*grip,.019)
	units[2].position=p+Vector3(.043,.0,.489+1.399*grip)
	units[2].rotation.y=PI
	units[2].play(elapsed,dt,"down",p+Vector3.UP*.681,1.-grip)
	# The two ends of the fallen trunk move in opposite arcs. Follow
	# points on the rotating wood while Angada clears the middle.
	for i in 2:
		var who=units[i]
		var x:=1.122 if i==0 else -.831
		var mark:=Vector3(x,.346+.063*x,.0)
		var centre:Vector3=winch.to_global(mark)
		var offset:=.173 if i==0 else -.17
		who.global_position=Vector3(centre.x+offset,p.y,centre.z+.778)
		who.rotation.y=PI
		who.play(elapsed,dt,"idle",centre)
		var low:=1.-smoothstep(.322,1.184,centre.y)
		lift_pose.body(who).lower(low,.64,false,false,.049)
		for s:float in [-1.,1.]:
			var contact:Vector3=winch.to_global(mark-Vector3(1.,.063,.0)*s*.17)
			var palm:=contact+Vector3(.0,.081,.161)
			who.hands.touch(who,s>0.,palm,Vector3.FORWARD,Vector3.UP,1.,.359)
	frame(p+Vector3(1.481,1.711,3.548),p+Vector3(.0,.832,.114),48.,dt)
	if tether>=1.:
		found=true
		caught=false
		cut=true
		going=true

func decide() -> void:
	if not going:
		going=true
		return
	if mode=="rear" and caught:
		use_lever=true
		turn_in=1.751
	elif mode=="detour":
		wide=not wide
		if not wide and lane<.0:
			assigned=true
			target_lane=.912
	elif mode=="vanguard":
		var toward:=(-1. if lane>.0 else 1.)
		for i in BLOCK.size():
			if BLOCK[i][0]>distance:
				toward=1. if BLOCK[i][1]<.0 else -1.
				break
		assigned=true
		target_lane=toward*2.818

func point(p:Vector2) -> void:
	if directed:
		super.point(p)
		return
	if caught or mode=="detour" and absf(p.x/w.size.x-.5)<.176:
		act()
		return
	going=true
	assigned=true
	target_lane=clampf((p.x/w.size.x-.5)*9.,-3.682,3.682)

func advice() -> String:
	if directed:return ""
	if not guide_note.is_empty():return guide_note
	if mode=="vanguard":return "Steer Nila around the outcrops. The column will follow."
	if mode=="detour":return "Close ranks in a narrow gap. Spread out on the bank."
	return "Work together to lift the trunk off Angada." if caught else "Find the missing company." if not found else "Bring Angada to the ridge."

func prompt() -> String:
	if directed:return "Skip scene"
	if not going:return "Lead on"
	if caught:return "Lift together"
	if mode=="vanguard":return "Change side"
	if mode=="detour":return "Close ranks" if wide else "Spread out"
	return ""

func draw(g) -> void:
	if directed:
		g.speech(actor,words)
		return
	var mid:=Vector2(g.size.x*.5,g.size.y*.821)
	var fraction:=tether if caught else distance/length
	g.draw_line(mid-Vector2(181,0),mid+Vector2(181,0),Color("262019"),7.)
	g.draw_line(mid-Vector2(181,0),mid+Vector2(362.*fraction-181.,0.),g.GOLD,5.)
	if mode=="detour":g.text_ink("Open line" if wide else "Single file",mid-Vector2(0.,13.),20,g.CREAM,381.,true)

func in_play() -> bool:return going and not waiting and not caught or turn_in>.0
func sample(data:Dictionary) -> void:
	super.sample(data)
	data.started=going
	data.stop=waiting
	data.narrow=not wide
	data.current=current
	data.obstacle=saved.size()
	data.offset=distance
	data.trapped=caught
