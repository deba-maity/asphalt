extends Node3D

const Assets = preload("res://mithila/space/assets.gd")
const Actor = preload("res://mithila/space/performer.gd")
const Materials = preload("res://mithila/space/pigments.gd")
const SHOTS = [
	"close", "profile", "three", "opp", "back", "full", "back_full",
	"reach", "stride","stride_back","speak","blink","eyes","dusk","fire","front"
]
var camera := Camera3D.new()
var model: Actor
var other:Actor
const Pair=preload("res://mithila/space/promise/pair.gd")
var cache := {}
var paints := Materials.new()
var speech: Dictionary
var role: String
var scene: String
var study:ShaderMaterial
var carrier

func _ready() -> void:
	call_deferred("run")

func run() -> void:
	var config: Dictionary = JSON.parse_string(JavaScriptBridge.eval("JSON.stringify(window.studioConfig)",true))
	role = config.role
	scene = config.scene
	paints.location=scene
	var shots: Array = SHOTS if config.views=="all" else Array(str(config.views).split(","))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("89877d")
	camera.environment = env
	camera.near = .04
	camera.far = 12.
	add_child(camera)
	camera.current = true
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	if role=="guests":
		await company(shots)
		return
	for path in Assets.files(role,scene)+[Assets.MOTION,Assets.DIALOGUE,Assets.ROAD_QUESTION,Assets.ROAD_STRIDE]:
		cache[path] = load(path)
	if shots[0]=="native":
		shots.pop_front()
		var filename:String={"rama":"road-rama-head","lakshmana":"lakshmana-portrait","sita":"sita-portrait"}[role]
		cache[Assets.files(role,scene)[1]]=load(Assets.BASE+filename+".glb")
	model = Actor.new()
	add_child(model)
	model.assemble(role,scene,cache)
	paints.finish_tree(model,role)
	if role=="malini":
		carrier=preload("res://mithila/space/promise/pipe.gd").new()
		cache[Assets.PIPE]=load(Assets.PIPE)
		var pipe:=MeshInstance3D.new()
		add_child(pipe)
		carrier.bind(model,pipe,cache,.0)
	if role=="ketu":
		carrier=preload("res://mithila/space/promise/drum.gd").new()
		cache[Assets.DRUM]=load(Assets.DRUM)
		var drum:=MeshInstance3D.new()
		add_child(drum)
		carrier.bind(model,drum,cache,.0)
	if model.pilgrim:
		var wand:Node3D=load(Assets.STAFF).instantiate()
		model.add_child(wand)
		paints.finish_tree(wand)
		model.pilgrim.walking_stick=wand
	if str(shots[0]).begins_with("pair_"):
		for path in Assets.files("sita","wedding"):
			if not cache.has(path):cache[path]=load(path)
		other=Actor.new()
		add_child(other)
		other.assemble("sita","wedding",cache)
		paints.finish_tree(other,"sita")
		model.transform=Pair.mark("rama",true)
		other.transform=Pair.mark("sita",true)
	if str(shots[0]).begins_with("inspect_"):
		isolate_passes()
	var dialogue:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/performances.json"))
	speech=dialogue[{"lakshmana":"road-0","sita":"promisevow-1","vishvamitra":"road-1","janaka":"janaka-0"}.get(role,"road-2")]
	for i in shots.size():
		compose(shots[i])
		if carrier:carrier.follow()
		if model.face_acting.has_method("submit"):model.face_acting.submit()
		for frame in 3:
			await RenderingServer.frame_post_draw
		JavaScriptBridge.eval("window.pose={i:%d,name:'%s'}"%[i,shots[i]],true)
		while not bool(JavaScriptBridge.eval("window.studioRead===%d"%i,true)):
			await get_tree().process_frame
	JavaScriptBridge.eval("window.pose={i:%d,name:'end'}"%shots.size(),true)

