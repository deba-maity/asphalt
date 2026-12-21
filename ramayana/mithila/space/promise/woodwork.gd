extends RefCounted
# Batch each rigid assembly into one surface, including the lashings.
const MARKS:=[Vector3(-1.63,1.34,70.5),Vector3(1.12,1.55,65.4),Vector3(2.89,1.18,69.94)]
const FAR_LINE:=Vector2(31,-23)
const PIVOT:=Vector3(31,3.59,-35)
const DROP:=Vector3(0,-2.21,.115)
const PIN:=Vector3(34.52,1.51,1.41)
const OAK:=Color("764226")
const DARK:=Color("45281c")
const ROPE:=Color("ca9651")
const GILT:=Color("f6bc4f")
const RED:=Color("b62915")
var surface:=SurfaceTool.new()
var joinery:=false
const COPPER:=Color("a36030")
const BRASS:=Color("deac59")
const IRON:=Color("443330")

func _init() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func beam(a: Vector3,b: Vector3,r: float,ink: Color,sides:=8,depth:=1.) -> void:
	var axis:=(b-a).normalized()
	var length:=(b-a).length()
	var metal:=ink==COPPER or ink==BRASS or ink==GILT or ink==IRON
	var u:=(Vector3.BACK if absf(axis.z)<.93 else Vector3.RIGHT).cross(axis).normalized()*r
	var v:=axis.cross(u)*depth
	for i in sides:
		var t:=TAU*i/sides
		var next:=TAU*(i+1)/sides
		var p:=u*cos(t)+v*sin(t)
		var q:=u*cos(next)+v*sin(next)
		surface.set_smooth_group(-1)
		surface.set_color(ink.darkened(.055*(i%3)))
		for pt in [a+p,b+p,a+q,a+q,b+p,b+q,a,a+p,a+q,b,b+q,b+p]:
			if joinery:
				# Follow the cut of every timber. The second coordinate pair
				# stores hardware reflectance and the distance to the nearest end.
				var along:=clampf((pt-a).dot(axis),0.,length)
				var across:float=t if pt==a+p or pt==b+p else next
				surface.set_uv(Vector2(across/TAU+fmod(a.y*3.1,.72),along+fmod(a.x*3.7,.91)))
				surface.set_uv2(Vector2(1. if metal else .0,minf(along,length-along)))
			surface.add_vertex(pt)

func finish(parent: Node3D) -> MeshInstance3D:
	var paint:=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	paint.vertex_color_is_srgb=true
	paint.roughness=.82
	surface.generate_normals()
	surface.set_material(paint)
	var result:=MeshInstance3D.new()
	if joinery:result.name="Joinery"
	result.mesh=surface.commit()
	result.visibility_range_end=76.
	parent.add_child(result)
	return result

func bands(p:Vector3,r:float) -> void:
	for k in 4:
		var h:=Vector3.UP*.031*k
		beam(p+h,p+h+Vector3.UP*.029,r,ROPE if k%2==0 else ROPE.darkened(.17))

static func target(parent:Node3D,p:Vector3) -> Node3D:
	var frame:=new()
	for side in [-1.,1.]:
		frame.beam(Vector3(.49*side,-p.y,-.01),Vector3(.08*side,.46,-.24),.058,OAK)
	frame.beam(Vector3(0,-p.y,-.77),Vector3(0,.23,-.16),.057,DARK)
	frame.beam(Vector3(-.46,-.39,-.05),Vector3(.46,-.39,-.05),.047,ROPE)
	var root: Node3D=frame.finish(parent)
	root.position=p
	var face:=new()
	face.beam(Vector3(0,0,-.21),Vector3.ZERO,.689,DARK,48)
	# A single woven face, with no overlaid coplanar discs.
	face.surface.set_smooth_group(-1)
	for i in 48:
		var a:=Vector3(cos(TAU*i/48.),sin(TAU*i/48.),0.)
		var b:=Vector3(cos(TAU*(i+1)/48.),sin(TAU*(i+1)/48.),0.)
		for k in 30:
			var r:=.684-k*.0228
			var inner:=maxf(0.,r-.0228)
			var tint:Color=GILT if k>=25 else (RED if k>=20 or k==2 else (Color("163738") if k>=14 or k==4 else Color("ffdd94")))
			face.surface.set_color(tint.darkened(.117*(k%2)+.033*(i%3)))
			for pt in [a*r,a*inner,b*r,a*inner,b*inner,b*r]:
				face.surface.add_vertex(pt+Vector3.BACK*.008)
	return face.finish(root)

