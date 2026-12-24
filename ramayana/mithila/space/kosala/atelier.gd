extends RefCounted
# Fittings stay in the owning chapter's pack. A scene reuses the original
# shapes and keeps a separate set of materials for each performer.
const LOOM=preload("res://mithila/space/kosala/loom.gdshader")
const LOCKS:="res://mithila/space/kosala/kosala-locks.glb"
const ROBES:="res://mithila/space/kosala/kosala-handloom.glb"
const HILL_SAGES:="res://mithila/space/kosala/kosala-sages.glb"
const FOREST_SAGES:="res://mithila/space/dandaka/dandaka-sages.glb"
const VISITOR:="res://mithila/space/dandaka/dandaka-visitor.glb"

var who
var props
var cloth:=ShaderMaterial.new()
var hidden:=ShaderMaterial.new()
var skin:Skin

func prepare(actor,p) -> void:
	who=actor
	props=p
	cloth.shader=LOOM
	cloth.set_shader_parameter("fibres",props.material.get_shader_parameter("fabric"))
	cloth.set_shader_parameter("rind",props.material.get_shader_parameter("bark"))
	cloth.set_shader_parameter("dusk",props.w.view.pigments.sunset)
	hidden.shader=LOOM
	hidden.set_shader_parameter("remove_layer",true)

func sculpt(path:String,id:String) -> ArrayMesh:
	# Compact releases mount named meshes for this cast. Full projects
	# still have the original imported collection for the whole chapter.
	if path==LOCKS:
		var style:=LOCKS.get_base_dir().path_join("kosala-lock-"+id.to_lower()+".res")
		if ResourceLoader.exists(style):return load(style) as ArrayMesh
	var parent:Node=props.root
	if not parent.has_meta("fitted_silhouettes"):parent.set_meta("fitted_silhouettes",{})
	var cache:Dictionary=parent.get_meta("fitted_silhouettes")
	if not path in cache:
		var file:PackedScene=load(path)
		var source:=file.instantiate()
		var models:Dictionary={}
		for piece:MeshInstance3D in source.find_children("*","MeshInstance3D"):
			models[String(piece.name)]=piece.mesh
		cache[path]=models
		source.free()
	return cache[path][id]

func piece(mesh:ArrayMesh,label:String,tone:Vector3) -> MeshInstance3D:
	var model:=MeshInstance3D.new()
	model.mesh=mesh
	model.name=label
	model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if tone==Vector3.ONE:model.material_override=cloth
	else:
		model.material_override=cloth.duplicate()
		model.material_override.set_shader_parameter("dye",tone)
	return model

func head(id:String,path:=LOCKS,tone:=Vector3.ONE) -> MeshInstance3D:
	var item:=piece(sculpt(path,id),id,tone)
	who.portrait.add_child(item)
	return item

func joint(id:String,joint_name:String,path:String,tone:=Vector3.ONE) -> MeshInstance3D:
	var item:=piece(sculpt(path,id),id,tone)
	var socket:=BoneAttachment3D.new()
	who.rig.add_child(socket)
	socket.bone_name=joint_name
	socket.add_child(item)
	item.transform=who.rig.get_bone_global_rest(socket.bone_idx).affine_inverse()
	return item

