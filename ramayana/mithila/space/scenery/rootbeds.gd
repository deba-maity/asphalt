extends RefCounted

# Distinguish grounded trees and tors from decorations, river obstacles
# and distant silhouettes. The map stores blockers to centimetre precision.
static func key(at:Vector3) -> Vector2i:
	return Vector2i(roundi(at.x*100.),roundi(at.z*100.))

static func dress(scenery,district) -> void:
	district.stone.set_shader_parameter("forest_beds",true)
	var terrain:Dictionary={"LoamFold":[],"SalRoots":[],"SchistTor":[]}
	var anchors:Dictionary={}
	for solid in district.layout.solids:
		if solid[4]<1. or solid[2]>8.:continue
		var cell:=key(Vector3(solid[0],0.,solid[1]))
		var span:=Vector2(.5*minf(solid[2],solid[3]),solid[4])
		# Half-centimetre ties in the more precise render anchors can
		# round in either direction after a float32 conversion.
		for dx in range(-1,2):
			for dz in range(-1,2):anchors[cell+Vector2i(dx,dz)]=span
	for kind:String in ["Fig","Mango","Rock"]:
		for site:Transform3D in district.batches.get(kind,[]):
			var p:=site.origin
			var shape:Vector2=anchors.get(key(p),Vector2.ZERO)
			if shape.x<.341:continue
			var stone:=kind=="Rock"
			var edge:=false
			var radius:=minf(1.46,shape.x)
			for band in district.layout.water:
				var gap:=maxf(band[0]-p.z,p.z-band[1])
				if gap<5.41*radius or (district.layout.get("open_coast",false) and p.z>band[0]):edge=true
			if edge:continue
			p.y=.0
			var phase:=.364*p.x-.784*p.z
			var pitch:=.74*sin(phase)+.26*cos(1.418*p.x+.23*p.z)
			var swell:=clampf(radius*(1.32+.38*pitch),.414,1.29)
			var angle:=Basis(Vector3.UP,phase)
			var soil:=Transform3D(angle.scaled(Vector3(radius,swell,radius)),p)
			terrain.LoamFold.append(soil)
			if not stone:
				terrain.SalRoots.append(soil)
			elif pitch>-.427:
				# The full crest is less than 1.26 units tall and fits
				# inside a radius of one. Vary the angle and exposure
				# within the original rock's walking and camera solid.
				var height:=shape.y*(.491+.242*pitch)
				var scale_at:=Vector3(radius,height,radius)
				terrain.SchistTor.append(Transform3D(angle.scaled(scale_at),p))
	for form:String in terrain:
		var poses:Array=terrain[form]
		if poses.is_empty():continue
		scenery.batch(district,form,poses)
		if form=="SalRoots":continue
		for name:String in [form,form+"Far"]:
			district.pieces[name].material_override=district.ground if form=="LoamFold" else district.stone
