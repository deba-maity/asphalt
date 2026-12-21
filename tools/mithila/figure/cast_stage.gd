extends Node3D
# Offline portrait stage for the actual game performers and costumes.
const FILES := preload("res://mithila/space/assets.gd")
const ACTOR := preload("res://mithila/space/performer.gd")
const PAINT := preload("res://mithila/space/pigments.gd")
const COMPANY := preload("res://mithila/space/kosala/company.gd")
const PROPS := preload("res://mithila/space/kosala/property.gd")
const COSTUME := preload("res://mithila/space/kosala/wardrobe.gd")
const GROUPS := {
	"women":["malini","sita","dipika","potter"],
	"queens":["kausalya","kaikeyi","manthara"],
	"workers":["potter","dipika","mother"],
	"forest":["lakshmana","rama","sita"],
	"princes":["lakshmana","rama","bharata","shatrughna"],
	"wedding":["dasharatha","rama","sita","janaka"],
	"hosts":["malini","ketu","janaka","vishvamitra"],
	"palace":["kausalya","dasharatha","kaikeyi","manthara"],
	"river":["pilot","ferryman","guha","sumantra"],
	"hermits":["bharadvaja","valmiki","vasishtha","vishvamitra"],
	"city":["potter","dipika","warden","trijata"],
	"family":["father","mother","ascetic","prince"]
}
var cache: Dictionary
var camera := Camera3D.new()
var stage: Node3D
var shadow: ShaderMaterial
var craft := PROPS.new()
var sun := DirectionalLight3D.new()

func _ready() -> void:
	call_deferred("shoot")

func setup() -> void:
	var viewport := get_viewport()
	viewport.msaa_3d = Viewport.MSAA_4X
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("302c29")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e0e3ed")
	env.ambient_light_energy = .55
	camera.environment = env
	camera.near = .05
	camera.far = 22.
	add_child(camera)
	camera.current = true
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(sun)
	sun.shadow_enabled = true
	sun.light_color = Color("fff4dd")
	sun.light_energy = .6
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 11.
	sun.shadow_bias = .048
	sun.shadow_normal_bias = .7
	sun.light_angular_distance = 2.5
	sun.look_at(Vector3(.34,-.84,-.49),Vector3.UP)
	craft.w = {"area":"ayodhya"}
	craft.material.shader = preload("res://mithila/space/kosala/craft.gdshader")
	craft.material.set_shader_parameter("bark",load(FILES.BASE+"mango-bark.webp"))
	craft.material.set_shader_parameter("fabric",load(FILES.BASE+"saffron-silk.webp"))
	# Seamless curved floor, with the character meshes casting real shadows.
	var sweep := SurfaceTool.new()
	sweep.begin(Mesh.PRIMITIVE_TRIANGLES)
	var section: Array[Vector3] = [Vector3(0.,-.012,5.)]
	for t in 25:
		var a := .5*PI*t/24.
		section.append(Vector3(0.,-.012+1.6*(1.-cos(a)),-.8-1.6*sin(a)))
	section.append(Vector3(0.,7.,-2.4))
	for i in range(section.size()-1):
		for corner in [0,2,1,1,2,3]:
			var j: int = i + (corner>>1)
			var angle := .5*PI*clampf((j-1.)/24.,.0,1.)
			sweep.set_normal(Vector3(0.,cos(angle),sin(angle)))
			sweep.add_vertex(section[j]+Vector3(10.*(2.*(corner%2)-1.),0.,0.))
	var ground := MeshInstance3D.new()
	add_child(ground)
	ground.mesh = sweep.commit()
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow = ShaderMaterial.new()
	shadow.shader = Shader.new()
	shadow.shader.code = """
shader_type spatial;
render_mode cull_disabled, specular_disabled;
varying vec3 at;
uniform vec2 feet[12];
uniform int count;
void vertex(){at=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	float edge=length((SCREEN_UV-vec2(.5,.43))*vec2(1.4,.88));
	float halo=exp(-2.55*edge*edge);
	vec3 upper=mix(vec3(.091,.107,.135),vec3(.291,.318,.337),halo);
	float base=1.-smoothstep(.0,.94,at.y);
	vec3 col=mix(upper,vec3(.291,.272,.253)*(.56+.39*halo),base);
	float shade=1.;
	for(int i=0;i<12;i++){
		if(i>=count)break;
		vec2 diff=at.xz-feet[i];
		shade*=1.-.61*exp(-65.*dot(diff,diff));
		shade*=1.-.14*exp(-7.*dot(diff,diff));
	}
	ALBEDO=col*shade;
	EMISSION=col*shade*.39;
	ROUGHNESS=1.;
}
"""
	ground.material_override = shadow

