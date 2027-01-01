extends RefCounted
# Working landing and fishers' hamlet. The paddling routes are confined
# to |X| <= 48 and -24.26 <= Z <= 24.34. Keep moorings up on the shoal
# lip and the large lift nets beyond the western and eastern bends.

static func build(site,district) -> void:
	var stage:Node3D=district.root
	# Three low river homes replace the generic domes on the same three
	# solid foundations. Never introduce a new wall across the horse route.
	var homes:=[]
	for t:Transform3D in district.batches.get("Dome",[]):
		var x:=t.origin.x
		var angle:=3.119 if x< -42. else 2.781 if x> -22. else 2.106
		homes.append(Vector4(x,t.origin.z,angle,.916))
	district.batches.erase("Dome")
	if not homes.is_empty():
		site.on_ground(stage,"HamletStair",homes)
	for key:String in ["Grass","Verge","Bed"]:
		if not district.batches.has(key):continue
		var keep:=[]
		for pose:Transform3D in district.batches[key]:
			var clear:=true
			for house:Vector4 in homes:
				if Vector2(pose.origin.x,pose.origin.z).distance_squared_to(Vector2(house.x,house.y))<11.68:
					clear=false
					break
			if clear:keep.append(pose)
		if keep.is_empty():district.batches.erase(key)
		else:district.batches[key]=keep
	homes.append_array([Vector4(-56.751,-17.715,.21,1.213),Vector4(-63.33,-21.371,.543,.817),
			Vector4(58.771,21.744,3.64,1.073),Vector4(61.821,14.943,4.42,.911)])
	site.on_ground(stage,"ReedHouse",homes)
	site.on_ground(stage,"LiftNet",[
		Vector4(-55.614,-13.017,.087,1.191),Vector4(56.211,17.651,3.37,1.063),
		Vector4(-54.54,21.357,3.177,.973)])
	site.on_ground(stage,"RiverSkiff",[
		Vector4(-59.712,-10.696,1.271,1.001),Vector4(56.789,9.492,.286,.912),
		Vector4(-59.649,16.441,-.836,.838),Vector4(61.376,-12.547,1.29,.928)])
	site.on_ground(stage,"DryingCord",[
		Vector4(-32.366,28.716,3.154,1.06),Vector4(-7.631,28.729,3.139,.94),
		Vector4(-3.88,28.742,3.114,.822),Vector4(19.083,28.71,3.161,1.046),
		Vector4(-12.123,-28.721,.03,1.161),Vector4(-7.383,-28.695,-.013,.941),
		Vector4(7.411,-28.81,.017,.826)])
	site.on_ground(stage,"BasketSteps",[
		Vector4(-17.722,28.99,PI,.829),Vector4(-36.817,28.984,PI,.893),
		Vector4(-2.884,-28.94,.0,.841),Vector4(3.311,-28.95,.0,.783)])
	for group in stage.get_children():
		if group.name in [&"HamletStair",&"ReedHouse",&"LiftNet",&"RiverSkiff",&"DryingCord",&"BasketSteps"]:
			group.layers|=4
