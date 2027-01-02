extends RefCounted

# Quiet beats at Shringaverapura, and the watch over the sleeping couple.
const CAMP:=Vector3(-20.46,.0,47.7)
const EMBERS:=Vector3(.04,.0,1.31)
const BEDS:=[Vector3(-.653,.0,-1.317),Vector3(.686,.0,-1.418)]
var w
var camp:Node3D
var quilts:Array[MeshInstance3D]=[]
var old_dusk:=.0
var was_resting:=false
var meeting:=Vector3.ZERO

static func campfire(walk,parent:Node3D,at:Vector3) -> void:
	var flame:=ShaderMaterial.new()
	flame.shader=preload("res://mithila/space/kosala/embers.gdshader")
	var aura:=ShaderMaterial.new()
	aura.shader=preload("res://mithila/space/kosala/wick.gdshader")
	aura.set_shader_parameter("strength",1.17)
	walk.props.part("camp_embers",parent,at,.0,false)
	for i in 8:
		var light:=MeshInstance3D.new()
		var plane:=QuadMesh.new()
		plane.size=Vector2(.486,.552+.231*sin(i*3.72)) if i else Vector2(2.77,2.56)
		light.mesh=plane
		light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		light.material_override=flame if i else aura
		light.position=at+Vector3(.207*sin(float(i)*3.43),.337+.042*cos(i*5.581),.109*cos(float(i)*1.273))
		parent.add_child(light)

func build(journey) -> void:
	w=journey
	camp=w.props.bundle(w.props.root,CAMP)
	camp.name="GuhaCamp"
	campfire(w,camp,EMBERS)
	for i in 2:
		var mat:MeshInstance3D=w.props.part("reed_mat",camp,BEDS[i],.0,false)
		var cover:MeshInstance3D=w.props.part("quilt",mat,Vector3.ZERO,.0,false)
		mat.scale=Vector3(1.18,1.,1.104 if i==0 else 1.087)
		# The quilt starts below the collar. Leave the roll at the head
		# of each reed mat exposed instead of covering the sleeping face.
		cover.scale=Vector3(.887 if i else .967,.94,.771 if i else .803)
		cover.position.z=.17 if i else .141
		cover.position.y=-.003
		cover.material_override=w.props.material.duplicate()
		cover.material_override.set_shader_parameter("pigment",Vector3(.41,.567,.674) if i else Vector3(.73,.649,.412))
		quilts.append(cover)
		var bow:MeshInstance3D=w.props.part(w.props.armoury.BOWS[i],camp,BEDS[i]+Vector3(.547 if i else -.567,.032,.171),.0,false)
		bow.rotation.x=PI*.5
	camp.hide()

func enter(scene:String,point:Vector3) -> Vector3:
	if scene=="friend":
		meeting=point
		return point
	if scene!="watch":return point
	was_resting=true
	w.district.crowd.held=true
	for bow in w.props.armoury.carried:bow.hide()
	camp.show()
	old_dusk=w.district.grade.get_shader_parameter("dusk")
	w.district.grade.set_shader_parameter("dusk",.88)
	w.district.grade.set_shader_parameter("watch",1.)
	w.district.horizon.material_override.set_shader_parameter("sunset",1.)
	w.view.FOOTHILLS.set_dusk(w.view.hills,1.)
	w.district.water.set_shader_parameter("dusk",1.)
	w.district.terraces.paint.set_shader_parameter("sunset",.799)
	w.district.scenery.material.set_shader_parameter("sunset",.799)
	w.director.audio.effect("promise-fire",-19.,.97)
	return CAMP+Vector3(.0,.0,.593)

func leave(scene:String) -> void:
	if scene!="watch" or not was_resting:return
	was_resting=false
	w.district.crowd.held=false
	for item in w.props.armoury.carried:item.show()
	w.district.grade.set_shader_parameter("dusk",old_dusk)
	w.district.grade.set_shader_parameter("watch",.0)
	w.district.horizon.material_override.set_shader_parameter("sunset",.0)
	w.view.FOOTHILLS.set_dusk(w.view.hills,.0)
	w.district.water.set_shader_parameter("dusk",.0)
	w.district.terraces.paint.set_shader_parameter("sunset",.0)
	w.district.scenery.material.set_shader_parameter("sunset",.0)
	camp.hide()
	for id in ["sita","rama"]:
		w.view.actors[id].face_acting.shape("Blink",.0)
		w.view.actors[id].remove_meta("laid_down_arms")