func attach(id: String, layout: String, group: Array, yaw: float, x: float, style: String, at: float) -> ACTOR:
	var base: String = COMPANY.BODIES.get(id,id)
	var location := FILES.costume(base)
	if layout=="wedding" or layout=="bride":
		location = "wedding"
	var paint := PAINT.new()
	paint.location = location
	for path in FILES.files(base,location)+[FILES.MOTION,FILES.DIALOGUE,FILES.ROAD_QUESTION,FILES.ROAD_STRIDE]:
		if not cache.has(path):cache[path]=load(path)
	var actor := ACTOR.new()
	stage.add_child(actor)
	actor.assemble(base,location,cache)
	paint.finish_tree(actor,base)
	if id in COMPANY.BODIES:
		COSTUME.outfit(id,{"actors":{id:actor},"pigments":paint},craft)
	elif id=="sita" and layout in ["journey","forest","palacesita"]:
		COSTUME.journey_silk(actor,"farewell" if layout=="palacesita" else "tamasa")
	if actor.pilgrim:
		var staff:Node3D=load(FILES.STAFF).instantiate()
		actor.add_child(staff)
		paint.finish_tree(staff)
		actor.pilgrim.walking_stick=staff
	var prop
	if id in ["malini","ketu"] and style!="walk":
		var path := FILES.PIPE if id=="malini" else FILES.DRUM
		cache[path]=load(path)
		prop = preload("res://mithila/space/promise/pipe.gd").new() if id=="malini" else preload("res://mithila/space/promise/drum.gd").new()
		var item:=MeshInstance3D.new()
		stage.add_child(item)
		prop.bind(actor,item,cache,.0)
	actor.position.x=x
	actor.rotation.y=yaw
	var clip := actor.rest_clip
	if id in COMPANY.BODIES and base in ["ketu","malini"]:
		clip="promise/RestElder" if base=="ketu" else "chapter/RestSita"
	match id:
		"guha","warden","kaikeyi","prince":clip="promise/Indicate"
		"pilot","trijata","kausalya","sumantra":clip="promise/Listen"
		"dipika","bharata":clip="promise/Listen"
		"ferryman","manthara":clip="promise/Answer"
	if style=="hands":clip="promise/Promise"
	if style=="walk":clip=actor.pace_clip
	if style=="run":clip=actor.jog_clip
	if style=="action" and group.size()==1:clip="chapter/CeremonialLift"
	if not actor.player.has_animation(clip):clip=actor.rest_clip
	var eye:=Vector3(.21*x,1.946,5.) if absf(yaw)<.7 else actor.to_global(Vector3(0.,1.853,5.))
	for frame in 26:
		actor.pose(clip,at,.0)
		var regard:=style=="regard" and id=="sita"
		if regard:actor.phrases.cue("wedding",3,2.53+float(frame)/60.)
		actor.finish_pose(1./60.,at,{},.0,"vow" if regard else "warm",eye)
	if prop:prop.follow()
	if actor.face_acting.has_method("submit"):actor.face_acting.submit()
	return actor

