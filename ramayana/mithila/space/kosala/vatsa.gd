extends RefCounted
# A fork under the trees, the first night away from Sumantra and a
# column of smoke at the confluence. Either food route leads to this fire.
const DEER=preload("res://mithila/space/kosala/chital.gd")
const HEARTH=preload("res://mithila/space/kosala/riverside.gd")
const CAMP:=Vector3(-9.,.0,-9.)
const BLAZE:=Vector3(42.77,.0,-52.)
const TREE:=Vector3(34.,.0,21.)
const FRUIT:=[
	Vector3(-.781,1.283,.832),Vector3(-.393,1.527,1.04),Vector3(-.093,1.173,1.167),
	Vector3(.197,1.459,.882),Vector3(.547,1.092,1.039),Vector3(.761,1.482,.834)]
const RIPE:=[0,2,3,5]
const GLADE:=[Vector3(-38.,.0,6.31),Vector3(-32.5,.0,7.89),Vector3(-30.8,.0,4.67),Vector3(-35.8,.0,4.27)]
const KIN:=["rama","lakshmana","sita"]
var w
var stag:=DEER.new()
var rations:MeshInstance3D
var bough:MeshInstance3D
var basket:MeshInstance3D
var fruit:Array[MeshInstance3D]=[]
var fire:Node3D
var haze:MeshInstance3D
var plume:=ShaderMaterial.new()
var evening:Node3D
var facing:=.0
var stage:=0
var grazing:=.0
var alarm:=.0
var after_dark:=false
var direction:=1
var arrival:=.0
var tray:Node3D
var logs:Node3D
var sign:MultiMeshInstance3D

func build(journey) -> void:
	w=journey
	stag.build(w.props,w.props.root,true,.988)
	stag.deer.position=GLADE[0]
	stag.deer.rotation.y=1.384
	stag.pose(.2,.0,.51,.0,Vector3.ZERO)
	tracks()
	bough=w.props.part("low_fig",w.props.root,TREE)
	for i in FRUIT.size():
		var m:MeshInstance3D=w.props.part("red_fig" if i in RIPE else "green_fig",bough,FRUIT[i])
		m.scale*=1.14
		fruit.append(m)
	tray=w.props.bundle(w.props.root,TREE+Vector3(-1.13,.0,1.585))
	basket=w.props.part("reed_basket",tray)
	rations=w.props.part("provisions",w.props.root)
	rations.hide()
	evening=w.props.bundle(w.props.root,CAMP)
	HEARTH.campfire(w,evening,Vector3(.0,.0,.746))
	for i in 2:
		var bow:MeshInstance3D=w.props.part(w.props.armoury.BOWS[i],evening,Vector3(-.817+.282*i,.0,-1.567),.0,false)
		bow.rotation.x=PI*.527
		bow.position.y=.048
	var bed:MeshInstance3D=w.props.part("reed_mat",evening,Vector3(.27,.0,-1.62),PI*.45)
	bed.scale=Vector3(.884,1.,1.32)
	evening.hide()
	fire=w.props.bundle(w.props.root,BLAZE)
	HEARTH.campfire(w,fire,Vector3.ZERO)
	logs=w.props.bundle(w.props.root,Vector3.ZERO)
	for at in [Vector3(-32.,.0,-46.89),Vector3(-26.7,.0,-49.36),Vector3(17.,.0,-45.16),Vector3(42.,.0,-54.)]:
		var stack:MeshInstance3D=w.props.part("woodpile",logs,at,.51*cos(at.x))
		stack.scale=Vector3(.91,.91,.728)
	w.props.part("roof",fire,Vector3(4.65,.0,.112))
	w.props.part("frame",fire,Vector3(4.65,.0,.112))
	w.props.part("walls",fire,Vector3(4.65,.0,.112))
	haze=MeshInstance3D.new()
	fire.add_child(haze)
	var canvas:=QuadMesh.new()
	canvas.size=Vector2(21.,24.)
	haze.mesh=canvas
	haze.position=Vector3(.75,11.96,.0)
	haze.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plume.shader=preload("res://mithila/space/kosala/plume.gdshader")
	plume.set_shader_parameter("swirl",preload("res://mithila/space/art/kosala-water-normal.webp"))
	haze.material_override=plume

