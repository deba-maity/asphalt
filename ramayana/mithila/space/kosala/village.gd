extends RefCounted

# Nandigrama, the final playable district of Ayodhya. The milk petition
# closes Trijata and Dipika's local story. Both paths serve the same street.
const HERD=preload("res://mithila/space/kosala/herd.gd")
const BENCH:=Vector3(-21.57,.0,3.874)
const STEPS:=Vector3(-37.231,.0,-41.29)
const ROAD:=Vector3(20.,.0,-17.)
const MEADOW:=Vector3(26.,.0,-25.)
const HOME:=Vector3(.0,.0,58.)
var w
var p:
	get:return w.props
var herd:=HERD.new()
var plume:=ShaderMaterial.new()
var route:=""
var cart:Node3D
var boat:Node3D
var package:Node3D
var jars:Array[MeshInstance3D]=[]
var for_sale:Node3D
var received:Node3D
var handout:MeshInstance3D
var cover:MeshInstance3D
var shown:MeshInstance3D
var clock:=.0
var distant:=.0
var portion:MeshInstance3D
var served:=false
var frame_time:=.0
var passed:=false
var load_hand:=.0
var delivered:=false
var load_contact:=.0
var neighbours:={}
var shared_out:=false

func jar(parent:Node3D,where:Vector3,full:=true,lid:=true) -> MeshInstance3D:
	var vessel:MeshInstance3D=p.part("milk_jar",parent,where,.0,false)
	if full:p.part("milk",vessel,Vector3.ZERO,.0,false)
	if lid:p.part("stopper",vessel,Vector3.ZERO,.0,false)
	return vessel

func build(journey) -> void:
	w=journey
	for id in ["dyer","miller"]:
		if id+"s" in w.chosen.get("households",{}):
			var side:=1. if id=="miller" else -1.
			var place:=BENCH+Vector3(side*3.087,.0,-.136)
			neighbours[id]=preload("res://mithila/space/kosala/households.gd").goods(p.root,id=="dyer",place,-side*.161,.817)
	boat=p.boat
	cart=p.coach.cart
	p.coach.carriage.get_node("canopy").hide()
	package=p.bundle(p.root,Vector3.ZERO)
	p.part("jar_bed",package,Vector3.ZERO,.0,false)
	for j in 6:
		var point:=Vector3(.183 if j%2 else -.183,.048,(floorf(j*.5)-1.)*.365)
		jars.append(jar(package,point))
	for_sale=p.bundle(p.root,BENCH)
	p.part("work_bench",for_sale)
	p.part("pots",for_sale,Vector3.ZERO,.0,false)
	p.part("cloth_roll",for_sale,Vector3(1.39,.018,.237),.09,false)
	for i in 5:
		jar(for_sale,Vector3(.997+i*.351,.0,-.41-.309*(i%2)),false,false)
	shown=jar(p.root,BENCH,false,false)
	shown.hide()
	received=p.bundle(p.root,STEPS)
	p.part("work_bench",received)
	for i in 5:
		var bowl:MeshInstance3D=p.part("cup_bowl",received,Vector3(-.692+.314*i,.743,.237),.0,false)
		bowl.rotation.y=i*.771
	handout=jar(p.root,STEPS,true,false)
	portion=p.part("cup_bowl",p.root,STEPS,.0,false)
	var milk:MeshInstance3D=p.part("milk",portion,Vector3(.0,-.27,.0),.0,false)
	milk.scale=Vector3(1.19,1.,1.19)
	portion.hide()
	cover=p.part("stopper",handout,Vector3.ZERO,.0,false)
	p.part("basket",received,Vector3(-1.273,.0,.0),.157,false)
	p.part("cattle_gate",p.root,MEADOW+Vector3(4.,.0,-4.4),-1.22).scale.y=1.576
	workshops()
	pasture()
	park()
	p.regent.build(journey)

