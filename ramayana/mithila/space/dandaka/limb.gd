extends RefCounted
# Draw bark on the length of each branch. The same grain curls round
# a fork, its trailing twigs and the trunk washed against the riverbank.
const LEAF:=[Color("31591c"),Color("4f742c"),Color("698936"),Color("355628")]
var surface:=SurfaceTool.new()
var rng:=RandomNumberGenerator.new()

func _init() -> void:
	rng.seed=39817
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func finish(parent:Node3D,at:Vector3) -> MeshInstance3D:
	var bark:=ShaderMaterial.new()
	bark.shader=preload("res://mithila/space/dandaka/fig.gdshader")
	bark.set_shader_parameter("bark",preload("res://mithila/space/art/mango-bark.webp"))
	var node:=MeshInstance3D.new()
	surface.index()
	surface.generate_normals()
	node.mesh=surface.commit()
	node.material_override=bark
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position=at
	return node

func vertex(p:Vector3,uv:Vector2,pigment:Color) -> void:
	surface.set_color(pigment)
	surface.set_uv(uv)
	surface.add_vertex(p)

func limb(places:Array,radii:Array,bark:Color,steps:=17) -> void:
	var up:=Vector3.FORWARD
	var path:=.0
	var prior:=PackedVector3Array()
	var ink:Color=bark
	ink.a=.0
	var twist:=rng.randf_range(.0,PI)
	var grain:=rng.randf_range(.0,10.)
	var offset:=.0
	for j in places.size():
		var point:Vector3=places[j]
		var direction:Vector3=(places[mini(j+1,places.size()-1)]-places[maxi(j-1,0)]).normalized()
		var side:=up.cross(direction).normalized()
		if side.length_squared()<.34:side=Vector3.UP.cross(direction).normalized()
		up=direction.cross(side).normalized()
		var ring:=PackedVector3Array()
		if j>0:path+=point.distance_to(places[j-1])
		for k in steps:
			var angle:=TAU*k/steps
			var ray:=side*cos(angle)+up*sin(angle)
			var radius:float=radii[j]*(1.+.074*sin(3.*angle+twist)+.078*cos(angle*6.+path)+.043*sin(angle*11.-path*.47))
			ring.append(point+ray*radius)
		if j>0:
			for k in steps:
				var n:=(k+1)%steps
				var u:=grain+float(k)/steps
				var v:=grain+float(k+1)/steps
				var p:=prior[k]
				var q:=prior[n]
				var r:=ring[k]
				var s:=ring[n]
				vertex(p,Vector2(u,offset),ink)
				vertex(r,Vector2(u,path*.437),ink)
				vertex(q,Vector2(v,offset),ink)
				vertex(q,Vector2(v,offset),ink)
				vertex(r,Vector2(u,path*.437),ink)
				vertex(s,Vector2(v,path*.437),ink)
		prior=ring
		offset=path*.437

func leaves(p:Vector3,count:=19,scale:=1.) -> void:
	for j in count:
		var a:=rng.randf()*TAU
		var out:=Vector3(cos(a),rng.randf_range(-1.24,.4),sin(a)).normalized()
		var width:=out.cross(Vector3.UP).normalized()
		var origin:=p+out*scale*rng.randf_range(.0,.147)
		var size:=scale*rng.randf_range(.117,.311)
		var tail:=origin+out*size-Vector3.UP*size*.31
		var middle:=origin.lerp(tail,.41)+Vector3.UP*size*.18
		var tone:Color=LEAF[rng.randi_range(0,3)]
		for s in [-1.,1.]:
			var edge:Vector3=middle+width*s*size*.24-Vector3.UP*size*.092
			vertex(origin,Vector2(.5,.0),tone)
			vertex(middle,Vector2(.5,.47),tone)
			vertex(edge,Vector2(.5+.5*s,.47),tone)
			vertex(edge,Vector2(.5+.5*s,.47),tone)
			vertex(middle,Vector2(.5,.47),tone)
			vertex(tail,Vector2(.5,1.),tone)

func tendrils(p:Vector3,span:float,count:int) -> void:
	for j in count:
		var origin:=p+Vector3(rng.randf_range(-.23,.23),.032,rng.randf_range(-.19,.19))
		var size:=rng.randf_range(span*.32,span)
		var points:=[]
		var radius:=[]
		for k in 9:
			var step:=k/8.
			var point:=origin+Vector3(.062*sin(5.71*step+j),-size*step,.048*sin(4.36*step+j))
			points.append(point)
			radius.append(.023-.019*step)
			if k>3 and j%3==0:leaves(point,4,.316)
		limb(points,radius,Color("755531"),6)