static func swinging_target(root:Node3D,disc:MeshInstance3D)->Node3D:
	var frame:=new()
	for sign_x in [-1.,1.]:
		var top:Vector3=PIVOT+Vector3.RIGHT*2.41*sign_x
		for sign_z in [-1.,1.]:
			frame.beam(Vector3(top.x,0,top.z+sign_z*.91),top,.091,OAK)
		frame.beam(top-Vector3.UP*.73,top-Vector3.RIGHT*sign_x*.83,.066,DARK)
		frame.bands(top-Vector3.UP*.22,.126)
	frame.beam(PIVOT-Vector3.RIGHT*2.72,PIVOT+Vector3.RIGHT*2.72,.11,OAK)
	# A brass line embedded in the earth marks the archers' stance.
	var p:=Vector3(FAR_LINE.x,.022,FAR_LINE.y)
	frame.beam(p-Vector3.RIGHT*1.33,p+Vector3.RIGHT*1.33,.026,GILT)
	frame.finish(root)
	var arm:=new()
	arm.beam(Vector3.ZERO,DROP,.045,ROPE)
	arm.beam(Vector3.FORWARD*.13,Vector3.BACK*.18,.154,GILT)
	var hinge:=arm.finish(root)
	hinge.position=PIVOT
	var board:=MeshInstance3D.new()
	board.mesh=disc.mesh
	board.visibility_range_end=56.
	board.position=DROP
	hinge.add_child(board)
	return board

func stud(x:float,y:float,z:float,r:float) -> void:
	var anchor:=Vector3(x,y,z)
	beam(anchor,anchor+Vector3.BACK*.027,r,IRON,12)
	beam(anchor+Vector3.BACK*.026,anchor+Vector3.BACK*.048,r*.64,BRASS,8)

# One baked surface, active only while the outlet empties. UV stores
# the drop's launch time and vertical speed, UV2 its horizontal velocity.
static func spindrift(parent:Node3D) -> void:
	var drops:=new()
	var stream:=RandomNumberGenerator.new()
	stream.seed=95012
	for i in 270:
		var x:=stream.randf_range(-.935,.935)
		var height:=stream.randf_range(1.,3.14)
		var start:=stream.randf_range(.475,.996)-height*.039
		var anchor:=Vector3(x,0,stream.randf_range(-.144,.144))
		var velocity:=Vector2(stream.randf_range(-.72,.72)-x*.25,stream.randf_range(.15,2.88))
		var size:=stream.randf_range(.006,.022)
		var points:=[Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD]
		var ink:=Color("d1f4ef").darkened(stream.randf_range(.0,.28))
		drops.surface.set_color(ink)
		drops.surface.set_uv(Vector2(start,height))
		drops.surface.set_uv2(velocity)
		for j in 4:
			var a:Vector3=points[j]
			var b:Vector3=points[(j+1)%4]
			for corner:Vector3 in [a,b,Vector3.UP*1.51,b,a,Vector3.DOWN]:
				drops.surface.add_vertex(anchor+size*corner)
	var spray:MeshInstance3D=drops.finish(parent)
	spray.name="Spray"
	spray.position=Vector3(34.52,0,1.12)
	spray.extra_cull_margin=3.
	spray.hide()

