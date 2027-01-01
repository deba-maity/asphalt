extends RefCounted

# The riverbend and Guha's old vigil are unchanged. The raised timber
# court on the inland side is visible over the route to the camp. Keep
# these additions on the landing stage so the flight releases them all.
const RIVER:=Vector3(-35.,.0,56.)
const FERRY:=[Vector3(-23.,.0,31.),Vector3(-33.,.0,36.),Vector3(-23.,.0,51.),RIVER]
const COURT:=Vector3(-36.264,.0,50.349)
const SKIDS:=Vector3(-28.648,.0,30.682)
const CAMP:=Vector3(-20.46,.0,47.7)
const CLEATS:=[
	Vector4(-24.728,29.232,.0,.916),Vector4(-21.341,29.409,1.548,.728),
	Vector4(-29.672,29.417,-.72,.794),Vector4(-31.814,31.62,.067,1.04),
	Vector4(-38.974,34.081,1.031,.893),Vector4(-14.289,30.178,-.18,.82)]
const GOODS:=[
	Vector4(-19.408,30.829,-.311,.938),Vector4(-26.043,30.177,1.214,.834),
	Vector4(-37.376,34.562,-.328,1.217),Vector4(-22.331,46.043,-.749,.846),
	Vector4(-33.881,52.782,-.64,.911),Vector4(-38.571,52.717,.19,1.171),
	Vector4(-38.967,56.013,.391,.961)]
const NETS:=[
	Vector4(-22.944,37.784,-.173,.938),Vector4(-29.87,60.346,-2.707,1.037),
	Vector4(-15.143,52.741,-1.203,.874)]
const SHOPS:=[
	Vector4(-39.939,57.116,1.471,1.029),Vector4(-24.729,57.744,-2.567,.819),
	Vector4(-35.177,41.526,.057,.957)]

# Storey heights inform the over-the-shoulder camera's fallback.
static func reserve(layout:Dictionary) -> void:
	layout.solids.append_array([
		[COURT.x,COURT.z,6.196,3.724,4.913],[COURT.x,COURT.z+2.268,2.417,.974,.617],
		[SKIDS.x,SKIDS.z,4.542,1.528,1.014],[CAMP.x+.04,CAMP.z+1.31,1.421,1.426,.263]])
	for entry:Array in [[CLEATS,Vector3(.841,1.367,.837)],[GOODS,Vector3(1.023,.683,1.043)],
			[NETS,Vector3(4.202,2.731,1.135)],[SHOPS,Vector3(3.413,2.91,1.613)]]:
		var extent:Vector3=entry[1]
		for p:Vector4 in entry[0]:
			var box:=Basis(Vector3.UP,p.z)
			var span:Vector3=(box.x.abs()*extent.x+box.z.abs()*extent.z)*p.w
			layout.solids.append([p.x,p.y,span.x,span.z,extent.y*p.w])

static func build(kit,stage:Node3D) -> void:
	for part:String in ["GuhaHall","GuhaEaves","GuhaIndigo"]:
		kit.prop(stage,part,COURT)
	kit.prop(stage,"BoatRack",SKIDS)
	kit.prop(stage,"RiverSkiff",SKIDS+Vector3.UP*.558,.0,.701)
	kit.prop(stage,"CharRing",CAMP+Vector3(.04,.0,1.31))
	kit.on_ground(stage,"KushaBed",[
		Vector4(CAMP.x-.653,CAMP.z-1.317,.131,.978),
		Vector4(CAMP.x+.686,CAMP.z-1.418,-.065,.837)])
	kit.on_ground(stage,"ReedCleat",CLEATS)
	kit.on_ground(stage,"FerryGoods",GOODS)
	kit.on_ground(stage,"RiverNet",NETS)
	kit.on_ground(stage,"PaddleShop",SHOPS)
	kit.on_ground(stage,"GrainBed",[
		Vector4(-39.193,53.471,.873,.951),Vector4(-33.073,52.508,-.647,.831),
		Vector4(-38.014,55.792,-1.107,.638),Vector4(-31.497,51.761,.254,.792),
		Vector4(-18.873,48.917,-.791,.681),Vector4(-19.894,44.913,.246,1.066),
		Vector4(-24.993,37.853,-.077,.681),Vector4(-26.992,58.816,.327,.927)])
