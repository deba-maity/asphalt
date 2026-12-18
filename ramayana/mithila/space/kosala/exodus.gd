extends RefCounted
# The last street, Ayodhya Kanda 40 and 42. The cart continues into the
# distance through the reverse angles. Anchor positions to the spoken
# line so advancing a line still lands at the right point in the street.
const SCENES:=["wheels","pursuit","dust"]
const ROAD:=Rect2(-7.,36.,14.,100.)
const RIDERS:={"sumantra":Vector3(-.12,.27,1.),"rama":Vector3(-.56,.27,-.21),
	"lakshmana":Vector3(.719,.27,.416),"sita":Vector3(.817,.27,-1.236)}
const KING:=Vector3(-.126,.0,69.643)
const STOP:={"wheels":[50.23,60.89,69.52],"pursuit":[69.52,76.714,82.813,87.52,94.97,111.56],"dust":[111.56,126.81]}
var w
var p:
	get:return w.props
var cast:Dictionary
var smoke:Node3D
var material:=ShaderMaterial.new()
var cart:Node3D
var dt:=.0
var speech:=.0
var speaker:=""
var mouth:Dictionary
var walked:=.0
var supported:=.0
var drop:=.0
var posts:=.0
var distance:=.0
var next_foot:=.0
var foot:=0

# These people use the same clothes and stride as the city passersby.
# The group behind the king brakes first. People in the lead keep going.
const TYPES:=[5,3,1,6]
const LEAD:=[Vector2(-1.134,-4.27),Vector2(1.367,-5.39),Vector2(.032,-7.36)]
const TRAIL:=[Vector2(-1.693,-15.49),Vector2(.273,-17.67),Vector2(1.413,-16.242)]
var crowd:Node3D
var ranks:Array[MultiMesh]=[]
var feet:MultiMesh

func cast_followers() -> void:
	var district=w.district.crowd
	crowd=p.bundle(p.root,Vector3.ZERO)
	for kind in TYPES:
		var bodies:MultiMesh=district.batch(district.groups[kind].mesh)
		bodies.instance_count=3
		var unit:=MultiMeshInstance3D.new()
		unit.multimesh=bodies
		unit.material_override=district.inks[kind]
		unit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crowd.add_child(unit)
		ranks.append(bodies)
	feet=district.batch(district.contact.mesh)
	feet.instance_count=12
	var shade:=MultiMeshInstance3D.new()
	shade.multimesh=feet
	shade.material_override=district.ground_ink
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crowd.add_child(shade)
	crowd.hide()

func follow(scene:String) -> void:
	crowd.show()
	var cursor:=minf(cart.position.z,84.1)
	if scene=="dust":cursor=84.1
	var slow:=smoothstep(76.68,84.1,cursor)
	for j in 4:
		var pace:=1.-slow
		var front:=j<2
		var z:=cursor if not front else (103. if scene=="dust" else minf(cart.position.z,103.))
		if front:pace=1.-smoothstep(94.,103.,z)
		for i in 3:
			var row:Vector2=LEAD[i] if front else TRAIL[(i+j)%3]
			var k:=i+j*3
			var seed:=fposmod(.149+.436*k,1.)
			var height:=.912+.117*seed
			var x:=row.x+(.12 if i!=1 else -.16)*sin(.39*z+seed*4.)
			var zz:=z+row.y-(2.439+seed*.572)*(j%2)
			if not front:
				zz-=4.365*slow+1.88*seed
				x+=.32*sin(1.784*k)
			if front:x+=signf(x)*.93*smoothstep(79.,90.,z)
			var cycle:=fposmod(zz/height+seed,1.)
			var spot:=Vector3(x,.0,zz)
			var axes:=Basis(Vector3.RIGHT,.071*pace).scaled_local(Vector3(.967,height,height))
			ranks[j].set_instance_transform(i,Transform3D(axes,spot))
			ranks[j].set_instance_color(i,Color.WHITE)
			ranks[j].set_instance_custom_data(i,Color(float([1,8,14,6,11,2,10,3,0,14,7,5][k])/14.,cycle,pace,seed))
			var ground:=Basis.IDENTITY.scaled(Vector3(height,1.,height))
			feet.set_instance_transform(k,Transform3D(ground,spot+Vector3.UP*.023))
			feet.set_instance_color(k,Color(cycle,pace,.0))
			feet.set_instance_custom_data(k,Color(.0,float(TYPES[j])/7.,seed,height))