func drape(id:String,path:=ROBES,tone:=Vector3.ONE) -> MeshInstance3D:
	# Assign continuous weights across the shoulders, under the arms and
	# down the spine. The hem stays with the pelvis rather than stretching
	# from the head as a performer bows. Bind to the live body skeleton.
	var rig:Skeleton3D=who.rig
	if not skin:skin=rig.create_skin_from_rest_transforms()
	var pelvis:=rig.find_bone("pelvis")
	var spine:=rig.find_bone("spine_01")
	var ribs:=rig.find_bone("spine_02")
	var chest:=rig.find_bone("spine_03")
	var left:=rig.find_bone("clavicle_l")
	var right:=rig.find_bone("clavicle_r")
	var arms:=[rig.find_bone("upperarm_l"),rig.find_bone("upperarm_r")]
	var legs:=[rig.find_bone("thigh_l"),rig.find_bone("thigh_r")]
	var data:=sculpt(path,id).surface_get_arrays(0)
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var joints:=PackedInt32Array()
	var weights:=PackedFloat32Array()
	joints.resize(points.size()*4)
	weights.resize(points.size()*4)
	for j in points.size():
		var p:=points[j]
		var x:=absf(p.x)
		var side:=0 if p.x>=0. else 1
		var y:=p.y
		var top:=chest
		var base:=ribs
		var amount:=smoothstep(1.182,1.404,y)
		var secondary:=left if side==0 else right
		var accent:int=arms[side]
		var weight:=smoothstep(1.363,1.523,y)*smoothstep(.051,.184,x)
		var reach:=smoothstep(.186,.267,x)*smoothstep(1.31,1.466,y)
		if y<1.009:
			top=pelvis
			base=legs[side]
			amount=1.-smoothstep(.012,.41,1.009-y)*smoothstep(.0,.172,x)*.74
		elif y<1.099:
			top=spine
			base=pelvis
			amount=smoothstep(1.009,1.099,y)
		elif y<1.182:
			top=ribs
			base=spine
			amount=smoothstep(1.099,1.182,y)
		var primary:=(1.-weight)*(1.-reach)
		joints[4*j]=base
		joints[4*j+1]=top
		joints[4*j+2]=secondary
		joints[4*j+3]=accent
		weights[4*j]=(1.-amount)*primary
		weights[4*j+1]=amount*primary
		weights[4*j+2]=weight*(1.-reach)
		weights[4*j+3]=reach
	data[Mesh.ARRAY_BONES]=joints
	data[Mesh.ARRAY_WEIGHTS]=weights
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var item:=piece(mesh,id,tone)
	item.skin=skin
	item.skeleton=NodePath("..")
	rig.add_child(item)
	return item

func stole(label:String,pigment:String,hem:float=.0,royal:=false) -> void:
	# Each actor already has a continuous cut from left shoulder to waist.
	# Fold a new layer over the opposite shoulder. Remap every bind by
	# name, including the rolling clavicle and upper arm correctives.
	for body:MeshInstance3D in who.find_children("*","MeshInstance3D",true,false):
		if not body.mesh or not body.skin:continue
		for surface in body.mesh.get_surface_count():
			var material:=body.mesh.surface_get_material(surface)
			if material and material.resource_name=="RoadIndigo":
				cross_fold(body,surface,label,Color(pigment).srgb_to_linear(),hem,royal)
				return