func workshops() -> void:
	var clusters:Dictionary={}
	for entry in w.layout.craft:
		var label:String=entry[0]
		var centre:=Vector3(entry[1],entry[5],entry[2])
		if label in ["clay_home","lime_home"]:
			if posmod(roundi(centre.x+centre.z*1.71),3)!=0:
				label="PottersHouse" if label=="clay_home" else "PlasterHouse"
			else:label="ClayRound" if label=="clay_home" else "LimeRound"
		if label=="kiln":label="FiringKiln"
		var group:=label+str(floori(centre.x/24.))+"_"+str(floori(centre.z/36.))
		if not clusters.has(group):clusters[group]=[label,[]]
		var basis:=Basis(Vector3.UP,entry[3]).scaled(Vector3.ONE*float(entry[4]))
		clusters[group][1].append(Transform3D(basis,centre))
		if label=="FiringKiln":
			w.district.scenery.prop(p.root,"PotterWheel",centre+Vector3(2.164,.0,.385),.943,.837)
			var fog:=MeshInstance3D.new()
			var sheet:=QuadMesh.new()
			sheet.size=Vector2(6.16,8.217)
			fog.mesh=sheet
			fog.position=centre+Vector3(.297,5.971,.0)
			fog.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			plume.shader=preload("res://mithila/space/kosala/plume.gdshader")
			plume.set_shader_parameter("swirl",preload("res://mithila/space/art/kosala-water-normal.webp"))
			fog.material_override=plume
			p.root.add_child(fog)
			kiln_fire(centre,entry[3])
	for group:String in clusters:
		var row:Array=clusters[group]
		var shapes:=MultiMesh.new()
		var scenery:bool=w.district.scenery.meshes.has(row[0])
		shapes.mesh=w.district.scenery.meshes[row[0]] if scenery else p.PARTS.get_meta(row[0])
		shapes.transform_format=MultiMesh.TRANSFORM_3D
		shapes.instance_count=row[1].size()
		for j in row[1].size():shapes.set_instance_transform(j,row[1][j])
		var copies:=MultiMeshInstance3D.new()
		copies.multimesh=shapes
		copies.material_override=w.district.scenery.material if scenery else p.material
		copies.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if row[0]=="furrows":copies.visibility_range_end=56.
		p.root.add_child(copies)

func kiln_fire(at:Vector3,angle:float) -> void:
	var warmth:=ShaderMaterial.new()
	warmth.shader=preload("res://mithila/space/kosala/embers.gdshader")
	var logs:Node3D=p.bundle(p.root,at)
	logs.rotation.y=angle
	for j in 4:
		var tongues:=MeshInstance3D.new()
		var wick:=QuadMesh.new()
		wick.size=Vector2(.273,.493+.112*sin(j*5.8))
		tongues.mesh=wick
		tongues.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tongues.material_override=warmth
		tongues.position=Vector3((j-1.5)*.098,.359,1.239+.069*sin(7.3*j))
		logs.add_child(tongues)

func pasture() -> void:
	herd.w=w
	for label in herd.PARTS:herd.body_list[label]=[]
	for k in 7:
		var size:float=[1.035,.965,.893,.773,.997,.703,.982][k]
		var home:Vector2=[Vector2(25.23,-28.2),Vector2(27.99,-29.8),Vector2(24.28,-32.49),
			Vector2(22.1,-31.9),Vector2(22.01,-28.4),Vector2(27.32,-33.24),Vector2(20.23,-33.17)][k]
		var cow=herd.cow(home,.27+sin(k*3.74),size,k)
		herd.herd.append(cow)
		cow.pose(.0,.31,false,w.at())
	herd.setup_batches()
	herd.display()

func park() -> void:
	boat.visible=true
	boat.rotation=Vector3(.0,-2.632,.0)
	boat.position=Vector3(34.,-.154,-54.)
	cart.position=ROAD
	cart.rotation=Vector3(.0,-1.212,.0)

