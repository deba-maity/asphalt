extends RefCounted

# Timber is lifted off trestles, carried and planted. A cut advances
# the repetitive work between the uprights and the last cross-piece.
var w
var house:
	get:return w.props.shelter
var p:
	get:return w.props
var a:Dictionary:
	get:return w.view.actors
var rest:Array[Vector3]=[]
var stakes:=false
var nail:=.0
var joint:=.0
var adjustment:=.0
var panel:=.0
var cords:Node3D

func begin(which:String) -> void:
	rest.clear()
	match which:
		"posts":
			for pole in house.poles:rest.append(pole.position)
		"frame":
			for i in 2:
				var board:Node3D=house.yard.get_child(i)
				board.position=Vector3(-.621 if i==0 else .621,.0,2.284)
				board.rotation.y=.0
				board.scale.y=1.266
		"cover":
			for mat in house.bundles:rest.append(mat.position)
		"roof":
			for i in 2:
				var board:Node3D=house.yard.get_child(i)
				board.position=Vector3(3.568,.0,.829+.922*i)
				board.scale.y=1.953
				board.rotation.y=PI*.5
			house.yard.show()
			for mat in house.bundles:mat.hide()
			p.partial[2].show()
			p.partial[5].show()

func perform(which:String,dt:float,f:float) -> void:
	match which:
		"posts":timber(dt,f)
		"frame":portal(dt,f)
		"cover":fronds(dt,f)
		"roof":roof(dt,f)

func end(which:String) -> void:
	if is_instance_valid(cords):
		cords.hide()
		cords.queue_free()
		cords=null
	if which in ["roof","frame"]:
		house.completed(true,which=="roof")
		for pole in house.poles:pole.hide()
		house.yard.hide()
	if which=="posts":house.stands.hide()
	if which=="cover":house.bench.hide()

func sounded(next:int,sound:String,level:float) -> void:
	if house.change<next:
		house.change=next
		w.foley.play(sound,level)

func balance_pole(i:int,lift:float,catch:float) -> void:
	var who=a[house.KIN[i]]
	var load:MeshInstance3D=house.poles[i]
	var shoulder:Vector3=p.family.bind_point(who,"upperarm_r",Vector3(-.028,.101,.012))
	var y:float=who.rotation.y
	if lift>.998 and w.phase=="roam":
		var partner=a[house.KIN[1-i]]
		var away:Vector3=(who.position-partner.position).slide(Vector3.UP)
		var clearance:=1.-smoothstep(1.93,3.57,away.length())
		if clearance>.0:
			# Align both loads with the path's tangent on a tight turn.
			# Keep the bearer on the outside of the bend clear of his brother.
			var tangent:=away.cross(Vector3.UP)
			if tangent.dot(who.global_basis.z)<.0:tangent=-tangent
			y=lerp_angle(y,atan2(tangent.x,tangent.z),clearance)
			shoulder+=away.normalized()*.074*clearance
	var tip:=.021+.041*sin(w.clock*2.6+float(i)*1.78)
	var roll:=Basis(Vector3.UP,y)*Basis(Vector3.RIGHT,tip*lift)
	var centre:Vector3=rest[i].lerp(shoulder,lift) if lift<1. else shoulder
	load.transform=Transform3D(roll,centre)
	var grip:=centre+roll.z*.259-roll.x*(.061*(1.-lift))-Vector3.UP*(.072*lift)
	var palm:=Vector3.UP.lerp(-roll.x,1.-lift)
	var direction:=roll.z.lerp(roll.x,.61*lift)
	var error:float=p.hands.touch(who,false,grip,palm,direction,catch,.824)
	if catch>=.999:house.carried=maxf(house.carried,error)
	who.bends.sample()

func timber(dt:float,f:float) -> void:
	var origin:Vector3=house.TIMBER
	for i in 2:
		var t:=clampf(f*1.138-.097*i,.0,1.)
		var id:String=house.KIN[i]
		var turn:=smoothstep(.72,.981,t)
		var down:=smoothstep(.014,.263,t)*(1.-smoothstep(.31,.618,t))
		var lift:=smoothstep(.311,.721,t)
		var grasp:=smoothstep(.104,.311,t)
		var floor_at:=Vector3(rest[i].x+.347,.0,origin.z-.055)
		var seek:Vector3=rest[i]+Vector3(.0,.0,.507)
		house.pose_at(id,floor_at,.244*turn,dt,seek.lerp(floor_at+Vector3(.267,1.461,3.2),lift))
		p.family.body(a[id]).lower(.876*down,.592,false,false)
		balance_pole(i,lift,grasp)
	if f>.326:sounded(1,"leaves",-19.3)
	house.pose_at("sita",origin+Vector3(2.88,.0,1.016),-1.977,dt,a.rama.eye_position(),"promise/Study","warm")
	if f<.461:
		var at:Vector3=house.poles[0].position+Vector3(.16,.152,.294)
		house.frame(0,at+Vector3(-1.157,.493,1.458),at,32.,dt)
	else:
		var at:=origin+Vector3(.11,1.337,.0)
		house.frame(1,at+Vector3(2.167-.684*f,.627,4.216),at,32.,dt)