func cross_fold(body:MeshInstance3D,surface:int,label:String,ink:Color,hem:float,royal:bool) -> void:
	var rig:Skeleton3D=who.rig
	if not skin:skin=rig.create_skin_from_rest_transforms()
	var source:=body.skin
	var mirrors:=PackedInt32Array()
	for j in source.get_bind_count():
		var name:=String(source.get_bind_name(j))
		if name.ends_with("_l"):name=name.trim_suffix("_l")+"_r"
		elif name.ends_with("_r"):name=name.trim_suffix("_r")+"_l"
		var index:=rig.find_bone(name)
		if index<0:index=rig.find_bone(source.get_bind_name(j))
		mirrors.append(index)
	var data:=body.mesh.surface_get_arrays(surface)
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var tangents:PackedFloat32Array=data[Mesh.ARRAY_TANGENT]
	var bones:PackedInt32Array=data[Mesh.ARRAY_BONES]
	var coords:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
	var colours:PackedColorArray=data[Mesh.ARRAY_COLOR]
	var triangles:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var kept:=PackedByteArray()
	kept.resize(points.size())
	for j in points.size():
		var p:=points[j]
		var curve:=coords[j].x
		var s:=coords[j].y
		if p.y>1.06 or (curve>1.42 and p.y>.996):kept[j]=1 if s>=hem else 0
		# Keep a little extra ease at the crossing over the sternum.
		var turn:=smoothstep(1.463,1.55,p.y)
		var outward:=smoothstep(.012,.086,absf(p.z))
		# The shoulder seam is duplicated at the two ends of the
		# four-unit UV strip. Close both folds over that same period.
		var cycle:=curve*TAU*.25
		var pleat:=.0018*sin(17.62*s+cycle)+.0009*sin(29.71*s-2.*cycle)
		p.x=-p.x*(1.035+.014*turn)
		p.y+=(.0125+pleat)*turn
		p.z+=signf(p.z)*outward*(.015+.009*(1.-turn)+pleat)
		points[j]=p
		normals[j].x=-normals[j].x
		tangents[4*j]*=-1.
		tangents[4*j+3]*=-1.
		colours[j]=ink
		coords[j]=Vector2((3.04 if royal else 2.04)+.91*clampf((s-hem)/(1.-hem),.0,1.),curve)
	for j in bones.size():bones[j]=mirrors[bones[j]]
	var faces:=PackedInt32Array()
	for j in range(0,triangles.size(),3):
		if kept[triangles[j]] and kept[triangles[j+1]] and kept[triangles[j+2]]:
			faces.append(triangles[j])
			faces.append(triangles[j+2])
			faces.append(triangles[j+1])
	data[Mesh.ARRAY_INDEX]=faces
	data[Mesh.ARRAY_VERTEX]=points
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_TANGENT]=tangents
	data[Mesh.ARRAY_BONES]=bones
	data[Mesh.ARRAY_TEX_UV]=coords
	data[Mesh.ARRAY_COLOR]=colours
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var item:=piece(mesh,label,Vector3.ONE)
	item.skin=skin
	item.skeleton=NodePath("..")
	rig.add_child(item)

func pin_braid(loose:=false) -> void:
	# Work with the original bind names, not hard-coded vertex numbers.
	# Omit the mobile plait and its cuff for pinned hair, leaving the
	# earring carriers, head and sewn sleeve bands on their original rig.
	for body:MeshInstance3D in who.find_children("*","MeshInstance3D",true,false):
		if not body.mesh or not body.skin:continue
		var bound:=body.skin
		var plait:=PackedByteArray()
		plait.resize(bound.get_bind_count())
		for j in plait.size():
			if String(bound.get_bind_name(j)).begins_with("Braid"):plait[j]=1
		for sid in body.mesh.get_surface_count():
			var prior:=body.mesh.surface_get_material(sid)
			if not prior:continue
			var slot:=prior.resource_name
			if slot not in ["Hair","WovenBorder","Jewellery"]:continue
			if slot=="Hair" and loose:
				body.set_surface_override_material(sid,hidden)
				continue
			var data:=body.mesh.surface_get_arrays(sid)
			var bones:PackedInt32Array=data[Mesh.ARRAY_BONES]
			var weight:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
			var index:PackedInt32Array=data[Mesh.ARRAY_INDEX]
			var counts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
			var remove:=PackedByteArray()
			remove.resize(counts.size())
			var stride:=bones.size()/counts.size()
			for j in counts.size():
				var hit:=.0
				for k in stride:
					if plait[bones[j*stride+k]]:hit+=weight[j*stride+k]
				var below:=slot=="Hair" and counts[j].y<1.662 and counts[j].z<-.086
				if hit>.39 or below:remove[j]=1
			var kept:=PackedInt32Array()
			for j in range(0,index.size(),3):
				if remove[index[j]] or remove[index[j+1]] or remove[index[j+2]]:continue
				kept.append(index[j])
				kept.append(index[j+1])
				kept.append(index[j+2])
			if kept.size()==index.size():continue
			if not kept.is_empty():
				data[Mesh.ARRAY_INDEX]=kept
				var mesh:=ArrayMesh.new()
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],{},Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if stride==8 else 0)
				var item:=piece(mesh,"Pinned"+slot,Vector3.ONE)
				item.material_override=body.get_active_material(sid)
				item.skin=bound
				item.skeleton=body.skeleton
				item.transform=body.transform
				body.get_parent().add_child(item)
			body.set_surface_override_material(sid,hidden)