func update_leg() -> void:
	park()
	p.regent.update_leg()
	var k:int=w.leg
	if k==1:follow(true)
	if k<2:
		cart.position=HOME+Vector3(-3.688,.0,5.237)
		cart.rotation.y=PI
	var by:String=w.chosen.get("supply","barge")
	if k>=5:
		if by=="wagon":
			cart.position=Vector3(-36.,.0,-34.)
			cart.rotation.y=-3.041
		else:
			boat.position=Vector3(-36.,-.143,-54.)
			boat.rotation.y=-.062
		unload(by)
		if w.chosen.get("milk_served",false) and w.chosen.has("petition") and not shared_out:
			shared_out=true
			preload("res://mithila/space/kosala/first_order.gd").new().remain(w)
	else:
		package.hide()
		handout.hide()

func tick(dt:float) -> void:
	if w.phase=="roam" and w.leg==2 and not neighbours.is_empty() and w.hero.position.distance_to(BENCH)<8.:
		w.message_for("The dyers and millers are here with Dipika. They have brought cloth and grain.",4.241)
		neighbours.clear()
	frame_time=dt
	clock+=dt
	plume.set_shader_parameter("elapsed",clock)
	distant+=dt
	if distant>.277 or w.hero.position.distance_squared_to(MEADOW)<1209. or w.passage=="pasture":
		for cow in herd.herd:
			cow.motion=Vector2.ZERO
			cow.facing+=sin(clock*.576+cow.variation)*distant*.112
			cow.pose(clock,distant,false,w.at())
		herd.display()
		distant=.0

func follow(initial:bool) -> void:
	if w.leg!=1 or (w.phase!="roam" and not initial):return
	p.sandals.show()
	p.trust.raise_to_head(w.hero,.0 if w.hero.rolling else 1.)
	w.hero.bends.sample()

func load_jars(mode:String) -> void:
	route=mode
	if route=="barge":
		if package.get_parent()!=boat:package.reparent(boat,false)
		package.position=Vector3(.0,.136,-.633)
		package.rotation=Vector3(.0,PI*.5,.0)
	else:
		var coach=p.coach.carriage
		if package.get_parent()!=coach:package.reparent(coach,false)
		package.position=Vector3(.0,.286,-.632)
		package.rotation=Vector3(.0,PI*.5,.0)
	package.show()
	for j in jars:j.show()
	handout.hide()
	passed=true

func unload(mode:String) -> void:
	route=mode
	if package.get_parent()!=received:package.reparent(received,false)
	package.position=Vector3(1.557,.0,.199)
	package.rotation=Vector3(.0,.104,.0)
	package.show()
	jars[0].hide()
	handout.position=STEPS+Vector3(.254,.732,-.114)
	handout.rotation=Vector3.ZERO
	handout.show()
	cover.hide()
	delivered=true

func stage(scene:String,point:Vector3) -> Vector3:
	match scene:
		"consecrate","regent","empty","report":return p.regent.stage(scene)
		"outskirts":
			p.sandals.show()
			return HOME
		"ground":
			cart.position=HOME+Vector3(-3.688,.0,5.237)
			cart.rotation.y=PI
			return HOME
		"milk":
			shown.show()
			return BENCH+Vector3(.0,.0,1.58)
		"wagon","landing":
			var water:=scene=="landing"
			load_jars("barge" if water else "wagon")
			jars[-1].hide()
			handout.show()
			cover.show()
			return boat.position if water else cart.position
		"distribute":return STEPS+Vector3(.0,.0,1.08)
	return point

func leave(scene:String) -> void:
	if scene=="milk":shown.hide()
	if scene in ["landing","wagon"]:
		handout.hide()
		jars[-1].show()
	if scene in ["distribute","report"]:portion.hide()
	if scene in ["regent","consecrate"]:p.regent.update_leg()