func plant(dt:float,f:float) -> void:
	var centre:Vector3=house.HOUSE+Vector3(.0,.0,2.)
	for i in 2:
		var s:=1. if i else -1.
		var id:String=house.KIN[i]
		var person=a[id]
		var t:=clampf(1.09*f-.071*i,.0,1.)
		var rise:=smoothstep(.031,.719,t)
		var sink:=smoothstep(.711,.966,t)
		var pivot:=centre+Vector3(s*.877,.0,.0)
		var angle:=lerpf(.913,.0,rise)
		var dir:=Vector3.UP.rotated(Vector3.RIGHT,angle)
		var origin:=pivot+dir*1.32-Vector3.UP*.511*sink
		var mark:=pivot+Vector3(s*.25,.0,.294+.926*(1.-rise)+.081*sin(PI*rise))
		var yaw:=atan2(-s*.25,-.292)
		var pole:MeshInstance3D=house.poles[i]
		pole.transform=Transform3D(Basis(Vector3.RIGHT,angle-PI*.5),origin)
		var hold:=pivot+dir*(1.212+rise*.167-sink*.131)
		house.pose_at(id,mark,yaw,dt,hold+Vector3.UP*.217)
		p.family.body(person).lower((1.-rise)*.893,.499,false,false)
		var side:Vector3=person.global_basis.x.normalized()
		var front:Vector3=person.global_basis.z.normalized()
		for sign_x:float in [-1.,1.]:
			var point:Vector3=hold+dir*(sign_x*.099)+side*sign_x*.074
			var gap:float=p.hands.touch(person,sign_x>0.,point,-side*sign_x,front,1.,.67)
			joint=maxf(joint,gap)
		person.bends.sample()
	if f>.787:sounded(0,"timber",-14.86)
	var at:=centre+Vector3(.0,1.246,.53)
	house.frame(2,at+Vector3(-2.36,1.379-f*1.36,4.52-.472*f),at,36.,dt)

func raise_lintel(dt:float,f:float) -> void:
	var crossbar:Node3D=p.partial[3]
	var lift:=smoothstep(.048,.737,f)
	var lay:=smoothstep(.717,.893,f)
	var high:=sin(PI*lift)
	var mark:Vector3=house.LINTEL.lerp(Vector3(.0,1.406,2.047),1.-lift)
	mark+=Vector3(adjustment,.042*(lift-lay),.013*high)
	crossbar.position=mark
	crossbar.rotation=Vector3(.0,.013*high,.051*high)
	crossbar.show()
	for j in 2:
		var s:=1. if j else -1.
		var id:String=house.KIN[j]
		var person=a[id]
		var feet:Vector3=house.HOUSE+house.yard.get_child(j).position+Vector3.UP*.295+Vector3.RIGHT*adjustment
		feet.z+=.093*(1.-smoothstep(.38,.846,lift))
		house.pose_at(id,feet,PI,dt,crossbar.global_position+Vector3(.56*s,.0,.0))
		p.family.body(person).bow(.611*(1.-smoothstep(.023,.419,f)))
		for sign_x:float in [-1.,1.]:
			var x:=s*.622-sign_x*.166
			var point:=crossbar.to_global(Vector3(x,-.077,.028))
			var aim:=Vector3.FORWARD.lerp(Vector3.UP,.81*lift)
			var normal:=Vector3.UP.lerp(Vector3.BACK,.713*lift)
			var gap:float=p.hands.touch(person,sign_x>0.,point,normal,aim,1.,.653)
			nail=maxf(nail,gap)
		person.bends.sample()
	if f>.839:sounded(1,"timber",-17.7)
	var at:=crossbar.global_position
	if f<.466:house.frame(3,at+Vector3(-.261,-.414,-1.701),at-Vector3.UP*.036,35.,dt)
	else:house.frame(4,at+Vector3(.082,-.98,-1.716),at-Vector3.UP*.258,35.,dt)
	if f>.908:house.post_gap=mark.distance_to(house.LINTEL)

