extends Node3D
# Bind the cast materials once. The campaign owns animation, gaze and speech.
const Theater=preload("res://mithila/space/company/road_portrait.gd")
const Atlas=preload("res://mithila/space/assets.gd")
const FITTED_SKIN=[
	"Guha","Ferryman","Boatman","Sumantra","Charioteer","Mahout","LankaDriver","Trijata","Bearer",
	"Elder","Guest03","Guest05","IslandElder","WaterBearer","Coppersmith","Pilot","Miller","Carrier","Venu",
	"Ketu","FestivalDrummer","SiegeDrummer",
	"Bharata","Shatrughna","BharataRegent","Janaka","Dasharatha","Vibhishana","Suparshva",
	"Indrajit","Atikaya","Jambumali","EarlierPrince","RivalPrince","Guest02","Prince",
	"Durjaya","Sarpasya","RakshasaArcher","Attendant03",
	"Vishvamitra","Gautama","Atri","Sharabhanga","Guest06","Visitor","Ascetic","HanumanAscetic","Parashurama",
	"WeddingPriest","WaterPriest","Valmiki","Vasishtha","Bharadvaja","Agastya","Sutikshna","Father",
	"Agni","Brahma","Indra","Ocean","Mainaka","Matali","Tumburu",
	"MarichaHost","Subahu","Aksha","Viradha","Khara","Dushana","Trishira",
	"Prahasta","Narantaka","Devantaka","Mahodara","Mahaparshva","Shyenagami","Prithugriva",
	"Yajnashatru","Vihangama","Karaviraksha","Parusha","Kalakarmuka","Hemamali","Mahamali",
	"Rudhiraksha","Mahakapala","Sthulaksha","Pramathi","RakshasaSpearman","RakshasaCaptain","ThirdClaimant",
	"HermitageLancer","HermitageSlinger","HermitageShield","PalaceGuard","BannerBearer","Warden","GateSentry",
	"Footman01","Footman02","Footman03","ChariotGuard","Watchman","Guard","Herald",
	"Attendant01","Attendant02","Attendant04","SpearGuard"]
var lamp:OmniLight3D
var neck_skin:ShaderMaterial
var portrait:ShaderMaterial
var face:MeshInstance3D
var current:Dictionary
var rig:Skeleton3D
var skin_materials=[]
var finishes=[]
var head=-1
var neck_bone=-1
var breast := -1
var chest_rest := Basis.IDENTITY

