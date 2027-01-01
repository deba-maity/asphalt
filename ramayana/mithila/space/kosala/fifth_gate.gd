extends RefCounted

# Erect the entry and both pairs of roadside rest houses over the original
# tower avenue. The herd follows the unmodified meadow lane to the west.
static func build(site,district) -> void:
	var stage:Node3D=district.root
	var halls:=[]
	var florals:Array=district.batches.get("Flowers",[])
	if not florals.is_empty():
		var gate:Transform3D=florals.front()
		site.prop(stage,"FifthGate",gate.origin)
		district.batches.erase("Flowers")
	for foundation:Transform3D in district.batches.get("Dome",[]):
		var p:=foundation.origin
		halls.append(Vector4(p.x,p.z,PI+.046*sin(p.x*.316),1.))
	if not halls.is_empty():
		district.batches.erase("Dome")
		site.on_ground(stage,"WaterHouse",halls)
	for tag in ["Grass","Verge","Bed"]:
		if not district.batches.has(tag):continue
		var keep:=[]
		for t:Transform3D in district.batches[tag]:
			var p:=t.origin
			if absf(p.x)<4.04 and absf(p.z-69.)<4.94:continue
			var planted:=true
			for row:Vector4 in halls:
				if maxf(absf(p.x-row.x),absf(p.z-row.y))<3.284:
					planted=false
					break
			if planted:keep.append(t)
		if keep.is_empty():district.batches.erase(tag)
		else:district.batches[tag]=keep
