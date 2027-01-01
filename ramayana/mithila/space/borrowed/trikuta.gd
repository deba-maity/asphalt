extends RefCounted

# Both characters describe the same hillside at different distances.
const LOOKOUT:=Vector3(.0,9.,13.)
const SCOUT:=Vector3(.0,11.492,4.34)
const PEAKS:=[Vector3(-14.,4.2,28.),Vector3(12.1,9.6,39.),Vector3(3.3,4.9,39.7)]
const SIGNS:=[Vector3(-7.3,12.,38.),Vector3(5.2,13.,41.),Vector3(.6,8.,35.)]
const TOUCHDOWN:=Vector3(.0,2.271,-9.297)
const FINAL_Z:=17.68
const FLARE=preload("res://mithila/space/scenery/landing_flare.gdshader")

# Leave the first stretch of the flight open. The final approach moves at
# almost the same speed as the passing route cells. Even when looking just
# above the surf, every opening stays in front of the planting beds.
static func approach(movement:float) -> float:
	var t:=clampf(movement,.0,1.)
	return lerpf(-13.32,FINAL_Z,.375*t+.625*pow(t,7.))

static func landing(sea,scenery) -> void:
	var peak:Node3D=sea.peak
	var at:=Vector3(.0,.0,FINAL_Z-TOUCHDOWN.z)
	var ink:ShaderMaterial=peak.get_node("HarbourWatch").material_override.duplicate()
	ink.set_shader_parameter("arrival",true)
	for id:String in ["LandingKnoll","LandingPalm","LandingFire","HerbPlinth"]:
		var part:MeshInstance3D=scenery.prop(peak,id,at)
		if id in ["LandingKnoll","LandingPalm"]:
			part.material_override=sea.islands
			part.extra_cull_margin=.211
		else:part.material_override=ink
	var glow:=ShaderMaterial.new()
	glow.shader=FLARE
	glow.set_shader_parameter("turbulence",sea.water.get_shader_parameter("foam_map"))
	var halo:MeshInstance3D=scenery.prop(peak,"LandingFlare",at)
	halo.material_override=glow
	halo.extra_cull_margin=2.4
	sea.water.set_shader_parameter("landing_z",at.z)

static func arrival(sea,movement:float) -> void:
	sea.peak.position.z=approach(movement)
	sea.harbour_wash()

# Cliffs stay at sea level. The portico, its two watches and the planting
# beds rise with the gate when Nala's last step reaches the sill.
static func mount(peak:Node3D,scenery,ink:ShaderMaterial,stone:ShaderMaterial,threshold:float) -> void:
	var height:=Vector3.UP*threshold
	for id:String in ["RampartReef","WesternHead","EasternHead","Trikuta","HangingWood","LeaningBranches","TerraceGarden"]:
		var at:=height if id=="LeaningBranches" else Vector3.ZERO
		var coast:MeshInstance3D=scenery.prop(peak,id,at)
		coast.material_override=stone
		coast.extra_cull_margin=.211
	for side:float in [-1.,1.]:
		var stack:MeshInstance3D=scenery.prop(peak,"SeaStacks",Vector3(25.7*side,.0,31.7),side*.715,1.17)
		stack.material_override=stone
		stack.extra_cull_margin=.211
	for id:String in ["HarbourWatch","Hilltown","ThreeSpikes","FlowerTerrace"]:
		scenery.prop(peak,id,height if id=="HarbourWatch" else Vector3.ZERO).material_override=ink