func fit(subject: Node3D, profile: Dictionary) -> void:
	current = profile
	process_priority = 90
	for item:MeshInstance3D in subject.find_children("*","MeshInstance3D",true,false):
		item.lod_bias=4.
		if current.face=="bird":
			var feathers=ShaderMaterial.new()
			feathers.shader=load("res://mithila/space/company/plumage.gdshader")
			feathers.set_shader_parameter("raptor",true)
			for i in item.mesh.get_surface_count():
				if item.mesh.surface_get_format(i)&Mesh.ARRAY_FORMAT_COLOR:
					item.set_surface_override_material(i,feathers)
		for surface_id in item.mesh.get_surface_count():
			var mat=item.mesh.surface_get_material(surface_id)
			if mat is StandardMaterial3D and (current.face!="bird" or not (item.mesh.surface_get_format(surface_id)&Mesh.ARRAY_FORMAT_COLOR)):
				var label=mat.resource_name
				if current.name in ["Shabari","TrijataLanka"] and item.name=="Performer" and label in ["Bhagalpur silk","Woven seam","Antique thread","Jamawar"]:
					var shawl:=ShaderMaterial.new()
					shawl.shader=preload("res://mithila/space/company/zari.gdshader")
					var base:=Color("b77037") if current.name=="Shabari" else Color("6b476c")
					shawl.set_shader_parameter("shawl",true)
					shawl.set_shader_parameter("colour",base if label in ["Bhagalpur silk","Jamawar"] else Color("daac63"))
					shawl.set_shader_parameter("lining",base.darkened(.22))
					shawl.set_shader_parameter("richness",.37)
					shawl.set_shader_parameter("cut",2)
					item.set_surface_override_material(surface_id,shawl)
					continue
				if label=="Skin" and current.sex=="F" and current.kind=="person":
					var resources=Atlas.files("sita","janaka")
					neck_skin=Theater.skin(mat,load(resources[5]),load(Atlas.SKIN_DETAIL),"janaka")
					neck_skin.set_shader_parameter("neck_tone",Vector3(.671,.423,.273))
					neck_skin.set_shader_parameter("hands",load(Atlas.HANDS))
					neck_skin.set_shader_parameter("paint_hands",true)
					if current.name in ["Dipika","Swayamprabha"]:neck_skin.set_shader_parameter("lamp_strength",.34)
					neck_skin.set_shader_parameter("complexion",Vector3(.958,.904,.884))
					neck_skin.set_shader_parameter("rose",.81)
					var tint_strength=lerpf(.764,1.06,clampf((float(current.shade)-.55)/.58,0.,1.))
					var cast_hue=float(int(current.var)%17)/16.-.46
					neck_skin.set_shader_parameter("court_colour",tint_strength*(Vector3(.91,.872,.842)+Vector3(.059,.12,.137)*cast_hue))
					neck_skin.set_shader_parameter("simple_neckline",true)
					neck_skin.set_shader_parameter("night_arms",1. if current.name=="Tataka" else (.46 if current.name=="Lankini" else 0.))
					neck_skin.set_shader_parameter("fitted_necklace",true)
					item.set_surface_override_material(surface_id,neck_skin)
					finishes.append(neck_skin)
					continue
				if label.begins_with("Court study "):
					face=item
					var resources=Atlas.files("sita","janaka")
					portrait=Theater.face(mat,load(resources[4]),load(Atlas.SKIN_DETAIL))
					portrait.set_shader_parameter("videha",true)
					portrait.set_shader_parameter("princess",true)
					portrait.set_shader_parameter("sculpted",false)
					portrait.set_shader_parameter("portrait_skin",preload("res://mithila/space/art/videha-palette.jpg"))
					portrait.set_shader_parameter("corneal_centre",Vector3(.03065,.095,.08523))
					portrait.set_shader_parameter("eye_radius_scale",.968)
					portrait.set_shader_parameter("neck_tone",Vector3(.671,.423,.273))
					portrait.set_shader_parameter("fine_nacre",true)
					portrait.set_shader_parameter("maturity",float(current.grey))
					portrait.set_shader_parameter("court_study",true)
					if current.name in ["Dipika","Swayamprabha"]:portrait.set_shader_parameter("lamp_strength",.34)
					portrait.set_shader_parameter("forest_spirit",2 if current.name=="Tataka" else (1 if current.name=="Lankini" else 0))
					portrait.set_shader_parameter("nuance",float(int(current.var)%17)/16.)
					portrait.set_shader_parameter("lineage_tone",float(current.shade))
					face.material_override=portrait
					finishes.append(portrait)
					continue
				if label=="Diya":
					var fire=ShaderMaterial.new()
					fire.shader=preload("res://mithila/space/company/pradipa.gdshader")
					item.set_surface_override_material(surface_id,fire)
					lamp=OmniLight3D.new()
					lamp.light_color=Color("ffad60")
					lamp.position=Vector3(.0,.183,.0)
					lamp.omni_range=.937
					lamp.light_energy=.177 if current.name in ["Bharadvaja","WeddingPriest"] else .263
					lamp.omni_attenuation=.83
					item.add_child(lamp)
					continue
				if label.begins_with("Radiance ") and str(item.name).begins_with("Candle"):
					if current.name=="Agni" and not lamp:
						lamp=OmniLight3D.new()
						lamp.light_color=Color("ff942f")
						lamp.position=Vector3(.0,.083,.0)
						lamp.omni_range=1.26
						lamp.light_energy=.61
						lamp.omni_attenuation=.73
						item.add_child(lamp)
					var tongue=ShaderMaterial.new()
					tongue.shader=load("res://mithila/space/company/agni.gdshader")
					tongue.set_shader_parameter("core",label.ends_with("sun"))
					item.set_surface_override_material(surface_id,tongue)
					continue
				if label.begins_with("Radiance "):
					var halo=ShaderMaterial.new()
					halo.shader=load("res://mithila/space/company/halo.gdshader")
					halo.set_shader_parameter("tint",mat.albedo_color)
					halo.set_shader_parameter("ember",label.ends_with("orange"))
					item.set_surface_override_material(surface_id,halo)
					continue
				if label.begins_with("Terror | "):
					var horror=ShaderMaterial.new()
					horror.shader=load("res://mithila/space/company/terror.gdshader")
					horror.set_shader_parameter("dye",mat.albedo_color)
					horror.set_shader_parameter("part",int(label.trim_prefix("Terror | ")))
					horror.set_shader_parameter("breed",["Surasa","Simhika","Kabandha"].find(current.name))
					item.set_surface_override_material(surface_id,horror)
					continue
				if label.begins_with("Naga | "):
					var naga=ShaderMaterial.new()
					naga.shader=load("res://mithila/space/company/naga.gdshader")
					naga.set_shader_parameter("dye",mat.albedo_color)
					naga.set_shader_parameter("part",["scales","throat","crown","jaw"].find(label.trim_prefix("Naga | ")))
					item.set_surface_override_material(surface_id,naga)
					continue
				if label.begins_with("Ashva | "):
					var courser=ShaderMaterial.new()
					courser.shader=load("res://mithila/space/company/ashva.gdshader")
					courser.set_shader_parameter("part",["mare","crest","pinna","fore","hind","hoof","shoe","switch"].find(label.trim_prefix("Ashva | ")))
					courser.set_shader_parameter("breed",["Ivory","Royal","Bronze"].find(current.gear))
					item.set_surface_override_material(surface_id,courser)
					continue
				if label.begins_with("Gaja | "):
					var finish=ShaderMaterial.new()
					finish.shader=load("res://mithila/space/company/gaja.gdshader")
					finish.set_shader_parameter("dye",mat.albedo_color)
					finish.set_shader_parameter("war",current.name=="WarElephant")
					var region=label.trim_prefix("Gaja | ")
					finish.set_shader_parameter("part",0 if region=="gaja" else 1 if region=="gaja_head" else 3 if region=="proboscis" else 4 if region in ["fan","fold","brow"] else 5 if region=="dhvaja" else 2)
					item.set_surface_override_material(surface_id,finish)
					continue
				if label.begins_with("Pasture |"):
					var coat=ShaderMaterial.new()
					coat.shader=load("res://mithila/space/company/pasture.gdshader")
					coat.set_shader_parameter("dye",mat.albedo_color)
					coat.set_shader_parameter("young",current.name=="Calf")
					coat.set_shader_parameter("part",["fur","muzzle","horn","hoof"].find(label.trim_prefix("Pasture | ")))
					item.set_surface_override_material(surface_id,coat)
					continue
				if current.kind=="deer" and (mat.albedo_texture or label.begins_with("Chital | ")):
					var island=["Coat","NeckFur","Face","Limbs","EarInner","Antler","Nose","Belly","Chital | coat","Chital | leg"].find(label)
					if island>=0:
						var pelt=ShaderMaterial.new()
						pelt.shader=load("res://mithila/space/company/chital.gdshader")
						pelt.set_shader_parameter("region",island)
						if mat.albedo_texture:pelt.set_shader_parameter("chart",mat.albedo_texture)
						pelt.set_shader_parameter("dye",mat.albedo_color)
						pelt.set_shader_parameter("golden",current.name=="Maricha")
						pelt.set_shader_parameter("buck",current.name=="Stag")
						pelt.set_shader_parameter("calf",current.name=="Fawn")
						item.set_surface_override_material(surface_id,pelt)
						continue
				if label in ["Avian undercoat","Tapered vanes"]:
					var barb=ShaderMaterial.new()
					barb.shader=load("res://mithila/space/company/plumage.gdshader")
					barb.set_shader_parameter("body",label=="Avian undercoat")
					barb.set_shader_parameter("iridescence",current.name in ["Kingfisher","Crow","CourtyardPigeon"])
					item.set_surface_override_material(surface_id,barb)
					continue
				if label=="Quarry slab":
					var slab=ShaderMaterial.new()
					slab.shader=load("res://mithila/space/company/granite.gdshader")
					slab.set_shader_parameter("dye",mat.albedo_color)
					item.set_surface_override_material(surface_id,slab)
					continue
				if label.begins_with("Sloth bear |"):
					var mantle=ShaderMaterial.new()
					mantle.shader=load("res://mithila/space/company/bear.gdshader")
					mantle.set_shader_parameter("dye",mat.albedo_color)
					mantle.set_shader_parameter("muzzle",label=="Sloth bear | mask")
					mantle.set_shader_parameter("fibre",bool(item.mesh.surface_get_format(surface_id)&Mesh.ARRAY_FORMAT_TEX_UV2))
					item.set_surface_override_material(surface_id,mantle)
					continue
				if label in ["Tawny tail","Tawny guard hair"]:
					var fur=ShaderMaterial.new()
					fur.shader=load("res://mithila/space/company/pelt.gdshader")
					fur.set_shader_parameter("dye",Color("804423") if current.name=="Hanuman" else Color(current.get("coat","603d2b")))
					fur.set_shader_parameter("silver",float(current.grey))
					fur.set_shader_parameter("locks",label=="Tawny guard hair")
					item.set_surface_override_material(surface_id,fur)
					continue
				var settings=["Lac ruby","River jade","Moon pearl","Sacred seed","Cabochons"]
				if current.name in ["Vali","Sugriva","Angada"]:
					settings.append_array(["Family stone","Belt | stone","Torque | stone","Crest | stone"])
				if current.name in ["Hanuman","Vali","Sugriva","Angada"] and label in settings:
					var stone=ShaderMaterial.new()
					stone.shader=load("res://mithila/space/company/kundan.gdshader")
					stone.set_shader_parameter("tint",mat.albedo_color)
					stone.set_shader_parameter("jewel",settings.find(label))
					item.set_surface_override_material(surface_id,stone)
					continue
				if current.name in FITTED_SKIN and (label.begins_with("Sage |") or label.begins_with("Twill |") or label in ["Worn rudraksha","Oiled hardwood","Carved hardwood","Saffron thread","Raw rice","Palm leaf","Palm grain"]):
					var natural=ShaderMaterial.new()
					natural.shader=load("res://mithila/space/company/handloom.gdshader")
					natural.set_shader_parameter("dye",mat.albedo_color)
					natural.set_shader_parameter("wood",label in ["Sage | worn seeds","Sage | prayer wood","Sage | prayer seeds","Sage | rudraksha","Worn rudraksha","Oiled hardwood","Carved hardwood"])
					natural.set_shader_parameter("metal",label in ["Sage | hammered brass","Sage | copper spacers","Sage | binding"])
					item.set_surface_override_material(surface_id,natural)
					continue
				if label.begins_with("Forge |") or label.begins_with("Axe |") or label in ["Sun facets","Antique gold","Raised gold","Burnished rims","Bright cut","Hammered gold","Antique thread","ChasedGold","Silk highlight","Temple gold","High gold","Dark gold"]:
					var forge=ShaderMaterial.new()
					forge.shader=load("res://mithila/space/company/forge.gdshader")
					forge.set_shader_parameter("tint",mat.albedo_color)
					forge.set_shader_parameter("antique",current.name=="Hanuman")
					forge.set_shader_parameter("gold",label in ["Forge | ribs","Forge | pale"] or (not label.begins_with("Forge |") and not label.begins_with("Axe |")))
					forge.set_shader_parameter("satin",label in ["Forge | silk","Forge | strap","Wrist hide","Woven seam"])
					forge.set_shader_parameter("bone",label=="Forge | bone")
					forge.set_shader_parameter("battle",label in ["Forge | plate","Forge | iron","Forge | black","Forge | strap"])
					forge.set_shader_parameter("wear",.72+float(int(current.var)%17)*.033)
					forge.set_shader_parameter("dark_scene",current.book in [7,9] or current.crest in ["iron","militia","storm","war","boar","thorn","tiger"])
					item.set_surface_override_material(surface_id,forge)
					continue
				if label in ["Watered steel","Court fuller","Court bevel"]:
					var blade=ShaderMaterial.new()
					blade.shader=load("res://mithila/space/company/steel.gdshader")
					blade.set_shader_parameter("facet",float(["Watered steel","Court fuller","Court bevel"].find(label)))
					item.set_surface_override_material(surface_id,blade)
					continue
				var cuts=["Choli","Drape","Choli","RoadIndigo","HouseholdMantle","RoadSaffron","CourtSilk","RoadJourneyBrocade"]
				var fabric_name=label.trim_prefix("Loom ")
				if current.kind=="ape" and label in ["CrimsonWrap","Maruti brocade","Party mantle"]:
					var weave=ShaderMaterial.new()
					weave.shader=load("res://mithila/space/company/zari.gdshader")
					weave.set_shader_parameter("colour",Color(current.skirt) if label!="Maruti brocade" else Color("b31d10"))
					weave.set_shader_parameter("lining",Color("ffaf32") if label=="CrimsonWrap" else Color("dd7c13"))
					weave.set_shader_parameter("richness",.83)
					weave.set_shader_parameter("cut",4 if label!="CrimsonWrap" else 5)
					weave.set_shader_parameter("variety",5.)
					item.set_surface_override_material(surface_id,weave)
					continue
				if (current.kind=="person" or current.name=="Tara") and fabric_name in cuts:
					var loom=ShaderMaterial.new()
					loom.shader=load("res://mithila/space/company/zari.gdshader")
					var skirt=fabric_name in ["RoadSaffron","Choli","RoadJourneyBrocade"]
					var c=Color(current.skirt if skirt else current.sash)
					var b=Color(current.sash if skirt else current.skirt)
					if fabric_name in ["HouseholdMantle","CourtSilk"]:
						c=Color(current.skirt).lerp(Color(current.sash),.21)
						b=Color(current.sash)
					loom.set_shader_parameter("colour",c)
					loom.set_shader_parameter("lining",b)
					loom.set_shader_parameter("cut",cuts.find(fabric_name))
					var royals=current.crest in ["lotus","regent","crescent","queen","moon","dawn","sun","halo","river","flame","prince","serpent","war","storm"] or current.get("lead","")!=""
					var plain=current.crest in ["field","ascetic","sage","ash","pilgrim","elder"]
					loom.set_shader_parameter("richness",.947 if royals else (.16 if plain else .56))
					loom.set_shader_parameter("variety",float(int(current.var)%11))
					loom.set_shader_parameter("dusk",current.book in [7,9] or current.name in ["Tataka","Khara","Dushana","Trishira","Shurpanakha"])
					item.set_surface_override_material(surface_id,loom)
					continue
				if label.begins_with("Signature locks") and (item.mesh.surface_get_format(surface_id)&Mesh.ARRAY_FORMAT_TEX_UV2):
					var hair=ShaderMaterial.new()
					hair.shader=load("res://mithila/space/company/lock.gdshader")
					hair.set_shader_parameter("silver",minf(.99,float(current.grey)*1.34) if current.name in ["Janaka","Dasharatha","Suparshva","Ocean","Brahma"] else float(current.grey))
					if current.kind=="horse" and current.gear=="Ivory":
						hair.set_shader_parameter("silver",.74)
					if current.name=="HermitageShield":hair.set_shader_parameter("silver",.67)
					if current.has("coat"):hair.set_shader_parameter("russet",Color(current.coat))
					hair.set_shader_parameter("earth",Vector3(mat.albedo_color.r,mat.albedo_color.g,mat.albedo_color.b))
					item.set_surface_override_material(surface_id,hair)
					continue
				var skin_type=-1
				if label=="Temples and beard":
					var groom=ShaderMaterial.new()
					groom.shader=load("res://mithila/space/company/beard.gdshader")
					groom.set_shader_parameter("silver",float(current.grey)*(.61 if current.name=="Kumbhakarna" else .955))
					item.set_surface_override_material(surface_id,groom)
					continue
				if label in ["Skin","Wind | skin"]:skin_type=0
				if label=="Nape":skin_type=3
				if label.begins_with("Expression"):skin_type=1
				if label.begins_with("Iris"):skin_type=2
				if skin_type>=0:
					var skin=ShaderMaterial.new()
					skin.shader=load("res://mithila/space/company/complexion.gdshader")
					skin.set_shader_parameter("surface_kind",skin_type)
					skin.set_shader_parameter("court_fit",current.name in FITTED_SKIN)
					skin.set_shader_parameter("age",float(current.grey))
					if current.name in ["Bharadvaja","WeddingPriest"]:skin.set_shader_parameter("flame_fill",.526)
					skin.set_shader_parameter("identity",float(int(current.var)%17)/16.)
					skin.set_shader_parameter("portrait",(current.face=="kaikeyi" or current.name=="Tara"))
					skin.set_shader_parameter("whiskers",current.face in ["janaka","dasharatha","vishvamitra"] or current.name in ["Sugriva"] or current.get("base","") in ["vishvamitra","janaka"])
					skin.set_shader_parameter("dark_beard",current.name in ["Kumbhakarna","Parashurama","Khara","Jambumali"])
					skin.set_shader_parameter("court_beard",current.name in ["Bharata","BharataRegent","Janaka","Dasharatha","Vibhishana","Suparshva","Guest02","Jambumali","Durjaya","EarlierPrince","Agni","Matali","Mainaka","Brahma","Ocean","Attendant02","Devantaka","Footman01","Footman03","Kalakarmuka","Khara","Mahakapala","Mahaparshva","Mahodara","MarichaHost","Prahasta","Pramathi","RakshasaCaptain","Rudhiraksha","Subahu","Warden","Yajnashatru"])
					var palm_chart=current.name in ["Hanuman","Vali","Sugriva","Angada","Tara"] and (item.mesh.surface_get_format(surface_id)&Mesh.ARRAY_FORMAT_TEX_UV2)!=0
					if skin_type==0 and (current.name in FITTED_SKIN or palm_chart):
						skin.set_shader_parameter("hand_atlas",load(Atlas.HANDS))
						skin.set_shader_parameter("detailed_hands",true)
					var delta=.037*sin(float(current.var))
					skin.set_shader_parameter("tint_shift",Vector3(1.+delta,1.-delta*.34,1.-delta*.89))
					if mat.albedo_texture:skin.set_shader_parameter("map",mat.albedo_texture)
					if mat.normal_texture:
						skin.set_shader_parameter("relief",mat.normal_texture)
						skin.set_shader_parameter("has_detail",true)
					var is_late=current.book>=7 or current.name in ["Tataka","Shurpanakha"]
					var tone=pow(float(current.shade),.455)
					var base=Color("b87652") if current.sex=="M" else Color("bf805f")
					if current.name in ["Vali","Angada","Sugriva"]:base=Color("ad603b")
					if current.has("complexion"):base=Color(current.complexion)
					if current.face in ["dasharatha","ravana","vishvamitra","janaka","ketu"]:base=Color("a76a47")
					skin.set_shader_parameter("skin_tint",Color(base.r*tone,base.g*tone,base.b*tone))
					skin.set_shader_parameter("tone",tone)
					skin.set_shader_parameter("height",.967 if current.kind=="elephant" else 1.)
					if current.kind=="elephant":skin.set_shader_parameter("seat",Vector3(.0,1.895,.701))
					skin.set_shader_parameter("feminine",current.sex=="F")
					skin.set_shader_parameter("vanara",current.face=="ape")
					skin.set_shader_parameter("maruti",current.name=="Hanuman")
					skin.set_shader_parameter("ridge",current.name in ["Kumbhakarna","Viradha","Warden","Watchman","Mahakapala","Yajnashatru","Pramathi","Mahamali","Footman03","Durjaya","Prahasta","Mahodara","Attendant02","Karaviraksha","RakshasaCaptain","Khara","Jambumali"])
					skin.set_shader_parameter("monster",2 if current.name=="Tataka" else (1 if current.name in ["Viradha","Kumbhakarna","Khara","Lankini","Subahu"] else 0))
					skin.set_shader_parameter("queen",current.name=="Kaikeyi")
					skin.set_shader_parameter("archer",current.face in ["rama","lakshmana"])
					skin.set_shader_parameter("dusk",is_late)
					skin.set_shader_parameter("danger",current.name in ["Ravana","Shurpanakha","Kumbhakarna","Tataka","Indrajit"])
					skin_materials.append(skin)
					item.set_surface_override_material(surface_id,skin)
				elif item.mesh.surface_get_format(surface_id)&Mesh.ARRAY_FORMAT_COLOR:
					mat.vertex_color_use_as_albedo=true
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	var rigs=subject.find_children("*","Skeleton3D",true,false)
	if not rigs.is_empty():
		rig=rigs.front()
		neck_bone=rig.find_bone("neck_01")
		if neck_bone>=0:
			breast=rig.get_bone_parent(neck_bone)
			if breast>=0:chest_rest=rig.get_bone_global_rest(breast).basis
	if rig:head=rig.find_bone("Head")
	if not rig or neck_bone<0:
		set_process(false)