func build(walk) -> void:
	w=walk
	cast=w.view.actors
	cast_followers()
	cart=p.coach.cart
	w.district.floor_strip(94.,153.,w.district.ground,-.008)
	smoke=p.bundle(p.root,Vector3.ZERO)
	material.shader=preload("res://mithila/space/kosala/veil.gdshader")
	material.set_shader_parameter("noise_map",preload("res://mithila/space/art/kosala-water-normal.webp"))
	for j in 10:
		var puff:=MeshInstance3D.new()
		var span:=QuadMesh.new()
		span.size=Vector2(3.41+.25*j,2.48+.294*j)
		puff.mesh=span
		puff.material_override=material
		puff.position=Vector3((1.31+.089*j)*(-1. if j%2 else 1.),1.02+.134*j,-.62-.96*j)
		puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		smoke.add_child(puff)
	smoke.hide()

func leave(scene:String) -> void:
	if scene not in SCENES:return
	crowd.hide()
	smoke.hide()
	cart.rotation.y=PI
	p.coach.update_leg(w)
	p.coach.harness.hide()

func play(take,step:float,f:float,voice:Dictionary,at:float) -> void:
	dt=step
	mouth=voice
	speech=at
	speaker=take.speaker
	var scene:String=take.scene
	var n:int=w.line
	next_foot-=dt
	if scene!="dust" or n==0:
		var a:float=STOP[scene][n]
		var b:float=STOP[scene][n+1]
		var v:float=(b-a)/w.line_time
		var z:=lerpf(a,b,f)
		if scene=="pursuit" and n>=3:
			var accel:=.536 if n==3 else .357
			z-=accel*f*(1.-f)
			v+=accel*(2.*f-1.)/w.line_time
		distance=maxf(distance,z-STOP.wheels[0])
		cart.position=Vector3(.011*sin(z*.67),.0,z)
		cart.rotation.y=.0
		cart.show()
		p.coach.motion(v,dt,.0)
		w.foley.carriage(dt)
		smoke.show()
		smoke.position=cart.position
		var density:=.36+1.51*smoothstep(1.8,3.11,v)
		if scene=="dust":density*=1.-smoothstep(.478,.948,f)
		material.set_shader_parameter("density",density)
		material.set_shader_parameter("clock",w.clock)
	else:
		cart.hide()
		smoke.hide()
	follow(scene)
	if scene=="dust":
		parents(n,f)
	else:
		passengers(scene,n,f)
		if scene=="wheels":people(n,f)
		else:chase(n,f)

func perform(id:String,focus:Vector3,feeling:String,pose:="") -> void:
	var who=cast[id]
	if pose.is_empty():pose=who.rest_clip
	who.acting(pose,dt,w.acting_clock+.021*float(id.length()),w.clock,mouth if id==speaker else {},speech,feeling,focus,true)