func ride(line:int,f:float) -> void:
	var drive:=smoothstep(.53,1.,f) if line==1 else .0
	var speed:=1.376*(1.-drive)
	var z:=77.38-7.97*f if line==0 else 69.41-7.8*f+1.627*drive
	cart.position=Vector3(-3.688,.0,z)
	cart.rotation.y=PI
	p.coach.motion(speed,frame_time,.0)
	for j in 3:
		var id:String=["bharata","shatrughna","sumantra"][j]
		var person=w.view.actors[id]
		var seat:Vector3=[Vector3(.506,.273,-.723),Vector3(-.537,.273,-.38),Vector3(.0,.273,1.)][j]
		person.position=p.coach.carriage.to_global(seat)
		person.rotation.y=PI
		w.view.shadow_planes[id].hide()
	p.trust.raise_to_head(w.hero,1.)
	p.coach.guide(w,.0,frame_time)
	w.hero.bends.sample()

func ground(line:int,f:float) -> void:
	var a=w.view.actors
	var elder=a.bharata
	elder.position=HOME+Vector3(.74,.0,.211)
	elder.rotation.y=-1.932
	a.shatrughna.position=HOME+Vector3(-.64,.0,-.037)
	a.shatrughna.rotation.y=1.369
	a.sumantra.position=HOME+Vector3(-1.384,.0,1.114)
	a.sumantra.rotation.y=2.042
	if line==1:
		var turn:=smoothstep(.163,.886,f)
		elder.rotation.y-=.98*turn
		a.shatrughna.rotation.y+=1.827*turn
		a.sumantra.rotation.y+=.85*turn
	p.sandals.show()
	p.trust.raise_to_head(elder,1.)
	elder.bends.sample()
	for id in ["bharata","shatrughna","sumantra"]:w.view.sync_shadow(id)

func load_last(scene:String,line:int,f:float) -> void:
	var a=w.view.actors
	var boat_trip:=scene=="landing"
	var body:Node3D=boat if boat_trip else p.coach.carriage
	var leader=a.bharata
	var carrier=a.dipika
	var transfer:=smoothstep(.19,.784,f) if line==0 else 1.
	var release:=smoothstep(.771,.969,f) if line==0 else 1.
	var target:Vector3=jars[-1].global_position
	var ahead:=body.global_basis.z.normalized()
	var yaw:=atan2(ahead.x,ahead.z)
	var height:=.149 if boat_trip else .269
	leader.position=body.to_global(Vector3(.526,height,1.618 if boat_trip else .309))
	leader.rotation.y=yaw+(-2.534 if boat_trip else -2.467)
	if boat_trip:
		a.shatrughna.position=body.to_global(Vector3(-.501,.149,1.817))
		a.shatrughna.rotation.y=yaw+2.542
		p.crew.berth(frame_time)
	else:
		a.sumantra.position=body.to_global(Vector3(-.461,height,.857))
		a.sumantra.rotation.y=yaw+2.115
		a.shatrughna.position=body.to_global(Vector3(-.651,height,.123))
		a.shatrughna.rotation.y=yaw+2.374
	carrier.position=target-ahead*(.526 if boat_trip else .541)+Vector3.DOWN*(.04 if boat_trip else .064)
	carrier.rotation.y=yaw
	var down:=transfer*(1.-.29*release)
	p.family.body(carrier).lower(down,.824,true,false,.166*down)
	var held:Vector3=p.family.bind_point(carrier,"spine_03",Vector3(.0,-.342,.356))
	var point:=held.lerp(target,transfer)
	var fit:Vector3=p.hands.balance(carrier,point+Vector3.UP*.171,.193)
	var fixed:=fit.lerp(point+Vector3.UP*.171,release)
	handout.position=fixed-Vector3.UP*.171
	var gap:float=cradle(carrier,handout,1.-release)
	if release<.001:load_contact=maxf(load_contact,gap)
	if transfer>.995 and release>.992:load_hand=handout.position.distance_to(target)
	if release>.0:p.family.namaste(carrier,release,-.053)
	carrier.bends.sample()
	if carrier.sari:carrier.sari.tick(.0)
	for id in ["bharata","shatrughna","dipika","sumantra"]:w.view.shadow_planes[id].hide()

