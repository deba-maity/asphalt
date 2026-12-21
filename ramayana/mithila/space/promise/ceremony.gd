extends RefCounted
# Share meshes across all the oil lamps, light pools, strings of blossoms
# and the flowers that settle on the floor.
# Launch depths in metres for throws that would cross a face or the couple's
# circular path. Regenerate from the seeded batch with petal_check.py --plan.
const PETAL_DEPTHS={
	0:.0392,3:-.3180,14:-.0581,15:-.3975,17:-.8029,19:-.6863,35:.2619,
	39:-1.6974,42:-.4375,44:-.9158,45:-.0881,53:-.6370,69:-.6062,72:-.4797,
	77:-1.0510,85:-2.0594,90:-.5437,91:-.3126,95:-.0450,121:-.0098,
	128:.0445,129:-.6748,133:.0644,134:-.3440,149:-.4416,159:.1445,
	160:-.7903,172:-1.3596,180:-.2126,198:-.3810,202:-.0753,210:-.7131,
	211:-2.2300,212:-.4268,219:-.2131,221:-.7053,232:-1.2883,233:-.3569
}
const WICK=preload("res://mithila/space/promise/diyas.gdshader")
const BLOOM=preload("res://mithila/space/promise/floret.gdshader")
const PETAL=preload("res://mithila/space/promise/petals.gdshader")
var drop: ShaderMaterial
var lamp_batch:MultiMesh
var bloom_batch:MultiMesh
var detail:=true
var lamp_meshes:Array[ArrayMesh]=[null,null]
var bloom_meshes:Array[ArrayMesh]=[null,null]
var random:=RandomNumberGenerator.new()
var dye: Array[Color]=[Color("f99a16"),Color("fdd945"),Color("faeebf"),Color("e53d36")]

func batch(root: Node3D,mesh: Mesh,ink: ShaderMaterial,items: Array) -> MultiMeshInstance3D:
	var group:=MultiMeshInstance3D.new()
	group.multimesh=MultiMesh.new()
	var b:=group.multimesh
	b.mesh=mesh
	b.transform_format=MultiMesh.TRANSFORM_3D
	b.use_colors=true
	b.use_custom_data=true
	b.instance_count=items.size()
	for i in items.size():
		var item: Array=items[i]
		var rotation: Basis=item[4] if item.size()>4 else Basis.IDENTITY
		b.set_instance_transform(i,Transform3D(rotation.scaled(Vector3.ONE*item[1]),item[0]))
		b.set_instance_color(i,item[2])
		b.set_instance_custom_data(i,item[3] if item.size()>3 else Color.WHITE)
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.material_override=ink
	root.add_child(group)
	return group

func profile(tool: SurfaceTool,shape: Array,flame: float,high:bool) -> void:
	var segments:=18 if flame==0. else 9
	if not high:segments=9 if flame==0. else 5
	for i in segments:
		var a:=TAU*i/segments
		var b:=TAU*(i+1)/segments
		var first:=Vector3(cos(a),0,sin(a))
		var next:=Vector3(cos(b),0,sin(b))
		for j in range(1,shape.size()):
			var p: Vector2=shape[j-1]
			var q: Vector2=shape[j]
			var axis:=Vector2(q.y-p.y,p.x-q.x).normalized()
			for index in [0,2,1,1,2,3]:
				var u:=first if index%2==0 else next
				var pt:=p if index<2 else q
				tool.set_normal(u*axis.x+Vector3.UP*axis.y)
				tool.set_uv(Vector2((pt.y-.04)/.087 if flame>.5 else pt.y/.049,flame))
				tool.add_vertex(u*pt.x+Vector3.UP*pt.y)

# Match the three floor planes in author_courtyard.palais and wedding_pavilion.
# The small turned foot supports the bowl on the higher side of a seam.
func pavement(x:float,z:float,pad:=.0) -> float:
	if absf(x)<=2.12+pad and z>=-2.42-pad and z<=1.82+pad:return .007
	if absf(x)<=2.25+pad and z>=-1.90-pad and z<=2.60+pad:return -.006
	return -.012