func portal(dt:float,f:float) -> void:
	var centre:Vector3=house.HOUSE
	house.pose_at("sita",centre+Vector3(-2.18,.0,3.61),2.311,dt,a.lakshmana.eye_position(),"promise/GatherHands","warm")
	if f<.323:
		plant(dt,f/.323)
		return
	if not stakes:
		stakes=true
		for pole in house.poles:pole.hide()
		house.yard.show()
		p.partial[0].show()
		p.partial[1].show()
	if f<.791:
		raise_lintel(dt,(f-.323)/.468)
		return
	var t:=clampf((f-.791)/.209,.0,1.)
	var point:Vector3=centre+house.LINTEL+Vector3(-.877,.0,.0)
	p.partial[3].position=house.LINTEL
	p.partial[3].rotation=Vector3.ZERO
	p.partial[3].show()
	p.partial[4].show()
	if not is_instance_valid(cords):
		cords=preload("res://mithila/space/company/lashing.gd").new()
		cords.attach(p.partial[4],[a.lakshmana,a.rama])
	cords.take=smoothstep(.146,.25,t)
	for j in 2:
		var id:String=house.KIN[j]
		var feet:Vector3=centre+house.yard.get_child(j).position+Vector3.UP*.295
		var side:=1. if j else -1.
		var person=a[id]
		var transfer:=smoothstep(.0,.262,t)
		feet+=Vector3(.116*side,.0,.117)*transfer
		var facing:=lerp_angle(PI,2.805*side,transfer)
		house.pose_at(id,feet,facing,dt,point+Vector3(1.754*j,.0,.0))
		for s:float in [-1.,1.]:
			# Slide from the beam onto the two ends. Keep the wrists high
			# through the cut instead of releasing to a hanging rest pose.
			var hold:Vector3=centre+house.LINTEL+Vector3(side*.622-s*.166,-.077,.028)
			var tug:=smoothstep(.275,.806,t)
			var knot:=point+Vector3(1.754*j-s*(.114+.044*tug),-.149-.167*tug,.158)
			var across:=Vector3.UP.lerp(Vector3.BACK,.713).lerp(Vector3.RIGHT*s+Vector3.UP*.28,transfer)
			var direction:=Vector3.FORWARD.lerp(Vector3.UP,.81).lerp(Vector3.FORWARD+Vector3.UP*.46,transfer)
			var gap:float=p.hands.touch(person,s>0.,hold.lerp(knot,transfer),across,direction,1.,.653+.225*transfer)
			house.reach=maxf(house.reach,gap)
		person.bends.sample()
	if t>.49:sounded(2,"leaves",-19.3)
	house.tied=true
	house.frame(5,point+Vector3(-1.126,.111,.811+.129*t),point+Vector3(.0,-.094,.056),30.,dt)

func hold_mat(i:int,lift:float,grasp:float) -> void:
	var id:String=house.TRIO[i]
	var person=a[id]
	var basket:MeshInstance3D=house.bundles[i]
	var cradle:Vector3=p.family.bind_point(person,"spine_03",Vector3(.0,-.151,.409))
	var start:Vector3=rest[i]+Vector3.UP*.129 if lift<1. else cradle
	var at:=start.lerp(cradle,lift)
	var fit:Vector3=p.hands.balance(person,at,.241)
	var centre:=at.lerp(fit,maxf(lift,smoothstep(.864,.996,grasp)))
	basket.position=centre-Vector3.UP*.129
	basket.rotation=Vector3(.0,lerp_angle(PI*.019,person.rotation.y,lift),.0)
	var gap:float=p.hands.carry(person,centre,.241,grasp,.459)
	if grasp>.999:house.carried=maxf(house.carried,gap)
	person.bends.sample()
	if person.sari:person.sari.sleeves()

