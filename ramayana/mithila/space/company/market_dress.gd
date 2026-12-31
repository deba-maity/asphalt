extends RefCounted

# One pairing for each lot of thread. The far meshes take the same pairs
# from Festival. The cut, print, complexion and hair vary independently.
const CITY_DYES := ["b46731","c74921","8b203b","256c7d","0e635d","ab502a","743451","da9c34",
	"dd751f","d9a778","3b6447","edd19b","994030","1b4a78","af2037"]
const PAIRS := [3,4,9,12,8,13,11,10,11,6,7,2,3,1,4]
const Walker = preload("res://mithila/space/promise/bystander.gd")
const Extra = preload("res://mithila/space/company/extra.gd")
const Weave = preload("res://mithila/space/company/market_loom.gdshader")
const Complexion = preload("res://mithila/space/company/complexion.gdshader")
const Hair = preload("res://mithila/space/company/lock.gdshader")
const Beard = preload("res://mithila/space/company/beard.gdshader")
const Hands = preload("res://mithila/space/company/handloom.gdshader")
const Vessel = preload("res://mithila/space/company/market_vessel.gdshader")
const INLAY := ["Bell metal","Cuprite","Rosewood","Leaves"]
const Cut = { "Choli":0, "Drape":1, "RoadSaffron":2, "RoadIndigo":3, "HouseholdMantle":4,
	"RoadJourneyBrocade":4, "Twill | wrapped cotton":5, "Handwoven cotton":5, "Twill | underfold":6,
	"Fold shadow":6, "Twill | edging":7, "Bhagalpur silk":8, "WovenBorder":9, "Jewellery":10 }
# Neutral proportions of the seven occupations, from potter to flower seller.
# The four offsets control jaw, bridge, face length and brow in head space.
const FORMS := [
	Vector4(.49,.22,-.11,-.32), Vector4(.11,-.11,.4,.36), Vector4(.52,-.06,-.24,.2),
	Vector4(.16,-.16,-.19,.29), Vector4(.35,.39,.12,-.03), Vector4(-.3,.46,.35,.01),
	Vector4(-.29,.14,.44,.07)]
const GEMS := ["127668","8b1c30","2c4e6a","be6125"]
var trims := preload("res://mithila/space/company/market_trims.gd").new()