func lamp_mesh(high:bool) -> ArrayMesh:
	var index:=int(high)
	if lamp_meshes[index]:return lamp_meshes[index]
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bowl:=[Vector2(.034,0.),Vector2(.035,.004),Vector2(.031,.007),
		Vector2(.047,.011),Vector2(.069,.026),Vector2(.075,.036),Vector2(.073,.037),
		Vector2(.079,.043),Vector2(.078,.047),Vector2(.075,.049),Vector2(.071,.048),
		Vector2(.066,.043),Vector2(.063,.039),Vector2(.003,.039)]
	if not high:bowl=[bowl[0],bowl[1],bowl[3],bowl[4],bowl[7],bowl[9],bowl[11],bowl[13]]
	profile(tool,bowl,.0,high)
	profile(tool,[Vector2(.003,.039),Vector2(.014,.055),Vector2(.017,.068),
		Vector2(.013,.082),Vector2(.006,.097),Vector2(.0007,.127)],1.,high)
	tool.index()
	lamp_meshes[index]=tool.commit()
	return lamp_meshes[index]

func lamps(root: Node3D) -> void:
	var lamps_list: Array=[]
	for side: float in [-1.,1.]:
		for n in range(13):
			var p:=Vector3((2.11+.105*sin(.91*n))*side,.017,-3.59+.373*n)
			if n in [4,5,6,7,8]:continue
			if n==0:p.z-=.10
			lamps_list.append([p,1.24,Color.WHITE])
		for n in 9:
			lamps_list.append([Vector3(side*(.92+n*.34),.019,-3.51),.95,Color.WHITE])
		for n in 5:
			lamps_list.append([Vector3((.74+.32*n)*side,.019,1.87),1.05,Color.WHITE])
		for n in 4:
			var a:=PI*(.25+.5*n)
			lamps_list.append([Vector3(side*2.52+.345*sin(a),.019,2.05+.345*cos(a)),1.13,Color.WHITE])
	var pools:=SurfaceTool.new()
	pools.begin(Mesh.PRIMITIVE_TRIANGLES)
	for item:Array in lamps_list:
		var base:Vector3=item[0]
		var size:float=item[1]
		base.y=pavement(base.x,base.z,.035*size)
		item[0]=base
		pool(pools,base,size)
	var ink:=ShaderMaterial.new()
	ink.shader=WICK
	lamp_batch=batch(root,lamp_mesh(detail),ink,lamps_list).multimesh
	pools.index()
	var wash:=ShaderMaterial.new()
	wash.shader=preload("res://mithila/space/promise/pool.gdshader")
	var floor_light:=MeshInstance3D.new()
	floor_light.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	floor_light.mesh=pools.commit()
	floor_light.material_override=wash
	root.add_child(floor_light)

# Split the patch at both inlay borders. This avoids floating shadows and
# keeps the light under the low line of petals at the end of the ceremony.
func edges(at:float,r:float,seams:Array) -> PackedFloat32Array:
	var cuts:=PackedFloat32Array([at-r])
	for seam:float in seams:
		if absf(seam-at)<r-.0001:cuts.append(seam)
	cuts.append(at+r)
	return cuts

func pool(tool:SurfaceTool,base:Vector3,size:float) -> void:
	var x:=edges(base.x,.345*size,[-2.25,-2.12,2.12,2.25])
	var z:=edges(base.z,.345*size,[-2.42,-1.90,1.82,2.60])
	var seed:=base.x*2.39+base.z*7.16
	for j in z.size()-1:
		for i in x.size()-1:
			var h:=pavement((x[i]+x[i+1])*.5,(z[j]+z[j+1])*.5)+.00094
			for k in [0,1,2,2,1,3]:
				var p:=Vector3(x[i+k%2],h,z[j+int(k/2)])
				tool.set_normal(Vector3.UP)
				tool.set_uv(Vector2(p.x-base.x,p.z-base.z)/size)
				tool.set_uv2(Vector2(seed,size))
				tool.add_vertex(p)