func rest(i:int) -> void:
	var id: String="sita" if i else "rama"
	var actor=w.view.actors[id]
	var t:float=w.clock+3.611*i
	var at:Vector3=BEDS[i]
	var age:float=w.acting_clock
	actor.show()
	actor.position=CAMP+at+Vector3(.0,.097 if i else .09,.681 if i else .843)
	actor.rotation=Vector3(-1.46,.018 if i else -.041,-.062 if i else .087)
	actor.set_meta("laid_down_arms",true)
	actor.acting(actor.rest_clip,.0,.416+.038*sin(t),w.clock,{},.0,"tender",Vector3.INF,true)
	w.view.shadow_planes[id].hide()
	w.props.family.body(actor).bend("Head",-.037+.024*sin(t*1.464))
	actor.face_acting.shape("Blink",1.)
	for left in [true,false]:
		var target:Vector3=actor.rig.to_global(Vector3(.071 if left else -.071,1.112,.098 if left else .154))
		w.props.family.raise_hand(actor,left,target,1.,.173)
	var quilt:=quilts[i]
	quilt.scale.y=(1.039 if i else 1.076)+.013*sin(t*1.618)+.011*sin(t*.554)
	quilt.position.x=.013*sin(age*.433+i)

func welcome(person,other,side:float,t:float) -> void:
	var approach:=smoothstep(.0,.247,t)
	var release:=smoothstep(.594,.851,t)
	var near:=approach-release
	var weight:=smoothstep(.156,.363,t)*(1.-smoothstep(.532,.757,t))
	var along:=side*(.886-.684*near-.317*release)
	person.position=meeting+Vector3(along,.0,side*.145)
	person.rotation.y=-side*PI*.5
	var family=w.props.family
	family.body(person).bow(.134*weight)
	for left:bool in [false,true]:
		var opposite:="upperarm_r" if left else "upperarm_l"
		var top:=.034 if (side>0.)==left else -.188
		var target:Vector3=family.bind_point(other,opposite,Vector3(-.033 if left else .033,top,.031))
		family.raise_hand(person,left,target,weight,.22)

func pose(scene:String,line:int,f:float) -> void:
	var a:Dictionary=w.view.actors
	if scene=="friend":
		var t:=f if line==0 else 1.
		var approach:=smoothstep(.0,.247,t)
		var release:=smoothstep(.594,.851,t)
		var gap:=.886-.684*(approach-release)-.317*release
		a.rama.position=meeting+Vector3(-gap,.0,-.145)
		a.guha.position=meeting+Vector3(gap,.0,.145)
		welcome(a.rama,a.guha,-1.,t)
		welcome(a.guha,a.rama,1.,t)
		w.view.sync_shadow("rama")
		w.view.sync_shadow("guha")
	if scene=="watch":
		rest(0)
		rest(1)
		var guard=a.lakshmana
		guard.rotation.y=-PI*.62+.342*sin(.511*w.acting_clock)
		w.props.family.body(a.guha).lower(1.,.109+.054*sin(1.23*w.clock),false,false)
		w.props.family.body(guard).bow(.081*sin(f*PI))
		if line==2:guard.face_acting.look_at_mark(a.rama.eye_position(),.032,.55,"loss",w.clock,true)
	if scene=="return":
		if line==2:
			var t:=smoothstep(.074,.364,f)*(1.-smoothstep(.741,1.,f))
			w.props.family.body(a.rama).bow(.17*t)
			w.props.family.raise_hand(a.rama,false,w.props.family.bind_point(a.sumantra,"upperarm_l",Vector3(.026,.015,.112)),t,.26)
		if line==3:w.props.family.body(a.sumantra).bow(.171*sin(PI*f))

func lens(scene:String,line:int,f:float) -> Array:
	if scene=="friend" and line==0:
		var focus:=meeting+Vector3(.0,1.338,.0)
		return [focus+Vector3(-1.213+.872*f,.042+.268*f,3.248-.517*f),focus,33.4,32]
	if scene=="watch":
		if line==0:
			var focus:=CAMP+Vector3(.0,.76,.018)
			return [focus+Vector3(1.24+.593*f,1.86-.416*f,4.92-.54*f),focus,37.,33]
		if line==1:
			var focus:=CAMP+Vector3(-.034,.268,-1.814)
			return [focus+Vector3(-1.098+.366*f,2.846-.142*f,.723-.131*f),focus,31.,34]
		var p:Vector3=w.view.actors.lakshmana.eye_position()-Vector3.UP*.201
		return [p+Vector3(-2.4+.286*f,.053,-.42-.657*f),p,26.,35]
	return []