func cover(slots:Array) -> void:
	for body:MeshInstance3D in who.find_children("*","MeshInstance3D",true,false):
		if not body.mesh or not body.skin:continue
		for i in body.mesh.get_surface_count():
			var original:=body.mesh.surface_get_material(i)
			if original and original.resource_name in slots:
				body.set_surface_override_material(i,hidden)

# Keep each facial profile on its own performer. The dimensions below
# are millimetres in the base portrait's bind space. See profiles.gdshaderinc.
const PROFILES:={
	"kaikeyi":[Vector4(2.46,.83,-.49,1.86),Vector4(1.12,-2.1,1.19,.71),Vector4(-2.31,2.72,0.36,2.04)],
	"kausalya":[Vector4(-0.93,-1.24,1.54,0.83),Vector4(1.26,3.09,-0.36,0.49),Vector4(1.84,-1.017,0.58,-0.89)],
	"manthara":[Vector4(2.64,-1.95,.98,3.11),Vector4(1.16,-2.1,1.67,-.93),Vector4(-2.13,-2.21,-1.34,-1.86)],
	"dipika":[Vector4(-2.32,3.36,-0.81,-1.35),Vector4(-1.63,2.76,-1.29,.46),Vector4(-1.34,1.61,1.06,1.39)],
	"mother":[Vector4(1.24,-1.59,1.27,-2.81),Vector4(-1.63,1.47,0.93,-1.32),Vector4(0.79,-1.91,-0.98,-1.04)],
	"potter":[Vector4(1.82,-1.42,2.39,1.23),Vector4(3.14,1.49,0.97,-1.23),Vector4(2.51,1.27,0.13,-2.31)],
	"anasuya":[Vector4(2.43,-1.87,-0.91,1.49),Vector4(-1.65,-1.03,.71,-.19),Vector4(-1.43,-1.21,0.86,0.93)],
	"mala":[Vector4(-1.12,1.82,1.01,1.76),Vector4(2.21,1.85,0.59,0.83),Vector4(1.25,-1.52,0.94,2.17)],
	"shurpanakha":[Vector4(1.21,.62,.38,3.31),Vector4(1.27,-1.71,1.21,.71),Vector4(1.627,3.24,-0.68,2.21)]
}

const COMPLEXIONS:={
	"bharata":"res://mithila/space/kosala/kosala-bharata-skin.webp",
	"guha":"res://mithila/space/kosala/kosala-guha-skin.webp",
	"sumantra":"res://mithila/space/kosala/kosala-sumantra-skin.webp",
	"viradha":"res://mithila/space/dandaka/dandaka-viradha-skin.webp",
	"dushana":"res://mithila/space/dandaka/dandaka-dushana-skin.webp",
	"khara":"res://mithila/space/dandaka/dandaka-khara-skin.webp",
	"kaikeyi":"res://mithila/space/kosala/kosala-kaikeyi.webp",
	"kausalya":"res://mithila/space/kosala/kosala-kausalya.webp",
	"manthara":"res://mithila/space/kosala/kosala-manthara.webp",
	"mala":"res://mithila/space/dandaka/dandaka-mala.webp",
	"shurpanakha":"res://mithila/space/dandaka/dandaka-shurpanakha.webp"
}