func marigold() -> ArrayMesh:
	# Three overlapping collars and a small pleated heart. UV.x describes
	# distance from the throat and UV.y selects the warmth of the fold.
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for band in 3:
		var count: int=[8,7,6][band]
		var lift: float=[-.684,.011,.699][band]
		var radius: float=[.042,.053,.042][band]
		for i in count:
			var a:=TAU*(i+.312*band)/count
			var side:=Vector3(-sin(a),0.,cos(a))
			var out:=Vector3(cos(a),0.,sin(a))
			var axis:=(out*cos(lift)+Vector3.UP*sin(lift)).normalized()
			var cross_section:=Vector3.UP*cos(lift)-out*sin(lift)
			var main:=axis*(radius+.0041*cos(a*3.+float(band)))
			var width:=.021 if band!=2 else .020
			var points: Array[Vector3]=[
				axis*.019-cross_section*.013,
				main*.79-side*width-cross_section*.010,
				main+side*.002-cross_section*.005,
				main*.88+side*width-cross_section*.009,
				main*.81+cross_section*.018]
			for k in [0,1,2,0,2,3,1,4,2,2,4,3]:
				var tilt: float=[.025,-.61,.03,.64,-.094][k]
				var t: float=[.0,.52,1.,.54,.86][k]
				tool.set_normal((axis+side*tilt+cross_section*(.68 if k==4 else -.17)).normalized())
				tool.set_uv(Vector2(t,.47+.37*cos(a*7.+float(band))))
				tool.add_vertex(points[k])
	for i in 7:
		for j in [0,1,2,2,1,3,1,0,4,2,3,5]:
			var a:=TAU*(i+(int(j)%2))/7.
			if j>=4:
				var cap:=1. if j==4 else -1.
				tool.set_normal(Vector3.UP*cap)
				tool.set_uv(Vector2(.61,.84))
				tool.add_vertex(Vector3.UP*cap*.039)
				continue
			var up:=1. if j<2 else -1.
			var radial:=Vector3(cos(a),.31*up,sin(a))
			tool.set_normal(radial.normalized())
			tool.set_uv(Vector2(.24,.27))
			tool.add_vertex(Vector3(radial.x*.029,up*.023,radial.z*.029))
	tool.index()
	return tool.commit()

# On small screens retain the scalloped outer edge and change of colour
# at the tips. The individual interior folds would be smaller than a pixel.
func bud() -> ArrayMesh:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side:float in [-1.,1.]:
		for i in 6:
			for j:int in [0,1,2,2,1,3,3,4,2]:
				if j==4:
					tool.set_normal(Vector3.UP*side)
					tool.set_uv(Vector2(.71,.67))
					tool.add_vertex(Vector3.UP*.041*side)
					continue
				var cap:=j>=2
				var k:=(i+int(j)%2)%6
				var angle:=TAU*(float(k)+(.288*side if cap else .0))/6.
				var curl:float=.004 if k%2==0 else -.003
				var radial:=Vector3(cos(angle),.0,sin(angle))
				var radius:=.036+.43*curl if cap else .052+curl
				var h:float=(.029+curl)*side if cap else -curl
				var tilt:float=.93*side if cap else -18.*curl
				tool.set_normal((radial+Vector3.UP*tilt).normalized())
				tool.set_uv(Vector2(.626+.026*k,.79 if k%2==0 else .19))
				tool.add_vertex(radial*radius+Vector3.UP*h)
	tool.index()
	return tool.commit()

func blossom(high:bool) -> ArrayMesh:
	var index:=int(high)
	if not bloom_meshes[index]:bloom_meshes[index]=marigold() if high else bud()
	return bloom_meshes[index]