func fit(extra: Extra, person: Walker, palette: Array) -> Vector3:
	var seed := person.dye.a
	var trade := person.trade
	var lot := roundi(person.dye.r * (palette.size()-1))
	var silk := Color(palette[lot])
	var edge := Color(palette[PAIRS[lot]])
	var print_id := int(fposmod(seed*6.24+.82,1.)*4.)
	var face: Vector4 = FORMS[trade] + Vector4(
		fposmod(seed*11.71+.039,1.)-.5, fposmod(seed*19.347+.49,1.)-.5,
		fposmod(seed*7.191+.813,1.)-.5, fposmod(seed*14.357+.71,1.)-.5) * 1.32
	var finish = extra.model.get_node("Costume")
	var grey := clampf(float(finish.current.grey) + (fposmod(seed*3.971+.397*trade,1.)-.37)*.47, .01, .97)
	var warmth := fposmod(seed*13.719+.316,1.)
	var tone := fposmod(seed*6.134,1.)
	var key: String = finish.current.name
	var style := fposmod(seed*14.357+.71,1.)-.5
	var open_braid := key in ["Guest07","GarlandMaker"]
	# Cloth for the priests stays in the saffron, brick and cotton range.
	if trade == 5:
		silk = Color(["bf5329","db7724","a44521","ba672c"][print_id])
		edge = Color(["e0b270","ead4a7","d69645","e6b969"][print_id])
	if trade == 4:
		silk = Color(finish.current.sash).lerp(silk,.23)
		edge = Color(finish.current.skirt).lerp(edge,.12)
	var brown := Vector3(.893,.835,.81).lerp(Vector3(1.16,1.145,1.112),tone)
	brown *= Vector3(1.04,1.+.052*(warmth-.5),1.+.128*(warmth-.5))
	if finish.portrait:
		var shade := clampf(float(finish.current.shade)+.4*(tone-.41)+.041,.55,1.13)
		finish.portrait.set_shader_parameter("resident",seed)
		finish.portrait.set_shader_parameter("resident_form",face)
		finish.portrait.set_shader_parameter("maturity",grey)
		finish.portrait.set_shader_parameter("nuance",warmth)
		finish.portrait.set_shader_parameter("lineage_tone",shade)
		var tint := lerpf(.764,1.06,(shade-.55)/.58)
		var collar := Vector3(.91,.872,.842)+Vector3(.059,.12,.137)*(warmth-.46)
		finish.neck_skin.set_shader_parameter("court_colour",collar*tint)
	var materials: Array[Material] = extra.model.get_meta("palette")
	for mat in materials:
		if not mat is ShaderMaterial: continue
		match mat.shader:
			Complexion:
				mat.set_shader_parameter("resident",seed)
				mat.set_shader_parameter("resident_form",face)
				mat.set_shader_parameter("age",grey)
				mat.set_shader_parameter("identity",warmth*.64)
				var tint: Color = mat.get_shader_parameter("skin_tint")
				mat.set_shader_parameter("skin_tint",Color(tint.r*brown.x,tint.g*brown.y,tint.b*brown.z))
				mat.set_shader_parameter("tint_shift",brown)
			Hair, Beard:
				mat.set_shader_parameter("silver",grey)
				if mat.shader == Hair:
					mat.set_shader_parameter("russet",Color("462016").lerp(Color("140d0e"),warmth))
					# Leave the crown of a veiled hairstyle inside its fitted hood.
					var shape := 1. if open_braid else (3. if trade in [2,5] else 2.)
					mat.set_shader_parameter("market_style",Vector2(2.*style,shape))
	var gem := Color(GEMS[print_id])
	var fitted := {}
	for item: MeshInstance3D in extra.model.find_children("*","MeshInstance3D",true,false):
		if item.name.begins_with("Mala |"): continue
		# Stretch a tied cloth from its lower band, never from the chin.
		if item.name == &"Tied folds and knot" and trade in [1,2]:
			item.scale=Vector3(1.018+.107*style,1.07-.29*style,1.019+.073*style)
			item.position.y+=.106*(1.-item.scale.y)
			item.rotation.z=.167*style
		elif item.name == &"Ear pendants":
			item.scale.y=1.+.36*style
			item.position.y+=.044*(1.-item.scale.y)
		elif item.name == &"Head ornaments" and open_braid:
			materials.append(trims.comb(item,int(fposmod(seed*11.84+.16,1.)*3.),grey))
			item.scale=Vector3(1.+.39*style,.93+.45*style,1.)
			item.position.y+=.119*(1.-item.scale.y)
		elif item.name == &"Groomed strands" and trade==5:
			item.scale.y=1.04+.23*style
			item.position.y+=.044*(1.-item.scale.y)
		for i in item.mesh.get_surface_count():
			var source := item.mesh.surface_get_material(i) as StandardMaterial3D
			if not source: continue
			var label := source.resource_name.trim_prefix("Loom ")
			if label in Cut:
				if not fitted.has(label):
					var textile := ShaderMaterial.new()
					textile.shader=Weave
					textile.set_shader_parameter("cut",Cut[label])
					textile.set_shader_parameter("dye",silk)
					textile.set_shader_parameter("border",edge)
					textile.set_shader_parameter("pattern",print_id)
					textile.set_shader_parameter("pilgrim",trade==5)
					textile.set_shader_parameter("bearer",key=="WaterBearer")
					fitted[label]=textile
					materials.append(textile)
				item.set_surface_override_material(i,fitted[label])
			elif label in ["Sage | woven border","Sage | dyed linen"]:
				var linen := item.get_surface_override_material(i) as ShaderMaterial
				if linen and linen.shader==Hands:
					var dye := Color("d09b58") if label=="Sage | woven border" else edge.darkened(.19)
					linen.set_shader_parameter("dye",dye)
			elif label in INLAY and item.name in [&"Kalash",&"Offering",&"Lotus"]:
				var metal := ShaderMaterial.new()
				metal.shader=Vessel
				metal.set_shader_parameter("part",INLAY.find(label))
				metal.set_shader_parameter("jar",item.name==&"Kalash")
				item.set_surface_override_material(i,metal)
				materials.append(metal)
			elif label in ["Cabochons","Lac","Cut stones","Fresh buds","Jamawar","Lac crimson"]:
				var stone := source.duplicate() as StandardMaterial3D
				stone.albedo_color=gem if label!="Jamawar" else edge
				stone.roughness=.26
				item.set_surface_override_material(i,stone)
				materials.append(stone)
		if item.name==&"Performer" and fitted.has("Choli"):
			var cuff := fitted["Choli"].duplicate() as ShaderMaterial
			cuff.set_shader_parameter("cut",11)
			trims.sleeves(item,extra.rig,cuff)
			materials.append(cuff)
	# Fit all pieces and the held item together, preserving the height and
	# contact plane of the original guest. The walking path is unchanged.
	var stock := fposmod(seed*8.129,1.)-.5
	var breadth := lerpf(1.,person.height/person.width,.48)
	return Vector3(breadth+.111*stock,1.,1.)