func tracks() -> void:
	var trail:=Curve3D.new()
	for p in [Vector3(-.71,.012,55.31),Vector3(-6.,.012,53.),Vector3(-28.61,.015,42.07),Vector3(-34.89,.014,27.),Vector3(-36.57,.012,15.)]:
		trail.add_point(p)
	var marks:=MultiMesh.new()
	marks.transform_format=MultiMesh.TRANSFORM_3D
	marks.mesh=w.props.PARTS.get_meta("hoofprint")
	var amount:=floori(trail.get_baked_length()/.481)
	marks.instance_count=amount
	for i in amount:
		var u:=float(i)*.481
		var v:=trail.sample_baked(u)
		var along:=trail.sample_baked(u+.153)-v
		var yaw:=atan2(along.x,along.z)
		var tip:=Basis(Vector3.UP,yaw+.119*sin(i*3.763))
		v+=tip.x*(.124 if i%2 else -.124)
		marks.set_instance_transform(i,Transform3D(tip.scaled(Vector3(1.57,1.,1.56)),v))
	sign=MultiMeshInstance3D.new()
	sign.multimesh=marks
	sign.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sign.material_override=w.props.material
	w.props.root.add_child(sign)

func daylight(level:float,night:float) -> void:
	w.district.grade.set_shader_parameter("dusk",level)
	w.district.grade.set_shader_parameter("watch",night)
	w.district.horizon.material_override.set_shader_parameter("sunset",minf(1.,1.48*level))
	w.district.water.set_shader_parameter("dusk",level)
	w.district.terraces.paint.set_shader_parameter("sunset",level)
	w.district.scenery.material.set_shader_parameter("sunset",level)
	w.props.material.set_shader_parameter("dusk",level)

func update_leg() -> void:
	var n:int=w.leg
	var gathered:bool=w.chosen.get("meal","")=="figs"
	tray.visible=n<2 or gathered and n==2
	stag.deer.visible=n<2 or gathered and n==2
	var chosen:Array=w.chosen.get("picked",[])
	for i in FRUIT.size():
		fruit[i].visible=not (gathered and i in chosen)
	rations.visible=n==2 and not gathered
	if n==2:
		if gathered:
			for j in chosen.size():
				var m:=fruit[int(chosen[j])]
				m.show()
				if m.get_parent()!=tray:m.reparent(tray)
				m.position=inside(j)
		elif rations.visible:rations.position=w.hero.position
	daylight(.127 if n>2 else .47 if n<2 else .638,.0)
	fire.visible=n>=3

func inside(j:int) -> Vector3:
	return Vector3(.079 if j%2 else -.079,.154,.076 if j>1 else -.076)

func animate_stag(dt:float,quiet:bool) -> void:
	if not stag.deer.visible:return
	var place:=stag.deer.position
	var gap:float=w.hero.position.distance_to(place)
	if quiet and gap>48.:return
	if gap<5.6:alarm=2.47
	alarm=maxf(.0,alarm-dt)
	if alarm>.0:
		grazing=.0
		if w.hero.position.distance_to(GLADE[stage])<11.:stage=(stage+2)%4
	var target:Vector3=GLADE[stage]
	var stopping:bool=place.distance_to(target)<.15
	if stopping:
		if grazing<=.0:
			grazing=3.91+2.651*sin(stag.time*1.73)
			stage=posmod(stage+direction,GLADE.size())
	else:grazing=maxf(.0,grazing-dt)
	var danger:=1.-smoothstep(5.1,9.,gap)
	var rate:=.0
	if not stopping and grazing<=.0:rate=stag.advance(target,4.85 if alarm>.0 else .677,dt)
	var low:=smoothstep(.26,.762,grazing)
	stag.pose(dt,rate,low,maxf(danger,1. if alarm>.0 else .0),w.hero.position)

func tick(dt:float) -> void:
	if w.phase!="activity":animate_stag(dt,true)
	if fire.visible:plume.set_shader_parameter("elapsed",w.clock)

func arrive(scene:String,p:Vector3) -> Vector3:
	if scene=="counsel":
		after_dark=true
		for b in w.props.armoury.carried:b.hide()
		evening.show()
		if w.chosen.get("meal","")=="figs":tray.position=CAMP+Vector3(.656,.0,.366)
		else:rations.position=CAMP+Vector3(.656,.0,.366)
		daylight(.944,1.)
		w.director.audio.effect("promise-fire",-18.,.92)
		return CAMP
	if scene=="figs":return TREE+Vector3(.0,.0,2.106)
	return p

func leave(scene:String) -> void:
	if scene=="counsel":
		after_dark=false
		evening.hide()
		daylight(.137,.0)
		w.district.grade.set_shader_parameter("cut",.0)
		for b in w.props.armoury.carried:b.show()
		w.view.actors.sita.face_acting.shape("Blink",.0)
	if scene=="smoke":w.district.grade.set_shader_parameter("cut",.0)

func follow() -> void:
	if w.leg!=2 or w.phase!="roam":return
	var figs:bool=w.chosen.get("meal","")=="figs"
	var porter=w.view.actors.sita if figs else w.view.actors.lakshmana
	var spot:=w.props.family.bind_point(porter,"spine_03",Vector3(.0,-.197,.357)) as Vector3
	var anchor:Vector3=w.props.hands.balance(porter,spot,.208)
	var food:Node3D=tray if figs else rations
	food.position=anchor-Vector3.UP*.146
	food.rotation.y=porter.rotation.y
	w.props.hands.carry(porter,anchor,.208,1.,.284)
	porter.bends.sample()