func _process(_dt:float) -> void:
	var t=Time.get_ticks_msec() * 0.001
	if not is_visible_in_tree():return
	if lamp and current.name=="Agni":lamp.light_energy=.68+.073*sin(14.5*t)+.069*cos(21.75*t)
	if rig and neck_bone>=0:
		if portrait:
			rig.force_update_all_bone_transforms()
			var inv=(rig.get_bone_global_pose(head)*Transform3D(rig.get_bone_global_rest(head).basis.inverse(),Vector3.ZERO)).affine_inverse()
			var shifted=Transform3D(Basis.IDENTITY,rig.get_bone_global_rest(head).origin)
			var chest=rig.find_bone("spine_03")
			var model_head=inv*rig.global_transform.affine_inverse()
			if neck_skin:
				neck_skin.set_shader_parameter("track_rest",true)
				neck_skin.set_shader_parameter("mandible",model_head)
				neck_skin.set_shader_parameter("jaw_rest",model_head)
				portrait.set_shader_parameter("jaw_rest",model_head)
				portrait.set_shader_parameter("throat_frame",model_head)
				neck_skin.set_shader_parameter("throat_frame",model_head)
				neck_skin.set_shader_parameter("neck_definition",false)
			if lamp:
				portrait.set_shader_parameter("diya_point",lamp.global_position)
				if neck_skin:neck_skin.set_shader_parameter("diya_point",lamp.global_position)
			portrait.set_shader_parameter("mandible",model_head)
			portrait.set_shader_parameter("close_lid",face.get_blend_shape_value(0))
			portrait.set_shader_parameter("track_rest",true)
			portrait.set_shader_parameter("throat_pose",inv*rig.get_bone_global_pose(neck_bone)*rig.get_bone_global_rest(neck_bone).affine_inverse()*shifted)
			portrait.set_shader_parameter("chest_pose",inv*rig.get_bone_global_pose(chest)*rig.get_bone_global_rest(chest).affine_inverse()*shifted)
		if skin_materials.is_empty():return
		var chest_basis:=rig.global_basis
		if breast>=0:
			chest_basis*=rig.get_bone_global_pose(breast).basis*chest_rest.inverse()
		if absf(chest_basis.determinant())<.000001:return
		var local:=Transform3D(chest_basis,at(neck_bone)).affine_inverse()
		local.origin+=Vector3(.0,1.565,-.015)
		for sm in skin_materials:
			sm.set_shader_parameter("to_chest",local)
			if lamp:sm.set_shader_parameter("lamp_centre",lamp.global_position)
func at(bone):
	if rig and bone>=0:return rig.global_transform*rig.get_bone_global_pose(bone).origin
	return global_position