func festival(style:String,second:bool) -> void:
	var crowd:=preload("res://mithila/space/promise/festival.gd").new()
	var group:=[]
	var ids:=[4,5,6] if second else [0,1,2,3]
	var soles:=PackedVector2Array()
	for k in FILES.GUESTS:
		cache[FILES.visitor(k)]=load(FILES.visitor(k))
		cache[FILES.guest_face(k)]=load(FILES.guest_face(k))
	for i in ids.size():
		var x:float=(i-(ids.size()-1)*.5)*.827
		group.append([x,0.,PI if style=="rear" else -.16*x,ids[i]])
		soles.append(Vector2(x-.1,0.))
		soles.append(Vector2(x+.1,0.))
	shadow.set_shader_parameter("count",soles.size())
	soles.resize(12)
	shadow.set_shader_parameter("feet",soles)
	var target:=Vector3(.0,.954,.0)
	camera.size=2.106
	camera.look_at_from_position(target+Vector3(0.,.32,5.7),target)
	crowd.meet(stage,cache,group)
	crowd.time=2.61
	crowd.refresh(target,2,.0,camera)
	crowd.contact.visible_instance_count=0
	if style=="far":
		for index in ids:
			var near_mesh:MultiMesh=crowd.nearby[index]
			var lower:MultiMesh=crowd.groups[index]
			if near_mesh.visible_instance_count==0:continue
			lower.set_instance_transform(0,near_mesh.get_instance_transform(0))
			lower.set_instance_color(0,Color.WHITE)
			lower.set_instance_custom_data(0,near_mesh.get_instance_custom_data(0))
			lower.visible_instance_count=1
			near_mesh.visible_instance_count=0

func arrange(shot:String) -> void:
	if stage:stage.free()
	stage=Node3D.new()
	add_child(stage)
	var layout:=shot.get_slice("_",0)
	var style:=shot.get_slice("_",1)
	var time:=shot.get_slice("_",2)
	if layout in ["festival","market"]:
		festival(style,layout=="market")
		return
	var group:Array=GROUPS.get(layout,[layout])
	if layout in ["bride","journey","palacesita"]:group=["sita"]
	if style=="study" and group.size()==1:
		group=[group[0],group[0],group[0]]
	elif style in ["turn","motion"]:
		group=[group[0],group[0],group[0]]
	var height:=2.24
	var centre:=.996
	var spacing:=1.03
	if group.size()>=4:spacing=.867
	if style=="bust":
		spacing=.745
		centre=1.406
		height=maxf(.91,.498*group.size())
	elif style=="regard":
		centre=1.47
		height=.79
	elif style=="hands":
		centre=1.148
		height=.43
	elif style=="hem":
		centre=.41
		height=.48
	elif style=="study":
		spacing=.315
		height=.624
		centre=1.495 if layout in ["sita","bride","malini","journey","palacesita"] else 1.528
	elif style=="face":
		centre=1.543 if layout in ["sita","bride","malini","journey","palacesita"] else 1.609
		height=.64
	var target:=Vector3(0.,centre,.0)
	camera.size=height
	camera.look_at_from_position(target+Vector3(0.,.32,5.7),target)
	var soles:=PackedVector2Array()
	for i in group.size():
		var x:float=spacing*(i-.5*(group.size()-1))
		var heading:float=-x*.265 if group.size()>1 else -.27
		var at:=.72+float(i)*.23 if time=="" else time.to_float()*.01
		if layout=="princes" and group[i]=="shatrughna":heading=.15
		if style=="turn":heading=[.17,PI*.5,PI-.38][i]
		elif style=="study":heading=[.62,.05,-1.15][i] if layout not in ["workers","queens"] else [.28,-.05,-.31][i]
		elif style=="motion":heading=[.36,PI*.5,PI-.51][i]
		elif style=="rear":heading=PI+heading
		elif style=="side":heading=PI*.5
		elif style=="face":heading=.185
		elif style=="regard":heading=-.36
		elif style=="hands":heading=.32
		elif style=="front":heading=.0
		var first:=stage.get_child_count()
		var performer:=attach(group[i],layout,group,heading,x,"walk" if style=="motion" else style,at)
		# The portraits share an orthographic frame. Separate the centre
		# performer and any held prop from the two adjacent sleeves in depth.
		if style=="study" and i==1:
			for idx in range(first,stage.get_child_count()):
				var piece:=stage.get_child(idx) as Node3D
				if piece:piece.position-=camera.basis.z*.50
		for foot: int in [performer.foot_l,performer.foot_r]:
			var pt:=performer.rig.to_global(performer.rig.get_bone_global_pose(foot).origin)
			soles.append(Vector2(pt.x,pt.z))
	shadow.set_shader_parameter("count",soles.size())
	soles.resize(12)
	shadow.set_shader_parameter("feet",soles)

