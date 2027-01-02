extends "res://mithila/space/borrowed/alliance_stage.gd"
# Vali speaks for himself before his family arrives. Both objections and
# both mourners are heard. None of the rites has a clock or a score.
const GRIP=preload("res://mithila/space/kosala/grip.gd")
const PAMPA=preload("res://mithila/space/borrowed/pampa_bank.gd")
var hands:=GRIP.new()
var king
var last_heading:=.337
var friend
var son
var mother
var wood:Node3D
var bier:=Vector3.ZERO
var bundle:=Vector3.ZERO
var gathered:=false
var water:Node3D
var drops:Array[MeshInstance3D]=[]
var vacant:=Vector3.ZERO
var shore:=Vector3.ZERO
var band:MeshInstance3D
var family:Node3D

# Both interviews take place on the same marks. The party lives under
# this location until the farewells, including the two actors waiting
# outside the first shot. A direct replay can start on either interview.
func relative(id:String,position:Vector3,yaw:=.0,waiting:=false):
	var body=family.get_node_or_null("Forest_"+id)
	if not body:
		body=VANARA.spawn(family,id)
		if waiting:
			var cast=body.get_node_or_null("CampaignCast")
			if cast:cast.costume(cast.role())
	body.visible=not waiting
	body.position=base+position
	body.rotation.y=yaw
	body.play(.0,.0)
	if not waiting:actors[id]=body
	return body

func setup() -> void:
	match mode:
		"alliance_question","alliance_kin":
			family=w.district.root.get_node_or_null("ValiFamily")
			if not family:
				family=Node3D.new()
				family.name="ValiFamily"
				w.district.root.add_child(family)
				preload("res://mithila/space/borrowed/kishkindha.gd").gate(w,family,base+Vector3.FORWARD*7.1)
			family.process_mode=Node.PROCESS_MODE_INHERIT
			family.show()
			king=relative("vali",Vector3(.28,.0,-3.742),.337)
			friend=relative("sugriva",Vector3(-1.527,.0,-2.443),2.328)
			friend.garland.visible=true
			w.hero.position=base+Vector3(1.18,.0,-1.854)
			actors.lakshmana.position=base+Vector3(2.664,.0,-1.372)
			poses.vali="wounded"
			var waiting:=mode=="alliance_question"
			if not waiting or not w.one_moment:
				mother=relative("tara",Vector3(1.821,.0,-3.474),-1.317,waiting)
				son=relative("angada",Vector3(.218,.0,-5.38),.0,waiting)
			if waiting:tell("cost","questions")
			else:tell("farewell","farewell")
		"alliance_rites":
			bier=base+Vector3(-.181,.0,-4.263)
			bundle=base+Vector3(3.64,.0,-1.131)
			wood=branches()
			wood.position=bundle+Vector3.UP*.137
			PAMPA.kin(w,stage,base,false)
			add("sugriva",Vector3(-1.883,.0,-3.86),1.178)
			mother=add("tara",Vector3(-2.154,.0,-2.452),1.643)
			son=add("angada",Vector3(1.788,.0,-4.733),-1.239)
			tell("branches","gather")
		"alliance_river":
			shore=base+Vector3(.0,.0,4.774)
			PAMPA.kin(w,stage,base,true)
			son=add("angada",Vector3(1.07,.0,3.982))
			friend=add("sugriva",Vector3(2.441,.0,3.881))
			mother=add("tara",Vector3(-1.12,.0,3.914))
			add("hanuman",Vector3(-1.849,.0,2.54))
			actors.lakshmana.position=base+Vector3(-2.932,.0,2.126)
			w.hero.rotation.y=.0
			libation()
			enter("river")

func branches() -> Node3D:
	var g:=G.new()
	for j in 6:
		var off:=Vector3(.0,.0,j*.041-.112)
		var high:=Vector3.UP*.031*(j%3)
		g.rod(Vector3.LEFT*(.73-.06*(j%2))+off+high,Vector3.RIGHT*(.69+.073*cos(j))+off+high,.042,.031,Color("c7894d"),8)
	for s:float in [-.386,.386]:
		g.rod(Vector3(s,.04,-.174),Vector3(s,.04,.152),.071,.071,Color("98582d"),8)
	return g.finish(stage)

func libation() -> void:
	water=w.props.bundle(stage,shore)
	for i in 9:
		var mesh:=G.new()
		mesh.oval(Vector3.ZERO,Vector3(.017,.069,.017),Color("8acacc"),4)
		drops.append(mesh.finish(water))
	water.hide()
	var crown:=G.new()
	for i in 24:
		var p:=Vector3(sin(i*TAU/24.),.0,cos(i*TAU/24.))
		var q:=Vector3(sin((i+1)*TAU/24.),.0,cos((i+1)*TAU/24.))
		var brim:=Vector3.UP*1.824
		crown.section(p*.148+brim,q*.148+brim,q*.113+brim+Vector3.UP*.124,p*.113+brim+Vector3.UP*.124,GOLD,Color("f7d57a"))
		if i%3==0:crown.oval(p*.139+brim+Vector3.UP*.038,Vector3(.017,.049,.017),RED,5)
	band=friend.mount(crown,"Head")
	band.hide()