func company(shots:Array) -> void:
	var cast:=preload("res://mithila/space/promise/festival.gd").new()
	var group:=[]
	for k in Assets.GUESTS:
		group.append([(k-3)*6.1,.0,.0,k])
		cache[Assets.visitor(k)]=load(Assets.visitor(k))
		cache[Assets.guest_face(k)]=load(Assets.guest_face(k))
	cast.meet(self,cache,group,false,scene=="vigil")
	if scene=="fabric":
		var shader:=Shader.new()
		shader.code=cast.INK.code.replace("void vertex()", "varying vec3 test_n; uniform int layer;\nvoid vertex()").replace("float key=smoothstep","test_n=layer==1?n:(layer==2?decode_normal(UV2.y):NORMAL);\nfloat key=smoothstep").replace("ALBEDO=c+reflection;", "ALBEDO=.5+.5*test_n;")
		for ink in cast.inks:ink.shader=shader
	for i in shots.size():
		var name_:String=shots[i]
		var index:=name_.get_slice("_",1).to_int()
		var second:=name_.get_slice("_",2).to_float()*.1
		var focal:=Vector3((index-3)*6.1,1.254,.0)
		camera.size=1.372
		if name_.begins_with("step"):
			var walker=cast.people[index][0]
			walker.dye.g=second*.1
			walker.dye.b=1.
			cast.previous=-1
		if name_.begins_with("full") or name_.begins_with("step"):
			focal.y=.961
			camera.size=2.154
		if name_.begins_with("face"):
			focal.y=1.504
			camera.size=.686
		var yaw:=name_.get_slice("_",3).to_float()*.01
		camera.look_at_from_position(focal+Vector3(0.,.091,2.56).rotated(Vector3.UP,yaw),focal)
		if name_.begins_with("feet"):
			focal+=Vector3(.286,-.678,-.47)
			camera.size=2.721
			camera.look_at_from_position(focal+Vector3(0.,2.96,1.37).rotated(Vector3.UP,yaw),focal)
		camera.reset_physics_interpolation()
		cast.time=second
		cast.refresh(focal,2,.0,camera)
		for guest in Assets.GUESTS:
			if guest!=index:
				cast.nearby[guest].visible_instance_count=0
				cast.groups[guest].visible_instance_count=0
		cast.previous=-1
		if name_.begins_with("far"):
			var near:MultiMesh=cast.nearby[index]
			var far:MultiMesh=cast.groups[index]
			if near.visible_instance_count==1:
				far.set_instance_transform(0,near.get_instance_transform(0))
				far.set_instance_color(0,Color.WHITE)
				far.set_instance_custom_data(0,near.get_instance_custom_data(0))
				far.visible_instance_count=1
				near.visible_instance_count=0
		if scene=="fabric":
			for ink in cast.inks:ink.set_shader_parameter("layer",name_.get_slice("_",4).to_int())
		for frame in 7:await RenderingServer.frame_post_draw
		if scene=="inspect":
			var batch:MultiMesh=cast.nearby[index]
			print(name_," camera ",camera.global_transform," projected ",camera.unproject_position(focal)," instance ",batch.get_instance_transform(0).origin," count ",batch.visible_instance_count," bounds ",batch.get_aabb())
		JavaScriptBridge.eval("window.pose={i:%d,name:'%s'}"%[i,name_],true)
		while not bool(JavaScriptBridge.eval("window.studioRead===%d"%i,true)):
			await get_tree().process_frame
	JavaScriptBridge.eval("window.pose={i:%d,name:'end'}"%shots.size(),true)