func sculpt_profile(id:String,place:String) -> void:
	var role:=id
	if id=="kaikeyi" and place=="lances":role="shurpanakha"
	if id=="potter" and place in ["dandaka","torrent","homefire"]:role="mala"
	if id=="mother" and place=="atri":role="anasuya"
	if id=="guha":
		if place=="viradha":role="viradha"
		elif place=="janasthana":role="dushana"
		elif place=="trishira":role="trishira"
	if id=="warden" and place in ["lances","janasthana","trishira","khara"]:role="khara"
	var ink:ShaderMaterial=who.portrait.material_override
	if role in COMPLEXIONS:
		ink.set_shader_parameter("pigment",load(COMPLEXIONS[role]))
	if not role in PROFILES:return
	var shape:Array=PROFILES[role]
	ink.set_shader_parameter("fitted_profile",true)
	ink.set_shader_parameter("bridge_depth",shape[0])
	ink.set_shader_parameter("facial_planes",shape[1])
	ink.set_shader_parameter("lower_profile",shape[2])

func outfit(id:String) -> void:
	var place:String=props.w.area
	sculpt_profile(id,place)
	if id in ["shatrughna","ascetic"]:
		var roots:Node3D=who.portrait.get_node_or_null("HeroHairline")
		if roots:roots.hide()
	match id:
		"kaikeyi":
			if place=="lances":
				pin_braid(true)
				head("Visitor",VISITOR)
				drape("Sheath",VISITOR)
				drape("VisitorCape",VISITOR)
				drape("Twist",VISITOR)
			else:
				pin_braid()
				head("Kekaya")
		"kausalya":
			pin_braid()
			var silk:=head("KoshalaSilk")
			var hanging:=cloth.duplicate() as ShaderMaterial
			hanging.set_shader_parameter("shoulder_veil",true)
			silk.material_override=hanging
			drape("Lamp")
		"manthara":
			pin_braid()
			head("Nurse")
			drape("Reed",ROBES,Vector3(.92,.812,.961))
		"dipika":
			head("Daughter")
		"mother":
			if place=="atri":
				pin_braid()
				drape("Ascetic")
		"potter":
			pin_braid()
			if place in ["dandaka","torrent","homefire"]:
				head("Forager")
				drape("Reed",ROBES,Vector3(.66,.976,1.377))
			else:
				head("Potter")
				drape("Kiln")
		"bharata":
			cover(["Diadem"])
		"warden":
			if place in ["ayodhya","bereft"]:
				cover(["Diadem"])
				head("Keeper")
				stole("Ward","693720",.13)
		"ascetic":
			cover(["SweptHair","KnotBinding"])
			head("Novice")
		"father":
			head("Father")
			stole("Penitent","806956",.14)
		"prince":
			if place=="viradha":
				cover(["Diadem","MalaThread","Rudraksha"])
				head("Gandharva")
			elif place=="monsoon":head("Hunter")
			elif place=="dandaka":
				cover(["Diadem"])
				head("Keeper",LOCKS,Vector3(.78,.87,.91))
		"shatrughna":
			cover(["SweptHair","KnotBinding"])
			head("Younger")
		"guha":
			if place in ["ganga","ingudi"]:
				head("Chieftain")
		"pilot":
			if place in ["dandaka","torrent"]:
				cover(["Diadem"])
				head("Flood")
				drape("Rower",ROBES,Vector3(.94,.812,1.122))
		"ferryman":
			if place!="janasthana":
				head("Oarsman")
				drape("Rower")
		"trijata":
			cover(["Diadem"])
			head("Cowherd")
			stole("Herdsman","8d704d",.19)
		"sumantra":
			stole("Council","782e24",.04,true)
		"valmiki","bharadvaja","vasishtha":
			if place=="atri":
				head("Atri",FOREST_SAGES)
				stole("Ash","bb894d",.05)
			elif place=="agastya":
				head("Agastya",FOREST_SAGES)
				cover(["MalaThread","Rudraksha"])
			elif place in ["dandaka","torrent"]:
				if id=="valmiki":
					head("Sharabhanga",FOREST_SAGES)
				else:
					head("Sutikshna",FOREST_SAGES)
					stole("Grove","6d412a",.23)
			else:
				head(id.capitalize(),HILL_SAGES)
				if id=="bharadvaja":stole("Pilgrim","a95e31",.12)
				if id=="valmiki":stole("Ash","bb894d",.05)
