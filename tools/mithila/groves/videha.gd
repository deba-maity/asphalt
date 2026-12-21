extends SceneTree
# A distant, walk-around skyline for Vishvamitra's introduction.
# Bake before export. The game loads one mesh with a single material.
const LIME:=Color(.961,.837,.647)
const SUN:=Color(1.,.941,.789)
const ROSE:=Color(.844,.462,.284)
const CLAY:=Color(.67,.313,.187)
const COPPER:=Color(.717,.371,.155)
const GOLD:=Color(1.,.732,.294)
const SCREEN:=Color(.184,.115,.102)
const SHADOW:=Color(.43,.237,.167)
const REC:=Color(.757,.067,.034)
var pen:=SurfaceTool.new()
var root_pose:=Transform3D.IDENTITY
var town:=Transform3D.IDENTITY
var rng:=RandomNumberGenerator.new()

func vertex(p:Vector3,n:Vector3,dye:Color,code:=.0,blow:=.0) -> void:
	pen.set_normal(root_pose.basis*n)
	pen.set_color(dye)
	pen.set_uv(Vector2(blow,code))
	pen.add_vertex(root_pose*p)

func wall(a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3,dye:Color,code:=.0) -> void:
	for p:Vector3 in [a,b,c,a,c,d]:vertex(p,n,dye,code)

func block(mid:Vector3,size:Vector3,dye:Color,roof:=true) -> void:
	var x:=Vector3.RIGHT*size.x*.5
	var y:=Vector3.UP*size.y*.5
	var z:=Vector3.BACK*size.z*.5
	for s:float in [-1.,1.]:
		var p:=mid+s*z
		wall(p-x-y,p+x-y,p+x+y,p-x+y,s*Vector3.BACK,dye)
		p=mid+s*x
		wall(p-z-y,p+z-y,p+z+y,p-z+y,s*Vector3.RIGHT,dye)
	if roof:wall(mid+y-x-z,mid+y+x-z,mid+y+x+z,mid+y-x+z,Vector3.UP,dye)

func rotunda(at:Vector3,span:float,profile:Array,dye:Color,sections:=16,code:=.0) -> void:
	for j in profile.size()-1:
		var lo:Vector2=profile[j]
		var hi:Vector2=profile[j+1]
		var axis:=Vector2(hi.y-lo.y,lo.x-hi.x).normalized()
		for i in sections:
			var arc:=TAU*float(i)/sections
			var next:=TAU*float(i+1)/sections
			var a:=Vector3(cos(arc),.0,sin(arc))
			var b:=Vector3(cos(next),.0,sin(next))
			var n:=((a+b)*.5*axis.x+Vector3.UP*axis.y).normalized()
			wall(at+span*(a*lo.x+Vector3.UP*lo.y),at+span*(b*lo.x+Vector3.UP*lo.y),
				at+span*(b*hi.x+Vector3.UP*hi.y),at+span*(a*hi.x+Vector3.UP*hi.y),n,dye,code)

func streamer(p:Vector3,scale:float) -> void:
	block(p+Vector3.UP*.94*scale,Vector3(.061,1.88,.061)*scale,COPPER,false)
	var start:=p+Vector3.UP*1.77*scale
	var n:=Vector3.BACK
	for i in 10:
		for k:int in [0,1,2,2,1,3]:
			var u:=(i+k%2)*.1
			var v:=1. if k>1 else .0
			var h:=-v*(.682-.486*u)-.167*u*u
			vertex(start+Vector3(2.12*u,h,.0)*scale,n,REC,2.,u)

func pavilion(point:Vector3,r:float,special:bool) -> void:
	# Open stone drum beneath a shallow stepped chhatri.
	var columns:=12 if special else 8
	for j in columns:
		var angle:=TAU*j/columns
		var d:=Vector3(sin(angle),.0,cos(angle))
		block(point+(d*.781+Vector3.UP*.316)*r,Vector3(.122,.64,.122)*r,LIME,false)
	var eave:=point+Vector3.UP*.619*r
	rotunda(eave,r,[Vector2(.83,.0),Vector2(1.143,.091),Vector2(1.121,.162)],ROSE,columns)
	rotunda(eave,r,[Vector2(1.121,.162),Vector2(.966,.215),Vector2(.889,.264)],SUN,columns)
	var body:=eave+Vector3.UP*.231*r
	rotunda(body,r,[Vector2(.908,.0),Vector2(.964,.12),Vector2(.935,.21),Vector2(.837,.351),
		Vector2(.63,.498),Vector2(.32,.611),Vector2(.126,.751)],LIME if special else ROSE,columns*2)
	var tip:=body+Vector3.UP*.748*r
	rotunda(tip,r,[Vector2(.134,.0),Vector2(.071,.102),Vector2(.096,.161),Vector2(.009,.416)],GOLD,8,1.)
	if special:streamer(tip+Vector3.UP*r*.29,clampf(r*.587,.85,1.367))