func passengers(scene:String,n:int,f:float) -> void:
	var calling:=scene=="pursuit"
	var at:Vector3=cart.position
	var driver:=at+Vector3(-.12,2.637,1.)
	var children:=at+Vector3(-.54,2.66,-.21)
	var road:=at+Vector3(.0,1.527,9.)
	var back:=at+Vector3(-3.1,1.764,-4.3)
	var turn:=.0
	if calling:turn=smoothstep(.032,.45,f) if n==0 else (1.-smoothstep(.711,.987,f) if n==1 else .0)
	for id:String in RIDERS:
		var who=cast[id]
		who.global_position=p.coach.carriage.to_global(RIDERS[id])
		var aim:=road
		var yaw:=.0
		var pose:String=who.rest_clip
		var mood:="tender" if not calling else "loss"
		match id:
			"sumantra":
				pose="promise/GatherHands"
				yaw=-.221 if speaker=="sumantra" else -.051
				if speaker=="sumantra":aim=at+Vector3(-3.7,2.653,2.16)
				mood="alarm" if calling and n<=3 else "resolve"
			"rama":
				pose=who.rest_clip
				aim=driver.lerp(back,turn)
				yaw=lerpf(.387,-2.053,turn)
				if calling and n==4:aim=driver.lerp(at+Vector3(-2.,1.16,2.),smoothstep(.344,.948,f))
				if calling and n==2:mood="resolve"
			"sita":
				yaw=1.495 if not calling else 2.063
				aim=at+Vector3(3.,1.624,-.02) if not calling else KING+Vector3.UP*1.61
			"lakshmana":
				yaw=-.496
				aim=children
		who.rotation.y=yaw
		perform(id,aim,mood,pose)
		if id in ["sita","lakshmana"]:
			var front:=id=="lakshmana"
			var pillar:Vector3=p.coach.carriage.to_global(Vector3(1.12,1.627 if front else 1.536,.9 if front else -1.57))
			var normal:=Vector3(.783,.0,.626 if front else -.626)
			var aim_hand:=Vector3(.071,.0,.994) if front else Vector3(.885,.0,-.466)
			if not front:normal=Vector3(.466,.0,.885)
			var grip:float=p.hands.touch(who,true,pillar,normal,aim_hand,1.,.91)
			posts=maxf(posts,grip)
			who.bends.sample()
		w.view.shadow_planes[id].hide()
	p.coach.guide(w,.035*sin(w.acting_clock*1.62),dt)

# Take the measured distance through the normal gait and foot solver.
# The street marks replace navigation only for the duration of this shot.
func run(id:String,to:Vector3,velocity:float,look:Vector3,lean:float) -> void:
	var who=cast[id]
	var destination:Vector3=to
	if velocity>.012:
		var old=who.walk_clearance
		who.walk_clearance=null
		who.rotation.y=.0
		who.velocity=Vector3.BACK*velocity
		who.position=destination-who.velocity*dt
		who.walk_exchange={"mood":"alarm" if id==speaker else "loss","voice":mouth if id==speaker else {},"time":speech,"focus":look}
		who.walk(who.velocity,dt,ROAD,w.clock)
		who.walk_exchange.clear()
		who.walk_clearance=old
		if who.step_side!="" and next_foot<=.0:
			var gap:float=who.position.distance_to(w.view.camera.position)
			if gap<9.:
				w.director.audio.effect("stone-step",-17.-gap,1.071 if foot%2 else .963)
				next_foot=.106
				foot+=1
		walked+=velocity*dt
	else:
		who.position=destination
		who.rotation.y=.0
		perform(id,look,"loss")
	p.family.body(who).bow(lean)
	w.view.sync_shadow(id)

func reach_for(person,left:bool,spot:Vector3,strength:float) -> void:
	if strength<.001:return
	var axis:Vector3=person.global_basis.x.normalized()
	var forward:Vector3=person.global_basis.z.normalized().rotated(Vector3.UP,-.19 if left else .19)
	spot+=p.hands.slot(person,left).correction(spot,axis,forward)
	p.family.raise_hand(person,left,spot,strength)

func people(n:int,f:float) -> void:
	var at:Vector3=cart.position
	var slow:=smoothstep(.097,.986,f) if n==1 else .0
	var girl:=at+Vector3(-2.147,.0,-.837+.389*sin(.36*at.z)-2.04*slow)
	var woman:=at+Vector3(2.038,.0,-.31-2.671*slow)
	run("dipika",girl,1.861+.26*cos(.36*at.z)-.76*slow,at+Vector3(-.672,2.6,.0),.122)
	run("potter",woman,1.768-.792*slow,at+Vector3(.633,2.432,-.247),.138)
	var wave:=smoothstep(.04,.365,f)*(1.-smoothstep(.77,.995,f)) if n==0 else .0
	reach_for(cast.dipika,true,girl+Vector3(.52,1.786,.38),wave)