func fronds(dt:float,f:float) -> void:
	var centre:Vector3=house.BANK
	for j in 3:
		var id:String=house.TRIO[j]
		var t:=clampf(f*1.413-[.162,.331,.0][j],.0,1.)
		var lift:=smoothstep(.329,.671,t)
		var hold:=smoothstep(.122,.339,t)
		var sway:=smoothstep(.021,.231,t)*(1.-smoothstep(.352,.633,t))
		# Keep the order and facing from tying the mats. Each person needs
		# room to clear the bench before turning toward the roof.
		var turn:=smoothstep(.647,1.,t)
		var side:=float(j-1)
		var spot:=centre+Vector3(side*(house.MAT_SPACING+.14*turn),.0,-.553-.148*turn)
		var look:Vector3=rest[j].lerp(spot+Vector3(1.73,1.52,1.83),lift)
		house.pose_at(id,spot,(.374+.184*side)*turn,dt,look)
		p.family.body(a[id]).bow(sway*.604)
		hold_mat(j,lift,hold)
	if f>.246:sounded(0,"leaves",-17.81)
	if f>.527:sounded(1,"leaves",-16.08)
	if f<.453:
		var point:Vector3=house.bundles[2].position+Vector3.UP*.186
		house.frame(8,point+Vector3(.773,.591,1.326),point,29.,dt)
	else:
		var point:=centre+Vector3(.0,1.261,-.279)
		house.frame(9,point+Vector3(.936-.55*f,.289,3.052),point,30.4,dt)

func brace(person,index:int,lift:float,tuck:float) -> void:
	# Let the legs take the weight of the panel. The two men have
	# opposite feet forward on their stools, with room for the toes.
	var body=p.family.body(person)
	var rig:Skeleton3D=person.rig
	var hip:int=body.preserve("pelvis")
	var weight:=1.-smoothstep(.0,.87,lift)
	var press:=smoothstep(.33,.76,lift)*(1.-smoothstep(.69,1.,tuck))
	var lead:=1. if index==0 else -1.
	var at:=Vector3(.012*lead*weight,.874-.078*weight+.007*tuck,.043*press-.055*weight)
	var parent:=rig.get_bone_global_pose(rig.get_bone_parent(hip))
	rig.set_bone_pose_position(hip,parent.affine_inverse()*at)
	body.rotation("pelvis",body.rest.pelvis.basis,.91)
	body.rotation("spine_01",body.rest.spine_01.basis,.73)
	body.rotation("spine_02",body.rest.spine_02.basis,.48)
	for i in 2:
		var s:=1. if i==0 else -1.
		var mark:Vector3=person.to_global(Vector3(s*.143,.0,s*lead*.064))
		body.plant(person,i,mark,.0)
	body.bow(.386*weight+.031*press)

func roof(dt:float,f:float) -> void:
	# One prepared section goes over the eave. Both hands follow the
	# same underside during the lift. The last transform is the actual
	# seated position, identical to the roof the family returns to.
	var origin:Vector3=house.HOUSE
	var sheet:Node3D=p.partial[5]
	var raise:=smoothstep(.074,.621,f)
	var tuck:=smoothstep(.519,.779,f)
	var grip:=1.-smoothstep(.768,.981,f)
	var hinge:=Vector3(3.074,2.16,1.292)
	var shift:=Vector3(.087*(1.-tuck),-.674*(1.-raise)+.081*(raise-tuck),.0)
	var rot:=Basis(Vector3.BACK,-.563*(1.-tuck))
	sheet.transform=Transform3D(rot,hinge+shift-rot*hinge)
	var target:Vector3=origin+hinge+shift
	for j in 2:
		var id:String=house.KIN[j]
		var feet:Vector3=origin+house.yard.get_child(j).position+Vector3.UP*.455
		var person=a[id]
		house.pose_at(id,feet,-PI*.5,dt,target)
		brace(person,j,raise,tuck)
		for s:float in [-1.,1.]:
			var point:=sheet.to_global(Vector3(3.162,2.077,feet.z-origin.z+s*.143))
			var gap:float=p.hands.touch(person,s>0.,point,Vector3.UP,Vector3.LEFT,grip,.337)
			if grip>=.999:panel=maxf(panel,gap)
		person.bends.sample()
	house.pose_at("sita",origin+Vector3(4.724,.0,3.21),-2.213,dt,target,"promise/Indicate","warm")
	if f>.176:sounded(0,"leaves",-19.3)
	if f>.653:sounded(1,"leaves",-17.3)
	if f<.412:
		house.frame(11,target+Vector3(1.486,.663,-2.389),target,33.,dt)
	elif f<.799:
		house.frame(12,target+Vector3(.712,.263,-1.894),target-Vector3.UP*.137,30.,dt)
	else:
		house.leaf_gap=sheet.position.length()
		var at:=origin+Vector3(.542,1.883,.613)
		house.frame(13,at+Vector3(6.411,.65,8.284+f*.591),at,32.,dt)