func strings(root: Node3D) -> void:
	var model:=blossom(detail)
	var blooms: Array=[]
	for x: float in [-2.52,2.52]:
		for z: float in [-2.65,2.05]:
			for i in 54:
				var a:=TAU*4.*(i/53.)+.37
				var v:=Vector3(x+.125*sin(a),.44+.049*i,z+.125*cos(a))
				blooms.append([v,random.randf_range(.93,1.28),dye[2 if i%13<4 else (3 if i%13==5 else 0)]])
		for k in 5:
			var span:=k*.98
			var y:=2.88-.30*cos(span*3.3)
			var count:=roundi((3.31-y+.682)/.066)+1
			for r in count:
				var depth:=float(r)/(count-1)
				var pos:=Vector3(x+.022*sin(depth*PI),lerpf(3.31,y-.682,depth),-2.26+span)
				blooms.append([pos,.93 if r<count-1 else 1.12,dye[0 if r%4!=1 else 2]])
	for k in range(4):
		for j in range(5):
			blooms.append([Vector3(-2.52+k*1.68,3.253-j*.06,-2.617),.906,dye[3 if j==4 else 0]])
	for k in range(3):
		for i in range(34):
			var u:=float(i)/33.
			var start:=Vector3(-2.52+(u+float(k))*1.68,2.96-.45*sin(u*PI),-2.617)
			blooms.append([start,1.03,dye[2 if (i+3)%11<4 else 0]])
	# Rest small clusters on the broad ledges, clear of the logs and flames.
	for i in 4:
		var face:=Basis(Vector3.UP,PI*.5*i)
		for end:float in [-1.,1.]:
			for n in 3:
				var p:=Vector3(end*(.456-.076*n),.184,.513+.003*cos(i+n))
				blooms.append([Vector3(0.,0.,-1.25)+face*p,.69,dye[(i+n)%4]])
			var high:=Vector3(end*.336,.398,.389)
			blooms.append([Vector3(0.,0.,-1.25)+face*high,.54,dye[0 if i%2==0 else 3]])
	for j in blooms.size():
		# Stagger the petal overlaps without consuming the shower's random stream.
		blooms[j].append(Color.WHITE)
		blooms[j].append(Basis.from_euler(Vector3(1.54*sin(j*.84),j*2.399,-.71*cos(j*1.117))))
	var ink:=ShaderMaterial.new()
	ink.shader=BLOOM
	bloom_batch=batch(root,model,ink,blooms).multimesh

func shower(root: Node3D) -> void:
	# A curved, cupped petal. Local xz lies flat on landing.
	var shape:=SurfaceTool.new()
	shape.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 2:
		for i in [0,1,2,2,1,3]:
			var u: float=[-.024,.0,.025][row+int(i/2)]
			var w:=(-1. if i%2==0 else 1.)*(.016 if u==.0 else (.007 if u<0. else .012))
			shape.set_normal(Vector3.UP)
			shape.set_uv(Vector2(.5+w*26.,.5+u*20.))
			shape.add_vertex(Vector3(w,.0,u))
	shape.index()
	var leaves: Array=[]
	for i in 240:
		var side:=1. if i%2==0 else -1.
		# Throw from between the families and the near edge of the dais.
		var z:=random.randf_range(-2.193,1.174)
		var king_z:=-1.65 if side>0. else -1.38
		if absf(z-king_z)<.41:z=king_z+.41+absf(z-king_z)*.77
		var start:=Vector3(side*2.721,0.,PETAL_DEPTHS.get(i,z))
		var kind: int= [0,3,1,2,0,3][i%6]
		leaves.append([start,1.,dye[kind],Color(random.randf(),float(side>0.),random.randf(),1.)])
	drop=ShaderMaterial.new()
	drop.shader=PETAL
	var group:=batch(root,shape.commit(),drop,leaves)
	group.extra_cull_margin=4.

func quality(level:int) -> void:
	var high:=level>0
	if detail==high:return
	detail=high
	if lamp_batch:lamp_batch.mesh=lamp_mesh(detail)
	if bloom_batch:bloom_batch.mesh=blossom(detail)

func mount(world: Node3D,level:=2) -> void:
	quality(level)
	random.seed=64013
	lamps(world)
	preload("res://mithila/space/promise/lampstand.gd").new().mount(self,world)
	strings(world)
	shower(world)

func perform(beat: int,time: float) -> void:
	drop.set_shader_parameter("clock",time-.97 if beat==5 else (12. if beat>5 else -1.))