func chase(n:int,f:float) -> void:
	var t:=f*3.913 if n==0 else (3.913+3.228*f if n==1 else 7.141)
	var slow:=smoothstep(5.472,7.141,t)
	var remain:=1.654*(7.141-t)*(1.-.87*slow)
	var spot:=KING-Vector3.BACK*remain
	var queen:=spot+Vector3(-.94-.31*(1.-slow),.0,-.334-.853*(1.-slow))
	var far:Vector3=cart.position+Vector3.UP*2.52
	run("dasharatha",spot,1.654*(1.-slow),far,.157-.046*slow)
	run("kausalya",queen,1.784*(1.-slow),far,.114)
	var reach:=smoothstep(.061,.692,t)*(1.-smoothstep(3.71,6.99,t))
	reach_for(cast.dasharatha,false,spot+Vector3(-.27,1.79+.056*sin(t*5.9),.656),reach)
	reach_for(cast.kausalya,true,queen+Vector3(.32,1.647,.595),smoothstep(3.821,4.46,t)*(1.-smoothstep(5.722,7.14,t)))

func parents(n:int,f:float) -> void:
	var king=cast.dasharatha
	var queen=cast.kausalya
	var other=cast.kaikeyi
	var time:=n+f
	var slip:=smoothstep(.761,1.176,time)
	var catch:=smoothstep(.897,1.525,time)
	var offer:=smoothstep(1.862,2.689,time)
	var refuse:=smoothstep(3.029,3.448,time)
	var rise:=smoothstep(4.154,5.169,time)
	var low:=slip*(1.-rise)
	var lean:=.144+.383*(slip-smoothstep(1.154,1.629,time))+.048*sin(w.clock*3.136)*low
	var turn:=smoothstep(2.173,2.772,time)-smoothstep(3.564,4.168,time)
	var road:=KING+Vector3(.0,1.147,12.)
	drop=maxf(drop,low)
	king.position=KING+Vector3(-.138*rise,.0,.142*slip)
	king.rotation.y=-.087+1.148*turn-.487*rise
	queen.position=KING+Vector3(-.94+.296*catch,.0,-.334+.468*catch)
	queen.rotation.y=.147+.965*catch-.543*rise
	other.position=KING+Vector3(1.314-.584*offer+.246*refuse,.0,-.317+.615*offer)
	other.rotation.y=-.194-1.519*offer
	var high:Vector3=king.position+Vector3(.0,1.688-.433*low,.176*low)
	var home:Vector3=queen.position+Vector3(.092,1.48-.167*low,.0)
	var glance:=road.lerp(home,smoothstep(1.,1.63,time)).lerp(other.position+Vector3.UP*1.524,turn)
	perform("dasharatha",glance,"resolve" if n==3 else "loss")
	var watch:=road.lerp(high,smoothstep(.811,1.215,time))
	perform("kausalya",watch,"alarm" if n==1 else "loss")
	perform("kaikeyi",high,"alarm" if n in [1,3] else "tender")
	var body=p.family.body(king)
	body.lower(low,lean,true,false)
	body.bow((1.-low)*(.087+.234*rise))
	p.family.body(queen).bow(.107+catch*(.356*low+.047))
	p.family.body(other).bow(.101+.281*(offer-refuse))
	var reach:=smoothstep(.061,.314,time)*(1.-smoothstep(.692,1.128,time))
	reach_for(king,false,king.position+Vector3(-.237,1.759,.612),reach)
	var reject:=smoothstep(2.918,3.23,time)*(1.-smoothstep(3.725,4.211,time))
	var wrist:Vector3=king.position+Vector3(.496,1.32,.24)
	if reject>.0:
		wrist+=p.hands.slot(king,true).correction(wrist,Vector3.BACK,Vector3.UP)
		p.hands.touch(king,true,wrist,Vector3.BACK,Vector3.UP,reject,.056)
		king.bends.sample()
	var seek:Vector3=p.family.bind_point(king,"upperarm_l",Vector3(.147,-.133,.086))
	reach_for(other,false,seek,offer*(1.-smoothstep(3.229,3.663,time)))
	# His right hand is braced on Kausalya, with her other arm above
	# his elbow. Use the moving shoulder rather than a fixed hand mark.
	if catch>.001:
		var join:Vector3=king.position+Vector3(-.342,1.194-.321*low,.421)
		var palm:=Vector3(.0,-.215,1.)
		var under:=Vector3(.0,-.043,.006)
		for i in 3:
			join+=p.hands.slot(king,false).correction(join,Vector3.RIGHT,palm)
			join+=p.hands.slot(queen,false).correction(join+under,Vector3.BACK,Vector3.RIGHT)
		var first:float=p.hands.touch(king,false,join,Vector3.RIGHT,palm,catch,.298)
		var second:float=p.hands.touch(queen,false,join+under,Vector3.BACK,Vector3.RIGHT,catch,.563)
		var arm:Vector3=p.family.bind_point(king,"upperarm_r",Vector3(-.04,-.09,-.048))
		arm+=p.hands.slot(queen,true).correction(arm,Vector3.UP,Vector3.RIGHT)
		p.hands.touch(queen,true,arm,Vector3.UP,Vector3.RIGHT,catch,.218)
		if catch>.999:supported=maxf(supported,maxf(first,second))
		king.bends.sample()
		queen.bends.sample()
	for id in ["dasharatha","kausalya","kaikeyi"]:w.view.sync_shadow(id)