func arrive(phase:String) -> void:
	match phase:
		"questions":options=["Why hide?","Whose authority?"]
		"farewell":
			show("rama",true)
			last_heading=king.rotation.y
		"listen":
			poses.vali="down"
			options=["Speak to Tara","Speak to Angada"]
		"gather":mark=bundle
		"carry":mark=bier+Vector3.BACK*1.29
		"river":mark=shore+Vector3.FORWARD*.974
		"offer":
			w.hero.position=shore+Vector3.FORWARD*.926
			w.hero.rotation.y=.0
			w.hero.stop()
		"crown":
			w.props.family.restore()
			hands.restore()
			show("rama",false)
			show("lakshmana",false)
			friend.position=base+Vector3(.0,.0,.0)
			son.position=base+Vector3(1.347,.0,-.667)
			mother.position=base+Vector3(-1.346,.0,-.627)
			actors.hanuman.position=base+Vector3(2.91,.0,.06)
			friend.garland.show()
			band.visible=not friend.appearance.portrait
			w.chosen.v_crown=true
			tell("crown","finish")

func shot(role:String,_other:String,dt:float) -> bool:
	if mode=="alliance_river" and role!="angada" and water:water.hide()
	# Stay on the family side of the archers. The default reverse puts a
	# quiver directly between the camera and Tara at the edge of the clearing.
	if mode=="alliance_kin" and role in ["tara","angada"]:
		var centre:=eye(role)
		var from:=Vector3(-1.187,.035,.837) if role=="tara" else Vector3(1.155,.116,.973)
		lens(centre+from,centre+Vector3(-.122 if role=="tara" else .083,-.143,.0),34.2,dt)
		return true
	if talk_keys[0]=="v_crown":
		lens(base+Vector3(.0,2.02,4.871),base+Vector3.UP*1.326,39.,dt)
		return true
	if talk_keys[0]=="v_water" and role=="angada":
		var p:=smoothstep(.0,.642,time)
		var tilt:=smoothstep(.894,1.402,time)
		son.rotation.y=.0
		var spot:Vector3=son.to_global(Vector3(.0,1.229-.184*tilt,.411+.042*tilt))
		spot=son.hands.balance(son,spot,.052)
		for side:float in [-1.,1.]:
			var facing:=Vector3(-side*.568,1.,.14+.426*tilt).normalized()
			var fingers:=Vector3(-side*.38,.22-.383*tilt,1.).normalized()
			son.hands.touch(son,side>0.,spot+Vector3.RIGHT*.052*side,facing,fingers,p,.394)
		water.position=spot
		water.visible=time>.893 and time<2.68
		for j in drops.size():
			var u:=fposmod((time-.893)*1.41+j*.111,1.)
			drops[j].position=Vector3(.021*sin(j*1.448),-.846*u*u,.039+u*.295)
		var target:Vector3=son.eye_position().lerp(spot,.477)
		lens(target+Vector3(.435,.313,1.724),target,36.,dt)
		return true
	return false

func step(dt:float,axis:Vector2) -> void:
	match state:
		"questions","listen","farewell":grief(dt)
		"gather","carry","flame":rite(dt,axis)
		"river","offer":at_water(dt,axis)

func grief(dt:float) -> void:
	var fixed:Vector3=king.position+Vector3.UP*1.28
	face("rama",fixed,dt)
	face("lakshmana",fixed,dt)
	face("sugriva",fixed,dt,"bow")
	if state=="questions":
		face("vali",eye("rama"),dt,"wounded")
		lens(fixed+Vector3(-3.783,.74,2.517),fixed+Vector3.BACK*.642,39.,dt)
		return
	var falling:=smoothstep(.0,1.562,time) if state=="farewell" else 1.
	king.rotation.y=lerp_angle(last_heading,-.265,smoothstep(.0,.811,falling))
	king.play(time,dt,"down",Vector3.INF,falling)
	var target:Vector3=king.eye_position()
	face("angada",target,dt,"bow",falling)
	face("tara",target,dt,"crouch",falling)
	var centre:Vector3=king.position+Vector3(.028,.842,-.29)
	lens(centre+Vector3(-.276,2.192,4.085),centre,40.,dt)
	if state=="farewell" and time>1.963:enter("listen",false)