func posture(scene:String,line:int,f:float) -> void:
	var a:Dictionary=w.view.actors
	var b=w.props.family
	if scene=="traces" and line==0:
		var amount:=1.-smoothstep(.61,.976,f)
		var who=a.lakshmana
		var centre:Vector3=Vector3(-6.,.022,53.)
		who.position=centre+Vector3(-.472,-.022,-.181)
		who.rotation.y=1.585
		b.body(who).lower(amount,1.852,true,false)
		var spot:=centre+Vector3(.0,.064,.0)
		w.props.hands.touch(who,false,spot,Vector3.FORWARD,Vector3(.163,-1.,.0),amount,.081)
		who.bends.sample()
	if scene=="counsel":
		var sita=a.sita
		sita.position=CAMP+Vector3(.92,.067,-1.73)
		sita.rotation=Vector3(-1.451,-1.373,.0)
		sita.acting(sita.rest_clip,.0,.218+.051*sin(w.clock*1.271),w.clock,{},.0,"tender",Vector3.INF,true)
		sita.face_acting.shape("Blink",1.)
		w.view.shadow_planes.sita.hide()
		for left in [true,false]:
			b.raise_hand(sita,left,sita.rig.to_global(Vector3(.056 if left else -.071,1.141,.118 if left else .183)),1.,.162)
		var quiet:float=sin(w.acting_clock*1.753)
		for j in 2:
			var man=a[KIN[j]]
			man.position=CAMP+Vector3(1.062 if j else -1.062,.0,-.092 if j else .133)
			man.rotation.y=-1.06 if j else 1.197
			b.body(man).lower(1.,.147+.014*quiet+.107*float(line==0 and j==0),false,false)
			var hand:Vector3=b.bind_point(man,"pelvis",Vector3(.142,.057,.353))
			b.raise_hand(man,true,hand,1.,.139)
			man.bends.sample()
		var fade:float=smoothstep(.84,1.,f) if line==3 else .0
		w.district.grade.set_shader_parameter("cut",fade)
	if scene=="smoke":
		for j in 3:
			var who=a[KIN[j]]
			var p:=Vector3(-37.+(j-1)*1.2,.0,-44.-sin(j*1.23)*.71)
			who.position=p
			who.rotation.y=lerp_angle(2.493,1.716,smoothstep(1.1,6.6,w.acting_clock))
			w.view.sync_shadow(KIN[j])

func compose(scene:String,line:int,f:float) -> Array:
	if scene=="traces":
		var centre:=Vector3(-6.,.0,53.)
		if line==0:
			var up:=smoothstep(.404,.947,f)
			return [centre+Vector3(.947+.385*up,.783+.832*up,1.486+.681*up),centre+Vector3(-.211,.102+.973*up,.043),41.,1]
		if line==2:return [centre+Vector3(2.87,1.49,3.267),centre+Vector3(-.3,1.255,-.03),38.,2]
	if scene=="figs":
		return [TREE+Vector3(-1.78+.37*f,1.481,4.763),TREE+Vector3(-.17,1.38,1.894),35.8,1]
	if scene=="stalk":
		var p:=w.place(w.target_point) as Vector3
		return [p+Vector3(2.31-.693*f,1.378,3.16),p+Vector3(.0,1.293,-.27),36.,1]
	if scene=="counsel":
		if line==0:return [CAMP+Vector3(-.63+.47*f,1.183,4.733-.57*f),CAMP+Vector3(.0,.741,.0),32.7,1]
		var s:float=1. if line==1 else -1.
		var who=w.view.actors.rama if line==1 else w.view.actors.lakshmana
		var focus:Vector3=who.eye_position()-Vector3.UP*.117
		var eye:=focus+Vector3(1.618*s,.181,1.09+.226*f)
		if line==3:return [CAMP+Vector3(-.446+f*.281,1.214,3.862),CAMP+Vector3(.0,.713,-.076),37.1,2]
		return [eye,focus,25.1,2]
	if scene=="smoke":
		if line==0:return [Vector3(-38.1+f*4.71,13.413,-38.387-f*5.53),Vector3(-5.,2.26,-67.),38.1,4]
		if line==1:
			if f<.48:return [Vector3(12.044+f*6.848,6.72,-61.496),Vector3(42.62,4.91,-52.6),29.47,3]
			return [Vector3(-32.,1.573,-47.),Vector3(-37.,1.242,-44.29),28.4,5]
		return [Vector3(-32.378+2.78*f,1.061,-45.45),Vector3(-27.,.977,-50.),35.7,4]
	return []
