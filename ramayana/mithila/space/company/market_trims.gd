extends RefCounted

# The reduced sari loses most of the edges between the shoulder and elbow.
# Give the border its own weight rings, shared by the six women's outfits.
const COURSE := [
	# Along the arm, radius, fraction of elbow influence.
	Vector3(.282,.040,.0), Vector3(.307,.051,.0), Vector3(.319,.054,.001),
	Vector3(.325,.056,.002), Vector3(.331,.054,.003), Vector3(.353,.054,.025),
	Vector3(.368,.055,.079), Vector3(.384,.057,.183), Vector3(.39,.058,.25),
	Vector3(.396,.056,.30), Vector3(.397,.040,.31)]
const SIDES := 20
var cuffs := {}
var posies := {}

func sleeves(item: MeshInstance3D, rig: Skeleton3D, cloth: ShaderMaterial) -> void:
	var binds := PackedInt32Array()
	for bone in ["upperarm_l","Bend_lowerarm_l","upperarm_r","Bend_lowerarm_r"]:
		var id := rig.find_bone(bone)
		if id<0: return
		for i in item.skin.get_bind_count():
			if item.skin.get_bind_bone(i)==id:
				binds.append(i)
				break
	if binds.size()!=4: return
	if not cuffs.has(binds): cuffs[binds]=weave(binds)
	var trim := MeshInstance3D.new()
	trim.name="Woven sleeve bands"
	trim.mesh=cuffs[binds]
	trim.skin=item.skin
	trim.skeleton=item.skeleton
	trim.layers=item.layers
	trim.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trim.material_override=cloth
	item.get_parent().add_child(trim)

func weave(binds: PackedInt32Array) -> ArrayMesh:
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in 2:
		var sign_x := 1. if side==0 else -1.
		var weights := PackedInt32Array([binds[side*2],binds[side*2+1],0,0])
		for row in COURSE.size():
			var band: Vector3 = COURSE[row]
			var center := Vector3(sign_x*band.x,1.46,-.014)
			for j in SIDES+1:
				var u := float(j)/SIDES
				var n := Vector3(.0,sin(TAU*u),cos(TAU*u))
				strip.set_normal(n)
				strip.set_uv(Vector2(u,(band.x-.282)/.115))
				strip.set_bones(weights)
				strip.set_weights(PackedFloat32Array([1.-band.z,band.z,.0,.0]))
				strip.add_vertex(center+n*band.y)
				if j==0 or row==0: continue
				var end := (side*COURSE.size()+row)*(SIDES+1)+j
				var prev := end-SIDES-1
				for index in [prev-1,prev,end,end,end-1,prev-1]: strip.add_index(index)
	return strip.commit()

# The comb, loose hair and flowers all move with the existing head socket.
# Three arrangements, one shared surface each. Coordinates are millimetres.
const Hairpin = preload("res://mithila/space/company/market_comb.gdshader")
const HAIR := Color("241310")
const CREAM := Color("ffefbf")
const GOLD := Color("edaa40")
const LEAF := Color("3d6128")
const CORAL := Color("c52b20")
var tool: SurfaceTool
var vertices := 0

func comb(item: MeshInstance3D, style: int, silver: float) -> ShaderMaterial:
	if not posies.has(style): posies[style]=arrangement(style)
	var sprig := MeshInstance3D.new()
	sprig.mesh=posies[style]
	sprig.name="Flowers and comb"
	sprig.layers=item.layers
	sprig.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var detail:=ShaderMaterial.new()
	detail.shader=Hairpin
	detail.set_shader_parameter("silver",silver)
	sprig.material_override=detail
	item.get_parent().add_child(sprig)
	return detail

func ring(at: Vector3, along: Vector3, across: Vector3, segments: int, colour: Color) -> void:
	for i in segments:
		var u := TAU*i/segments
		var offset := along*cos(u)+across*sin(u)
		tool.set_color(colour)
		tool.set_normal(offset.normalized())
		tool.add_vertex((at+offset)*.001)
		vertices+=1

func connect_rings(start: int, segments: int) -> void:
	for i in segments:
		var a := start+i
		var b := start+(i+1)%segments
		for index in [a,b,b+segments,b+segments,a+segments,a]: tool.add_index(index)

func bud(at: Vector3, radius: float, colour: Color) -> void:
	var start := vertices
	for row in 4:
		var u := (float(row)/3.-.5)*PI
		var r := radius*maxf(.037,cos(u))
		ring(at+Vector3.UP*radius*sin(u),Vector3.RIGHT*r,Vector3.BACK*r,6,colour)
		if row>0:connect_rings(start+6*(row-1),6)

func strand(a: Vector3, b: Vector3, c: Vector3, d: Vector3, width: float, colour: Color, segments: int) -> void:
	var start := vertices
	for i in segments+1:
		var t := float(i)/segments
		var at := a.bezier_interpolate(b,c,d,t)
		var tangent := a.bezier_derivative(b,c,d,t).normalized()
		var side := tangent.cross(Vector3.RIGHT).normalized()
		var r := width*(1.-.92*t*t)
		ring(at,side*r,side.cross(tangent)*r,4,colour)
		if i>0:connect_rings(start+4*(i-1),4)

func arrangement(style: int) -> ArrayMesh:
	tool=SurfaceTool.new()
	vertices=0
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.,1.]:
		var curl := 12. if style==0 else (23. if style==1 else .0)
		for i in 3:
			var offset := Vector3(side*i*1.4,i*1.37,-i*2.)
			strand(Vector3(57.*side,139.,66.)+offset,Vector3(94.*side,108.,82.)+offset,
				Vector3(47.*side,63.,47.)+offset,Vector3((69.+i)*side,51.-curl,58.-i*1.6),2.4-.61*i,HAIR,11)
		# Jasmine at the ear, a spray of marigolds, or a rose set off-centre.
		if style==2 and side>0.: continue
		var at := Vector3(86.*side,104.,2.)
		var axis := Vector3(.89*side,.0,.45)
		var across := Vector3(-.45*side,.0,.89)
		var flower := CORAL if style==2 else (GOLD if style==1 else CREAM)
		for i in 4:
			var t := TAU*i/4.+.47
			var ray := across*cos(t)+Vector3.UP*sin(t)
			strand(at-axis*5.,at+ray*6.,at+ray*16.+axis*6.,at+ray*25.,4.,LEAF,3)
		for i in 7:
			var t := TAU*i/7.
			var ray := across*cos(t)+Vector3.UP*sin(t)
			bud(at+ray*10.+axis*3.,6.2 if style==2 else 5.6,flower)
		bud(at+axis*7.,7.,GOLD if style!=1 else CORAL)
		for i in 6:
			var t := float(i)/5.
			bud(at+Vector3(2.*side,-21.-t*24.,-7.-sin(t*PI)*7.),4.2-.88*t,CREAM)
	var mesh := tool.commit()
	tool=null
	return mesh