func rail(y:float,w:float,d:float)->void:
	block(Vector3.UP*(y-.176),Vector3(w+.078,.403,d+.08),SHADOW)
	block(Vector3.UP*(y-.081),Vector3(w+.326,.214,d+.35),ROSE)
	block(Vector3.UP*(y+.094),Vector3(w+.47,.159,d+.47),SUN)

func facade(y:float,w:float,d:float,count:int,dye:Color)->void:
	block(Vector3.UP*y,Vector3(w,1.954,d),dye)
	var step:=w/count
	# Deep shaded openings and a narrow sill on the river elevation.
	for i in count:
		var centre:=Vector3(-w*.5+step*(.5+i),y,d*.5+.009)
		var x:=Vector3.RIGHT*step*.307
		var h:=Vector3.UP*.54
		wall(centre-x-h,centre+x-h,centre+x+h*.346,centre-x+h*.346,Vector3.BACK,SCREEN)
		wall(centre-x+h*.346,centre+x+h*.346,centre+x*.38+h,centre-x*.38+h,Vector3.BACK,SCREEN)
	block(Vector3(.0,y-.625,d*.5),Vector3(w,.125,.32),LIME)
	rail(y+1.01,w,d)

func hall(x:float,z:float,base:float,width:float,layers:int,special:=false) -> void:
	root_pose=town*Transform3D(Basis(Vector3.UP,rng.randf_range(-.133,.142)),Vector3(x,.0,z))
	var d:=width*.68
	block(Vector3.UP*(base*.5-.63),Vector3(width,base+1.26,d),CLAY)
	rail(base,width,d)
	var top:=base
	var w:=width
	for i in layers:
		facade(top+1.121,w,d,maxi(3,roundi(w/1.04)),SUN if special else LIME)
		top+=2.26
		w*=.814
		d*=.889
	var radius:=width*(.204 if special else .261)
	pavilion(Vector3.UP*top,radius,special)
	if special:
		for s:float in [-1.,1.]:
			pavilion(Vector3(width*.302*s,top,d*.18),.396*radius,false)


# Orthographic elevation of the actual river facade for the reflected ray.
# Bake its colour and depth once here so the river never needs a second
# scene render, including on the smallest graphics preset.
const WIDTH:=512
const HEIGHT:=168
const ASPECT:=6.4
func frontage(mesh:ArrayMesh) -> ImageTexture:
	var plane:=Transform3D(Basis(Vector3.UP,.91),Vector3(-42.,0.,-26.)).affine_inverse()
	var data:=mesh.surface_get_arrays(0)
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var colours:PackedColorArray=data[Mesh.ARRAY_COLOR]
	var ids:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var depth:=PackedFloat32Array()
	depth.resize(WIDTH*HEIGHT)
	depth.fill(-INF)
	var plane_map:=Image.create_empty(WIDTH,HEIGHT,false,Image.FORMAT_RGBA8)
	var coords:=PackedVector2Array()
	for i in points.size():
		var w:=plane*points[i]
		points[i]=w
		coords.append(Vector2(.5*WIDTH+w.x*ASPECT,HEIGHT-(w.y+1.)*ASPECT))
	var sun:=Vector3(-.371,.749,.537).normalized()
	for f in range(0,ids.size(),3):
		var i:=ids[f]
		var j:=ids[f+1]
		var k:=ids[f+2]
		if points[i].z< -18. or points[i].z>7.:continue
		var a:=coords[i]
		var b:=coords[j]
		var c:=coords[k]
		var tri:=(b-a).cross(c-a)
		if absf(tri)<.031:continue
		var n:=normals[i]
		var colour:=colours[i]
		var pigment:=Vector3(colour.r,colour.g,colour.b)*(.58+.547*maxf(.0,n.dot(sun)))
		pigment=pigment.lerp(Vector3(.71,.739,.71),.33)
		var sample:=Color(pigment.x,pigment.y,pigment.z)
		var lo:=a.min(b).min(c).floor().max(Vector2.ZERO)
		var hi:=a.max(b).max(c).ceil().min(Vector2(WIDTH,HEIGHT))
		for y in range(int(lo.y),int(hi.y)):
			for x in range(int(lo.x),int(hi.x)):
				var r:=Vector2(x+.5,y+.5)-a
				var u:=r.cross(c-a)/tri
				var v:=(b-a).cross(r)/tri
				if u<.0 or v<.0 or u+v>1.:continue
				var z:=points[i].z*(1.-u-v)+points[j].z*u+points[k].z*v
				if z<depth[y*WIDTH+x]:continue
				depth[y*WIDTH+x]=z
				plane_map.set_pixel(x,y,sample)
	plane_map.generate_mipmaps()
	return ImageTexture.create_from_image(plane_map)