# The rim is narrower than the belly. Cup the foot with the near
# palm and steady the far side at the full measured radius (0.176 m).
func cradle(who,jar:MeshInstance3D,strength:float) -> float:
	var x:Vector3=who.global_basis.x.normalized()
	var z:Vector3=who.global_basis.z.normalized()
	var bottom:Vector3=jar.to_global(Vector3(.0,.006,.0))
	var rest:=bottom-x*.116-Vector3.UP*.014
	var side:Vector3=jar.to_global(Vector3(.0,.17,.0))+x*.194
	var low:float=p.hands.touch(who,false,rest,Vector3.UP,(x+z*.31).normalized(),strength,.191)
	var high:float=p.hands.touch(who,true,side,-x,(z+Vector3.UP*.401).normalized(),strength,.263)
	return maxf(low,high)

func petition(line:int,f:float) -> void:
	var a=w.view.actors
	var daughter=a.dipika
	daughter.position=BENCH+Vector3(-.76,.0,1.503)
	daughter.rotation.y=1.618
	a.bharata.position=BENCH+Vector3(.782,.0,1.431)
	a.bharata.rotation.y=-1.582
	a.shatrughna.position=BENCH+Vector3(1.964,.0,1.229)
	a.shatrughna.rotation.y=-1.364
	var enter:=smoothstep(.024,.358,f) if line==0 else 1.
	var pause:=smoothstep(.19,.373,f)*(1.-smoothstep(.675,.945,f)) if line==0 else .0
	var step:=enter-.57*smoothstep(.43,.72,f) if line==0 else .43
	a.sumantra.position=BENCH+Vector3(-.064,.0,.439+.347*step)
	a.sumantra.rotation.y=.35
	p.family.body(a.sumantra).bow(.087+.212*pause)
	p.family.open_palm(a.bharata,pause,true)
	w.view.sync_shadow("sumantra")
	var lift:=sin(PI*smoothstep(.0,1.,f)) if line==2 else .0
	var hold:Vector3=p.family.bind_point(daughter,"spine_03",Vector3(.0,-.188+.108*lift,.326))
	var mark:Vector3=p.hands.balance(daughter,hold,.194)
	shown.rotation.z=-.196*lift
	shown.position=mark-shown.basis.y*.168
	cradle(daughter,shown,1.)
	daughter.bends.sample()
	if daughter.sari:daughter.sari.sleeves()
	for id in ["dipika","bharata","shatrughna"]:w.view.sync_shadow(id)

func distribute(line:int,f:float) -> void:
	var a=w.view.actors
	var giver=a.dipika
	var mother=a.potter
	var anchor:=STEPS+Vector3(.0,.0,1.267)
	giver.position=anchor+Vector3(-.407,.0,.0)
	giver.rotation.y=1.569
	mother.position=anchor+Vector3(.41,.0,.0)
	mother.rotation.y=-1.571
	a.bharata.position=anchor+Vector3(-1.471,.0,.917)
	a.bharata.rotation.y=2.007
	a.shatrughna.position=anchor+Vector3(-2.372,.0,-.09)
	a.shatrughna.rotation.y=1.37
	var give:=smoothstep(.053,.468,f) if line==0 else 1.
	var catch:=smoothstep(.233,.588,f) if line==0 else 1.
	var close:=smoothstep(.583,.821,f) if line==0 else 1.
	var hold:=smoothstep(.733,.99,f) if line==0 else 1.
	var turn:=smoothstep(.096,.464,f) if line==1 else .0
	var walk:=smoothstep(.409,1.,f) if line==1 else .0
	giver.rotation.y=lerp_angle(1.569,-.827,turn)
	mother.rotation.y=lerp_angle(-1.571,1.167,turn)
	mother.position+=Vector3(2.685,.0,1.092)*walk
	var start:Vector3=p.family.bind_point(giver,"spine_03",Vector3(.0,-.182,.273))
	var end:Vector3=p.family.bind_point(mother,"spine_03",Vector3(.0,-.167,.314))
	var middle:=anchor+Vector3(.0,1.066,.03)
	var place:=start.lerp(middle,give).lerp(end,hold)
	portion.position=place-Vector3.UP*.039
	portion.show()
	if close<1.:
		var error:float=p.hands.carry(giver,place-Vector3.RIGHT*.043,.094,1.-close,.073)
		if close<.001:load_contact=maxf(load_contact,error)
	if catch>.0:
		var error:float=p.hands.carry(mother,place+Vector3.RIGHT*.037,.095,catch,.081)
		if catch>.999:load_contact=maxf(load_contact,error)
	if close>=1.:
		p.family.namaste(giver,close*turn,.073)
		served=true
	for who in [giver,mother]:
		who.bends.sample()
		if who.sari:who.sari.sleeves()
	for id in ["bharata","shatrughna","dipika","potter"]:w.view.sync_shadow(id)