func rite(dt:float,axis:Vector2) -> void:
	hands.restore()
	for id in ["tara","sugriva","angada","lakshmana"]:face(id,bier+Vector3.UP*.729,dt,"bow",.64,"grief")
	if state=="flame":
		face("rama",bier,dt,"idle",1.,"grief")
		lens(bier+Vector3(2.38,1.776,3.863),bier+Vector3.UP*1.014,43.,dt)
		if time>2.68:w.tasks.complete()
		return
	navigate(axis,dt,Rect2(base.x-3.17,base.z-3.14,8.313,4.236),2.08 if gathered else 3.31)
	if gathered:
		var p:Vector3=w.hero.to_global(Vector3(.0,1.066,.475))
		p=hands.balance(w.hero,p,.287)
		wood.global_position=p
		wood.rotation.y=w.hero.rotation.y
		hands.carry(w.hero,p,.287,1.,.81)
	var focus:Vector3=w.hero.position.lerp(mark,.376)
	lens(focus+Vector3(.0,3.873,5.431),focus+Vector3.UP*.798,50.,dt)

func at_water(dt:float,axis:Vector2) -> void:
	hands.restore()
	w.props.family.restore()
	var focus:=shore+Vector3.BACK*1.892
	for id in ["tara","angada","sugriva","lakshmana","hanuman"]:face(id,focus,dt,"bow",.573,"grief")
	if state=="river":
		navigate(-axis,dt,Rect2(base.x-2.5,base.z-.43,5.,4.598),2.41)
		lens(base+Vector3(.0,3.31,-3.24),shore+Vector3.UP*.651,48.,dt)
		return
	var raise:=smoothstep(.28,1.27,time)
	var kneel:=smoothstep(.0,.49,time)
	w.hero.acting("promise/GuideWater",dt,time,w.clock,{},.0,"grief",focus)
	w.props.family.body(w.hero).lower(kneel,.38,true,false)
	var point:Vector3=w.hero.to_global(Vector3(.0,.193+raise*.554,.572+raise*.061))
	point=hands.balance(w.hero,point,.069)
	hands.carry(w.hero,point,.072,kneel,.18)
	water.position=point
	water.visible=time>1.26 and time<2.23
	var pulse:=smoothstep(1.267,1.548,time)*(1.-smoothstep(2.237,2.426,time))
	var fall:=Vector3(point.x,.028,shore.z-.043)
	w.district.water.set_shader_parameter("rings",Vector4(fall.x,fall.z,pulse,1.))
	if water.visible:
		for j in drops.size():
			var u:=fposmod((time-1.26)*1.78+j*.109,1.)
			drops[j].position=Vector3(.043*sin(j*1.361),(fall.y-point.y)*u*u,u*(fall.z-point.z))
	lens(point+Vector3(1.55,.699,1.64),point+Vector3.UP*.152,38.,dt)
	if time>2.43:
		water.hide()
		w.props.family.restore()
		hands.restore()
		w.chosen.v_rite=true
		tell("water+succession","crown")

func press() -> void:
	match state:
		"questions":
			w.chosen.v_question="cover" if selected==0 else "authority"
			tell("cover+right+entrust" if selected==0 else "right+cover+entrust","finish")
		"listen":
			w.chosen.v_first="tara" if selected==0 else "angada"
			tell("mother+son+responsible" if selected==0 else "son+mother+responsible","finish")
		"gather","carry","river":
			if w.hero.position.distance_to(mark)>1.16:
				destination=mark
				return
			w.hero.stop()
			if state=="river":
				w.foley.play("wade",-16.)
				enter("offer")
			elif state=="gather":
				w.foley.play("timber",-21.)
				gathered=true
				enter("carry",false)
			else:
				hands.restore()
				wood.position=bier+Vector3.UP*.566
				wood.rotation.y=.0
				FIRE.campfire(w,stage,bier+Vector3.UP*.592)
				enter("flame")

func verb() -> String:
	if not options.is_empty():return "Listen"
	match state:
		"gather":return "Lift"
		"carry":return "Lay down"
		"river":return "Offer water"
	return ""

func hint() -> String:
	match state:
		"questions":return "Which objection will Rama hear first?"
		"listen":return "Choose whom to approach first."
		"gather":return "Find the bundle of sandalwood."
		"carry":return "Carry the branches to the funeral fire."
		"river":return "Join Angada at the river’s edge."
	return ""

func leave() -> void:
	hands.restore()
	if is_instance_valid(family):
		family.hide()
		family.process_mode=Node.PROCESS_MODE_DISABLED
		if mode=="alliance_kin" or w.one_moment:
			family.name="DepartingFamily"
			family.queue_free()
	if mode=="alliance_river":w.district.water.set_shader_parameter("rings",Vector4.ZERO)