func _initialize()->void:
	rng.seed=72021
	pen.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The wall follows the outside of the large bend, well beyond the
	# original bank, trees, collision hull and water plane.
	town=Transform3D(Basis(Vector3.UP,.91),Vector3(-42.,0.,-26.))
	root_pose=town
	block(Vector3(0.,.96,.0),Vector3(67.,5.48,4.36),ROSE)
	rail(3.76,67.,4.36)
	for i in range(-19,20):
		var x:=i*1.68
		block(Vector3(x,4.177,2.),Vector3(.78,.647,.49),LIME)
		if i%4==0:
			block(Vector3(x,1.59,2.18),Vector3(1.71,5.231,1.317),CLAY)
			block(Vector3(x,4.286,2.18),Vector3(1.967,.216,1.643),SUN)
	for i in range(-6,7):
		var h:=3.419+rng.randf_range(-.9,.69)
		hall(i*5.62,-1.75+rng.randf_range(-.71,.61),h,rng.randf_range(3.216,4.754),1)
	for i in range(-4,5):
		var h:=5.46+rng.randf_range(-.723,1.306)
		if i==0:
			hall(-1.73,-9.1,6.92,13.61,3,true)
		else:
			hall(i*9.41,-9.624+rng.randf_range(-2.03,1.543),h,rng.randf_range(5.861,7.618),
				2 if abs(i)<3 else 1,abs(i)==3)
	# Frame the route through the arch with a court at the end of the road.
	town=Transform3D(Basis(Vector3.UP,.025),Vector3(.0,.0,-48.))
	hall(-9.43,-3.6,1.413,6.41,1)
	hall(9.43,-2.8,2.035,7.47,1)
	hall(.0,-6.728,2.23,10.146,2,true)
	root_pose=town
	# The path remains open through a sequence of doorways. Offset the
	# innermost portal so the colonnade can still be read from one side.
	for side:float in [-1.,1.]:
		block(Vector3(side*12.475,1.29,2.62),Vector3(18.89,3.816,1.25),ROSE)
		for i in 8:
			var x:=side*(3.89+2.43*i)
			block(Vector3(x,1.64,3.462),Vector3(1.574,2.126,.207),CLAY)
			block(Vector3(x,1.64,3.614),Vector3(1.31,1.86,.197),LIME)
			block(Vector3(x,1.64,3.71),Vector3(1.14,1.718,.151),ROSE)
			block(Vector3(x+.933*side,1.64,3.392),Vector3(.242,3.28,.344),SUN)
		block(Vector3(side*12.475,3.24,2.66),Vector3(19.16,.28,1.725),LIME)
		block(Vector3(side*12.475,.28,2.891),Vector3(19.26,.62,2.127),CLAY)
		pavilion(Vector3(side*4.566,3.32,2.43),1.36,true)
		block(Vector3(side*2.97,2.24,1.39),Vector3(.71,4.51,2.41),LIME)
	block(Vector3(.0,4.573,1.39),Vector3(7.36,.378,2.611),ROSE)
	block(Vector3(.0,4.89,1.39),Vector3(7.89,.204,3.1),SUN)
	block(Vector3(.36,.916,-2.93),Vector3(2.941,3.16,.287),SCREEN)
	for i in 7:
		block(Vector3(.0,.199-.049*i,1.933+i*.68),Vector3(5.94,.25,.744),LIME)
	pen.index()
	var mesh:=pen.commit()
	mesh.set_meta("reflection",frontage(mesh))
	print("Mithila beyond the river, ",mesh.surface_get_array_len(0)," vertices, ",mesh.surface_get_array_index_len(0)/3," faces, ",mesh.get_aabb())
	quit(ResourceSaver.save(mesh,"res://mithila/space/art/road-videha.res",ResourceSaver.FLAG_COMPRESS))