func isolate_passes() -> void:
	# Inject the inspection passes into a private shader copy only.
	for mesh:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		for surface in mesh.mesh.get_surface_count():
			var mat:=mesh.get_active_material(surface) as ShaderMaterial
			if mat==null or mat.shader.resource_path.get_file()!="skin.gdshader":continue
			var shader:=Shader.new()
			var output:="""
	if(debug_layer==1) ALBEDO=(texture(pigment,UV).rgb-vec3(.60,.38,.22))*3.3+.50;
	if(debug_layer==2) ALBEDO=vec3(access*2.14-1.12);
	if(debug_layer==3) ALBEDO=n*.50+.5;
	if(debug_layer==4) ALBEDO=(normal-n)*2.5+.5;
	if(debug_layer==5) ALBEDO=vec3(illumination.xy,.0);
	if(debug_layer==6) ALBEDO=vec3(UV,.0);
	if(debug_layer==7) ALBEDO=vec3(sat(dot(n,DAY_KEY)));
	if(debug_layer==8) ALBEDO=vec3(normalize(cross(dFdx(point),dFdy(point)))*.5+.5);
	if(debug_layer==9) {
		vec2 a=dFdx(UV);
		vec2 b=dFdy(UV);
		float orientation=sign(a.x*b.y-b.x*a.y);
		vec3 du=normalize(b.y*dFdx(point)-a.y*dFdy(point))*orientation;
		vec3 dv=normalize(a.x*dFdy(point)-b.x*dFdx(point))*orientation;
		ALBEDO=.5+.5*vec3(dot(tangent_axis,du),dot(bi_axis,dv),dot(n,normalize(cross(du,dv))));
	}
	if(debug_layer==10) ALBEDO=normal*.5+.5;
}
"""
			shader.code=mat.shader.code.left(mat.shader.code.rfind("}")).replace("void fragment()", "uniform int debug_layer;\nvoid fragment()")+output
			var saved:Dictionary={}
			for item in mat.shader.get_shader_uniform_list():
				saved[item.name]=mat.get_shader_parameter(item.name)
			study=mat
			study.shader=shader
			for parameter in saved:study.set_shader_parameter(parameter,saved[parameter])
			return