func lens(scene:String,n:int,f:float) -> Array:
	var at:Vector3=cart.position
	var s:=smoothstep(.0,1.,f)
	if scene=="wheels":
		if n==0:
			if f<.548:
				var entry:=smoothstep(.0,.548,f)
				return [at+Vector3(-2.63+1.204*entry,3.245-1.791*entry,9.148-1.548*entry),at+Vector3(.0,1.58,1.937),41.,0]
			return [at+Vector3(-1.17,2.623,3.163),at+Vector3(-.181,2.589,1.078),32.,1]
		return [at+Vector3(-2.162,2.736,1.046+.23*s),at+Vector3(-.491,2.635,-.139),34.1,0]
	if scene=="pursuit":
		var king:Vector3=cast.dasharatha.position
		if n==0:
			return [king+Vector3(.933-.582*s,1.334,4.927-2.789*s),king+Vector3(-.213,1.247+.306*s,.122),34.1,0]
		if n==1:
			var lady:Vector3=cast.kausalya.position
			if f<.619:
				return [lady+Vector3(-.281,1.727,2.824-s),lady+Vector3(.13,1.363,.076),36.,0]
			return [king+Vector3(.762,1.719,-1.724),king+Vector3(.0,1.445,3.75),39.,1]
		if n==2:return [at+Vector3(-1.78,2.761,.973),at+Vector3(-.478,2.534,-.118),36.,0]
		if n==3:return [at+Vector3(-1.392,2.682,2.66),at+Vector3(-.131,2.517,.971),32.67,0]
		return [at+Vector3(-.839+.127*s,2.682,1.278-.314*s),at+Vector3(-.566,2.617,-.18),29.4,0]
	if n==0 and f<.683:
		return [KING+Vector3(.762,1.649+.097*s,-1.392),KING+Vector3(-.023,1.536,5.417),34.,0]
	if n in [0,1]:
		var tilt:=smoothstep(.862,1.359,n+f)
		return [KING+Vector3(.397,1.675-.258*tilt,3.851-.407*tilt),KING+Vector3(-.137,1.312-.283*tilt,.0),38.,1]
	if n==2:return [KING+Vector3(-.247,1.511,2.519),KING+Vector3(.292,1.265,.153),36.4,0]
	if n==3:return [KING+Vector3(.889,1.278,1.858),KING+Vector3(.083,1.08,.209),31.3,0]
	if n==4:
		var lift:=smoothstep(.231,1.,f)
		return [KING+Vector3(-2.039,1.37+.376*lift,2.803),KING+Vector3(-.256,1.181+.221*lift,.22),35.2,0]
	return [KING+Vector3(.143,1.347,2.079+.468*s),KING+Vector3(-.451,1.423,.168),33.6,0]