func pose(scene:String,line:int,f:float) -> void:
	match scene:
		"outskirts":ride(line,f)
		"ground":ground(line,f)
		"consecrate","regent","report":p.regent.pose(scene,line,f)
		"milk":petition(line,f)
		"landing","wagon":load_last(scene,line,f)
		"distribute":distribute(line,f)

func lens(scene:String,line:int,f:float) -> Array:
	var a=w.view.actors
	match scene:
		"consecrate","regent","report","empty":return p.regent.lens(scene,line,f)
		"outskirts":
			if line==0:
				var at:Vector3=cart.position+Vector3(.0,1.877,-2.027)
				return [at+Vector3(-6.184,1.742,-9.02+3.614*f),at,33.,1]
			var at:Vector3=a.bharata.eye_position()+Vector3(.0,.037,.0)
			return [at+Vector3(-1.74,.34,-2.127),at,29.,2]
		"ground":
			var at:=HOME+Vector3(.0,1.44,.0)
			if line==0:return [at+Vector3(1.16,.09,-3.341+.311*f),at,33.,3]
			if f<.667:return [at+Vector3(-.073,.32,-3.674),at,28.,4]
			at+=Vector3(.0,.173,-6.)
			return [HOME+Vector3(1.044,2.431,2.098),at,37.,5]
		"milk":
			if line==0:
				var at:=BENCH+Vector3(.012,1.351,1.123)
				return [at+Vector3(.578-.43*f,.096,3.614),at,32.4,12]
			if line==2:
				var at:=shown.position+Vector3.UP*.247
				return [at+Vector3(.659,.368,1.352),at,32.,6]
		"pasture":
			if line==0:
				var at:=MEADOW+Vector3(.0,1.101,-.731)
				return [at+Vector3(.752-.91*f,1.111,5.341-2.67*f),at,32.,7]
		"wagon","landing":
			var side:Vector3=package.global_basis.z.normalized()
			if line==0:
				var at:=handout.position+Vector3.UP*.154
				return [at+side*2.108+Vector3.UP*.924,at,31.,8]
			var person=a.sumantra if scene=="wagon" else a.dipika
			var at:Vector3=person.eye_position()-Vector3.UP*.162
			if scene=="wagon":
				return [at+side*2.334+Vector3.UP*.216-package.global_basis.x*.691,at,26.,9]
			return [at+side*3.84+Vector3.UP*.43+package.global_basis.x*1.36,at,32.,9]
		"distribute":
			if line==0:
				var at:=portion.position+Vector3.UP*.173
				return [at+Vector3(.163,.411,1.341+1.391*f),at,31.,10]
			var at:Vector3=(a.bharata.eye_position()+a.dipika.eye_position())*.5-Vector3.UP*.171
			return [at+Vector3(1.958,.164,2.394),at,29.,11]
	return []