static func crossing(d) -> void:
	spindrift(d.root)
	var fixed:=new()
	fixed.joinery=true
	# Tensioned side ropes join the moored hulls to bollards on both banks.
	for x in [-34.51,-31.49]:
		for i in 5:
			var a:=Vector3(x,.85,23.82+i*4.09)
			fixed.beam(a-Vector3.UP*1.36,a+Vector3.UP*.21,.078,OAK)
			fixed.bands(a-Vector3.UP*.043,.093)
			if i==4: continue
			var last:=a
			for k in range(1,9):
				var b:=a+Vector3(0,-.146*sin(PI*k/8.),4.09*k/8.)
				fixed.beam(last,b,.028,ROPE)
				last=b
	for z in [24.,28.,32.,36.,40.]:
		for k in [-1.,0.,1.]:
			var a:=Vector3(-34.44,.018,z+k*.118)
			fixed.beam(a,a+Vector3.RIGHT*2.88,.032,OAK.lightened(.07*(k+1.)),8,2.)
	# A weighted outlet gate, held up by a hooked release arm.
	# Both cheeks run back to the bank. A brow beam and braces guide the
	# vertical movement and keep the hook and timber in the same plane.
	for x in [33.37,35.67]:
		for i in 6:
			var z:=1.38+.676*i
			for j in 3:
				var y:float=-.26+.297*j
				var brick:=Color("84634b").lightened(.034*((i+3*j)%4))
				fixed.beam(Vector3(x,y,z-.338),Vector3(x,y,z+.338),.218,brick,8,.76)
		for z in [1.57,4.43]:
			fixed.beam(Vector3(x,-.36,z),Vector3(x,.92,z),.112,OAK)
			fixed.bands(Vector3(x,.71,z),.122)
		fixed.beam(Vector3(x,.68,1.),Vector3(x,.68,4.63),.093,DARK)
		fixed.beam(Vector3(x,2.2,1.),Vector3(x,.58,3.21),.086,OAK)
		fixed.beam(Vector3(x,-1.,1.),Vector3(x,2.65,1.),.143,OAK)
		fixed.bands(Vector3(x,2.24,1.),.158)
		# Forged guide rails cradle both sides of the falling boards.
		var to_gate:=1. if x<34.5 else -1.
		for z in [.865,1.135]:
			var start:=Vector3(x+to_gate*.155,-.51,z)
			fixed.beam(start,start+Vector3.UP*2.53,.052,IRON,8,.76)
		for y in [.44,1.19,1.79,2.515]:
			fixed.beam(Vector3(x,y,1.),Vector3(x,y+.072,1.),.155,IRON)
			fixed.stud(x,y+.036,1.139,.029)
		fixed.beam(Vector3(x,2.623,1.),Vector3(x,2.69,1.),.163,COPPER,12)
		fixed.beam(Vector3(x,2.675,1.),Vector3(x,2.733,1.),.121,BRASS,12)
	fixed.beam(Vector3(33.04,2.36,1.),Vector3(36.,2.36,1.),.18,DARK)
	# A collared axle runs through the lever, terminating on the archer's side.
	var pivot:=Vector3(33.37,1.51,1.)
	fixed.beam(pivot,pivot+Vector3.BACK*.546,.085,IRON,16)
	fixed.beam(pivot+Vector3.BACK*.137,pivot+Vector3.BACK*.26,.155,COPPER,16)
	fixed.stud(33.37,1.51,1.521,.116)
	for side in [-1.,1.]:
		for i in 4:
			var x:float=34.52+side*(1.143+.042*i)
			fixed.beam(Vector3(x,2.36,1.),Vector3(x+.036,2.36,1.),.194,ROPE if i%2==0 else COPPER)
	for x in [33.08,33.58,35.42,35.91]:
		fixed.stud(x,2.36,1.164,.061)
	# Carpenter's leaf inlay on the weather-facing surface of the lintel.
	var middle:=Vector3(34.52,2.36,1.183)
	for side in [-1.,1.]:
		var a:Vector3=middle+Vector3.RIGHT*side*.09
		var b:Vector3=middle+Vector3.RIGHT*side*.61
		for j in [-1.,1.]:
			var knee:=middle+Vector3(.27*side,.081*j,0)
			fixed.beam(a,knee,.015,BRASS)
			fixed.beam(knee,b,.012,COPPER)
		fixed.beam(b,middle+Vector3.RIGHT*side*.79,.021,BRASS)
	fixed.stud(34.52,2.36,1.164,.106)
	for x in [33.37,35.67]:
		fixed.beam(Vector3(x,2.18,1.11),Vector3(x,2.18,1.24),.064,GILT)
	fixed.finish(d.root)
	d.root.add_child(d.sluice)
	var gate:=new()
	gate.joinery=true
	for i in 9:
		var y:float=-.47+.204*i
		gate.beam(Vector3(33.39,y,1.),Vector3(35.66,y,1.),.113,OAK.lightened(.08*(i%3)))
	for x in [33.71,35.35]:
		gate.beam(Vector3(x,-.61,1.12),Vector3(x,1.29,1.12),.082,DARK)
		for y in [.04,.56,1.121]:
			gate.stud(x,y,1.192,.042)
	# The projecting pin is supported by the toe of the release lever.
	gate.beam(Vector3(33.98,.98,1.047),Vector3(33.98,.98,1.224),.127,IRON,12)
	gate.beam(Vector3(33.98,.98,1.207),Vector3(33.98,.98,1.503),.06,BRASS,12)
	gate.stud(33.98,.98,1.478,.077)
	gate.finish(d.sluice)
	d.root.add_child(d.lever)
	d.lever.position=Vector3(33.37,1.51,1.41)
	var arm:=new()
	arm.joinery=true
	arm.beam(Vector3.ZERO,Vector3(1.16,0,0),.087,DARK)
	arm.beam(Vector3.FORWARD*.097,Vector3.BACK*.108,.168,COPPER,16)
	arm.beam(Vector3(.44,0,0),Vector3(.44,-.633,0),.06,IRON)
	arm.beam(Vector3(.412,-.634,0),Vector3(.703,-.634,0),.045,COPPER)
	arm.stud(.44,0,.072,.052)
	for x in [.205,.271,.611,.65]:
		arm.beam(Vector3(x,0,0),Vector3(x+.031,0,0),.094,BRASS)
	arm.beam(Vector3(1.15,0,-.17),Vector3(1.15,0,-.093),.445,IRON,48)
	arm.beam(Vector3(1.15,0,-.14),Vector3(1.15,0,0),.42,RED,32)
	arm.beam(Vector3(1.15,0,0),Vector3(1.15,0,.016),.31,GILT,32)
	arm.beam(Vector3(1.15,0,.016),Vector3(1.15,0,.033),.213,RED,32)
	for i in 12:
		var t:=i*TAU/12.
		arm.stud(1.15+.364*cos(t),.364*sin(t),-.014,.022)
	arm.finish(d.lever)