func compose(shot: String) -> void:
	var walking:=shot.begins_with("stride")
	var address:=shot.begins_with("ask_")
	var line:=shot.begins_with("line_")
	var cloth_test:=shot.begins_with("knot_") or shot.begins_with("hems_") or shot.begins_with("rear_")
	walking=walking or cloth_test
	var question:=shot in ["reach","speak"] or address
	var clip:=model.pace_clip if walking else ("chapter/Answer" if question else model.rest_clip)
	if question and role=="sita":clip="promise/VowSita"
	if not model.player.has_animation(clip): clip=model.rest_clip
	var at:=.30 if walking else (1.32 if shot=="reach" else (.56 if question else .76))
	if cloth_test:
		at=float(shot.get_slice("_",1))*.01
	if address:
		clip=model.rest_clip
		at=float(shot.get_slice("_",1))*.01
	if shot.begins_with("idle_"):
		at=float(shot.get_slice("_",1))*.01
	if shot.begins_with("stride_") and shot.get_slice("_",1).is_valid_int():
		at=float(shot.get_slice("_",1))*.01
	if shot.begins_with("reply_"):
		clip="chapter/Answer"
		at=float(shot.get_slice("_",1))*.01
	if line:
		clip=model.rest_clip
		at=float(shot.get_slice("_",2))*.01
		var label:=shot.get_slice("_",1)
		var library:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voices/performances.json"))
		speech=library["promise"+label if library.has("promise"+label) else label]
	var prescribed:=shot.begins_with("pose_")
	if prescribed:
		at=float(shot.get_slice("_",2))*.01
		var name:=shot.get_slice("_",1)
		clip="chapter/"+name if model.player.has_animation("chapter/"+name) else "promise/"+name
	var stage:=shot.begins_with("lift") or shot.begins_with("settle") or shot.begins_with("palm")
	if shot.begins_with("sari_") or shot.begins_with("sleeve_"):
		clip="promise/Promise" if shot.contains("vow") else "chapter/RestSita"
		if shot.contains("rise"):clip="promise/VowSita"
		if shot.contains("handoff"):clip="chapter/GiveHand"
		at=float(shot.get_slice("_",1))*.01
	if stage:
		clip="chapter/CeremonialLift"
		if shot.begins_with("settle"):clip="chapter/ReturnTheBow"
		if shot.begins_with("palm"):clip="chapter/TakeHand"
		at=float(shot.get_slice("_",1))*.01
	var pan:=shot.begins_with("pan_") or shot.begins_with("orbit_")
	if shot.begins_with("pan_") and int(shot.get_slice("_",1))==0:
		if shot.ends_with("_2x"):
			get_viewport().msaa_3d=Viewport.MSAA_2X
		elif shot.ends_with("_4x"):
			get_viewport().msaa_3d=Viewport.MSAA_4X
		else:
			get_viewport().msaa_3d=Viewport.MSAA_DISABLED
	for i in (0 if pan and int(shot.get_slice("_",1))>0 else 40):
		model.pose(clip,at,.01)
		model.spoken_line=(0 if role=="lakshmana" else 2) if question else -1
		model.finish_pose(1./60.,at,speech if question or line else {},at,"warm",Vector3(0.,1.7,5.0))
	var head := model.face_acting.eyes_world()
	var target := head+Vector3(0.,-.04,-.05)
	var ray:=Vector3(.29,.018,.96)
	camera.size=.49
	match shot:
		"side","sideback":
			target=Vector3(0.,.955,0.)*model.scale.x
			camera.size=2.09
			ray=Vector3(-1.,.012,-.025 if shot=="side" else -.31)
		"painting","dress","dress_l","dress_r":
			target=model.to_global(Vector3(.0,.982,.02))
			camera.size=2.09
			ray=Vector3(.0,.0,1.)
			if shot.begins_with("dress"):
				target=model.to_global(Vector3(.0,.802,.04))
				camera.size=.958
				if shot=="dress_l":ray=Vector3(-.75,.06,.65)
				elif shot=="dress_r":ray=Vector3(.69,.034,.71)
		"brow":
			camera.size=.365
			target=head+Vector3(.0,.0,-.069)
			ray=Vector3(-.135,-.21,1.)
		"profile":
			ray=Vector3(-1.,.01,.07)
			camera.size=.48
		"three": ray=Vector3(-.91,.015,.55)
		"opp": ray=Vector3(.94,.03,.46)
		"front":
			target=Vector3(0.,1.38,0.)*model.scale.x
			ray=Vector3(.15,.065,1.)
			camera.size=1.22
		"back":
			ray=Vector3(-.47,.10,-1.)
			target.y-=.12
			camera.size=.87
		"full","back_full","stride","stride_back":
			target=Vector3(0.,.96,0.)*model.scale.x
			camera.size=2.08
			ray=Vector3(.49,.055,-.90) if shot.contains("back") else Vector3(-.49,.055,.90)
		"reach":
			ray=Vector3(-.32,.04,1.)
			target.y-=.29
			camera.size=1.25
		"speak","fire": ray=Vector3(-.42,.022,.92)
		"blink": model.face_acting.shape("Blink",1.)
		"eyes":
			target=head+Vector3(0.,-.012,0.)
			camera.size=.18
			ray=Vector3(-.08,.0,1.)
		"wreath","petal","wreath_lit","jasmine":
			target=model.to_global(Vector3(.0,1.407,.12))
			camera.size=.526
			ray=Vector3(.0,.04,1.)
			if shot=="petal" or shot=="jasmine":
				target+=Vector3(.094,.025,-.01)
				ray=Vector3(-.33,.075,1.) if shot=="petal" else Vector3(.79,.14,.59)
				camera.size=.232
	if cloth_test:
		var knot:=shot.begins_with("knot_")
		target=model.to_global(Vector3(-.115,1.02,.103) if knot else Vector3(.0,.415,-.042))
		camera.size=.369 if knot else .695
		ray=Vector3(-.23,.061,1.) if knot else Vector3(.01,-.32,1.)
		if shot.ends_with("_l"):ray=Vector3(-.876,-.031,.33)
		if shot.ends_with("_b"):ray=Vector3(.14,-.26,-1.)
	if line or prescribed:
		target=Vector3(0.,1.369,.10)*model.scale.x
		camera.size=1.18
		ray=Vector3(.25,.026,1.)
		if shot.ends_with("_l"):ray=Vector3(-.85,.074,.51)
		elif shot.ends_with("_r"):ray=Vector3(.85,.074,.51)
		elif shot.ends_with("_c"):
			target=head-Vector3(.0,.058,.0)
			camera.size=.454
			ray=Vector3(-.25,.04,1.)
	if role=="malini" and prescribed and shot.contains("_flute"):
		target=model.to_global(Vector3(-.14,1.454,.157))
		ray=Vector3(.0,.03,1.)
		camera.size=.762
		if shot.ends_with("_l"):ray=Vector3(-.977,.046,.31)
		if shot.ends_with("_r"):ray=Vector3(.977,.046,.31)
		if shot.ends_with("_t"):ray=Vector3(-.038,.99,.15)
	if role=="ketu" and prescribed and shot.contains("_hit"):
		target=model.to_global(Vector3(.04,.966,.267))
		camera.size=.953
		ray=Vector3(.0,.16,1.)
		if shot.ends_with("_l"):ray=Vector3(-.87,.33,.51)
		if shot.ends_with("_r"):ray=Vector3(.87,.33,.51)
	if shot.begins_with("rear_") or shot=="hip":
		target=model.to_global(Vector3(-.009,1.118,-.074))
		ray=Vector3(-.071,.211,-.971)
		camera.size=.556
		if shot.ends_with("_r"):ray=Vector3(.81,.21,-.668)
		if shot.ends_with("_l"):ray=Vector3(-.73,.1,-.684)
	if address:
		target=model.to_global(Vector3(-.124,1.357,.0))
		ray=Vector3(.11,.022,1.)
		if shot.ends_with("_l"):ray=Vector3(-.81,-.014,.54)
		if shot.ends_with("_r"):ray=Vector3(.78,.013,.57)
		camera.size=1.22
	if study:
		study.set_shader_parameter("debug_layer",int(shot.get_slice("_",1)))
		target=model.to_global(Vector3(.0,1.449,.12))
		camera.size=.385
		ray=Vector3(.0,.0,1.)
		if shot.ends_with("_torso") or shot.ends_with("_back"):
			target=model.to_global(Vector3(.0,1.265,.0))
			camera.size=.977
			if shot.ends_with("_back"):ray=Vector3(.0,.0,-1.)
		if shot.ends_with("_arm"):
			var upper:=model.rig.get_bone_global_pose(model.rig.find_bone("upperarm_r"))
			var hand:=model.rig.get_bone_global_pose(model.wrist_r)
			target=model.rig.to_global(upper.origin.lerp(hand.origin,.43))
			ray=Vector3(-.62,.033,.948)
			camera.size=.623
	if pan:
		var f:=float(shot.get_slice("_",1))
		var height:=float(get_viewport().get_visible_rect().size.y)
		target=model.to_global(Vector3(.0,1.04,.13))
		ray=Vector3(.0,.0,1.)
		camera.size=1.85
		if shot.begins_with("pan"):
			target.x+=f*.125*camera.size/height
		else:
			ray=Vector3(sin(.019*f-.38),.025,cos(.019*f-.38))
	if shot.begins_with("sari_") or shot.begins_with("sleeve_"):
		var sleeve:=shot.begins_with("sleeve_")
		var side:float=-1. if shot.ends_with("_r") else 1.
		var low:=shot.contains("waist")
		target=model.to_global(Vector3(.176*side if sleeve else .0,1.396 if sleeve else (1.019 if low else 1.293),.0))
		ray=Vector3(.71*side,.18,1.) if sleeve else Vector3(.11,.041,1.)
		if shot.contains("back"):ray=Vector3(side*.38,.22,-1.)
		if shot.contains("side"):ray=Vector3(side,.13,.0)
		camera.size=.391 if sleeve else (.612 if low else .842)
	if shot.begins_with("mouth_"):
		var phoneme:=int(shot.get_slice("_",1))
		for i in range(1,15):
			model.face_acting.shape("Mouth%02d"%i,.91 if i==phoneme else 0.)
		target=head+Vector3(0.,-.068,.016)
		ray=Vector3(-.62,.026,.94) if shot.ends_with("_s") else Vector3(.0,-.012,1.)
		camera.size=.096
	if stage:
		target=model.to_global(Vector3(.0,1.14,.13))
		ray=Vector3(-.72,.0,.92)
		camera.size=1.69
		if shot.ends_with("_r"):
			ray=Vector3(-1.,.3,-.13)
		if shot.ends_with("_n"):
			ray=Vector3(-1.,.11,-.14)
			camera.size=.638
			target=head+Vector3(.0,-.024,-.102)
		if shot.ends_with("_h"):
			target=model.palm(false)
			ray=Vector3(-.5,.35,.87)
			camera.size=.44
	if shot.begins_with("band") or shot.ends_with("_band") or shot.ends_with("_armlet"):
		var right:=not shot.contains("left")
		var suffix:="_r" if right else "_l"
		var joint:=model.wrist_r if right else model.wrist_l
		var elbow:int=model.rig.find_bone("lowerarm"+suffix)
		var shoulder:int=model.rig.find_bone("upperarm"+suffix)
		var distal:Vector3=model.rig.get_bone_global_pose(joint).origin
		var middle:Vector3=model.rig.get_bone_global_pose(elbow).origin
		var base:Vector3=model.rig.get_bone_global_pose(shoulder).origin
		var upper:=shot.ends_with("armlet")
		var ring:=base.lerp(middle,.58) if upper else distal.lerp(middle,.114)
		target=model.rig.to_global(ring)
		camera.size=.177 if upper else .135
		ray=Vector3(-.89 if right else .89,.092,-.32 if shot.contains("back") else .54)
	if shot.ends_with("_digits") or shot.ends_with("_nail"):
		var right:=not shot.contains("left")
		var joint:=model.wrist_r if right else model.wrist_l
		var basis:=model.rig.global_transform*model.rig.get_bone_global_pose(joint)*model.rig.get_bone_global_rest(joint).affine_inverse()
		var suffix:="_r" if right else "_l"
		var centre:int=model.rig.find_bone("middle_01"+suffix)
		target=model.rig.to_global(model.rig.get_bone_global_pose(centre).origin)
		camera.size=.202
		ray=basis.basis*Vector3(.17 if right else -.17,1.,.31)
		if shot.contains("inner"):ray=basis.basis*Vector3(.15,-.99,.23)
		if shot.contains("along"):ray=basis.basis*Vector3(-1. if right else 1.,.46,.28)
		if shot.ends_with("_nail"):
			target+=basis.basis*Vector3(-.045 if right else .045,0.,0.)
			camera.size=.121
	if shot.begins_with("arc_"):
		var angle:=deg_to_rad(shot.get_slice("_",1).to_float())
		var eye_level:=shot.ends_with("_head")
		target=head+Vector3(0.,-.041,-.046) if eye_level else model.to_global(Vector3(.0,1.291,.0))
		camera.size=.387 if eye_level else 1.075
		ray=Vector3(sin(angle),.016,cos(angle))
	if shot.ends_with("_pose"):
		target=model.to_global(Vector3(.0,1.29,.0))
		ray=Vector3(.014,.018,1.)
		if shot.contains("side"):ray=Vector3(-1.,.038,.08)
		if shot.contains("back"):ray=Vector3(-.32,.02,-1.)
		camera.size=1.31
	for piece: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		for slot in piece.mesh.get_surface_count():
			var mat:=piece.get_active_material(slot) as ShaderMaterial
			if mat:
				mat.set_shader_parameter("sunset",1. if shot in ["dusk","fire","wreath_lit"] else 0.)
				mat.set_shader_parameter("wedding_fire",shot in ["fire","wreath_lit"])
	if shot.begins_with("pair_"):
		at=float(shot.get_slice("_",1))*.01
		for k in 2:
			model.acting("chapter/TakeHand",.24,at,31.+at,{},.0,"vow",other.eye_position())
			other.acting("chapter/GiveHand",.24,at,31.+at,{},.0,"vow",model.eye_position())
		if model.shadows:model.shadows.touch(other.rig)
		if other.shadows:other.shadows.touch(model.rig)
		target=.5*(model.palm(false)+other.palm(false))
		camera.size=.225
		ray=Vector3(-.16,.27,1.)
		if shot.ends_with("_low"):ray=Vector3(.46,-.29,.89)
		if shot.ends_with("_over"):ray=Vector3(-.32,.9,-.23)
		if shot.ends_with("_back"):ray=Vector3(.24,.16,-1.)
	camera.position=target+ray.normalized()*4.
	camera.look_at(target,Vector3.UP)