# Capture an uninterrupted performance in fixed time. The same performers
# remain on stage across frames, so the spring movement of cloth, jewellery
# and braid has its full history even during slow headless WebGL capture.
func reel(sequence:String,count:int) -> void:
	var stride:=sequence=="steps"
	var answer:=sequence=="promise"
	var household:=sequence=="household"
	var look:=sequence=="glance"
	var layout:="queens_study" if household else ("sita_motion_00" if stride else ("bride_face" if answer else "sita_face"))
	arrange(layout)
	var cast:Array[Node]=stage.get_children().filter(func(node:Node):return node is ACTOR)
	assert(not cast.is_empty())
	const RATE:=30
	const DT:=1./60.
	for i in range(-30,count):
		var t:=maxf(.0,float(i)/RATE)
		var phase:=maxf(.0,float(i)/float(count-1))
		var angle:=sin((phase-.5)*PI)
		var target:=Vector3(.0,.94,.0)
		camera.size=2.126
		var feet:=PackedVector2Array()
		if answer or look:
			target.y=(1.389+.065*angle) if answer else 1.447
			camera.size=.72-.094*angle if answer else .459+.035*angle
		if household:
			for k in cast.size():cast[k].position.x=(k-1)*.596
			target.y=1.416
			camera.size=1.105
		camera.look_at_from_position(target+Vector3(0.,.24,5.7),target)
		for j in cast.size():
			var actor:=cast[j] as ACTOR
			var clip:=actor.rest_clip
			var mood:="warm"
			if stride:
				clip=actor.pace_clip
			elif answer:
				clip="promise/Promise"
				actor.rotation.y=-.333+.245*angle
				mood="vow"
			elif household:
				clip=["promise/Listen","promise/Indicate","promise/Answer"][j]
				if not actor.player.has_animation(clip):clip="chapter/RestSita"
			else:
				actor.rotation.y=.192+.608*angle
			var duration:=actor.player.get_animation(clip).length
			var eye:=actor.to_global(Vector3(.11,1.746,4.))
			if not stride:eye=Vector3(.65*sin(t*1.4)-.24,1.77+.078*cos(t*1.17),3.1)
			for sample in 2:
				var at:=maxf(.0,t-(1-sample)*DT)
				if stride:at=fposmod(at,duration)
				actor.pose(clip,at,.0)
				if answer:actor.phrases.cue("wedding",2,at)
				if look:actor.phrases.cue("janaka",1,at)
				actor.finish_pose(DT,at,{},.0,mood,eye)
			for foot:int in [actor.foot_l,actor.foot_r]:
				var pt:=actor.rig.to_global(actor.rig.get_bone_global_pose(foot).origin)
				feet.append(Vector2(pt.x,pt.z))
		shadow.set_shader_parameter("count",feet.size())
		feet.resize(12)
		shadow.set_shader_parameter("feet",feet)
		if i<0:continue
		for j in 2:await RenderingServer.frame_post_draw
		JavaScriptBridge.eval("window.pose={i:%d,name:'%s-%04d'}"%[i,sequence,i],true)
		while not bool(JavaScriptBridge.eval("window.studioRead===%d"%i,true)):
			await get_tree().process_frame
	JavaScriptBridge.eval("window.pose={i:%d,name:'end'}"%count,true)

func shoot() -> void:
	setup()
	var config: Dictionary = JSON.parse_string(JavaScriptBridge.eval("JSON.stringify(window.studioConfig)",true))
	var shots:=str(config.views).split(",")
	if shots[0].begins_with("reel_"):
		await reel(shots[0].get_slice("_",1),clampi(shots[0].get_slice("_",2).to_int(),2,600))
		return
	for i in shots.size():
		arrange(shots[i])
		for j in 5:await RenderingServer.frame_post_draw
		JavaScriptBridge.eval("window.pose={i:%d,name:'%s'}"%[i,shots[i]],true)
		while not bool(JavaScriptBridge.eval("window.studioRead===%d"%i,true)):
			await get_tree().process_frame
	JavaScriptBridge.eval("window.pose={i:%d,name:'end'}"%shots.size(),true)
