extends RefCounted
# Two unequal sprigs tucked behind Malini's ears. The buds sit on the
# combed part of her hair, above the swinging drops and the mobile braid.
# The same pigment channels as the hair flowers in the bridal jewellery.
const GOLD:=0
const JASMINE:=4
const LEAF:=5
const ROSE:=6
var petals:=SurfaceTool.new()
var count:=0

func petal(root:Vector3,along:Vector3,out:Vector3,size:float,kind:int) -> void:
	var across:=out.cross(along).normalized()
	var half_width:=.254 if kind==LEAF else .412
	for j in 5:
		var t:=j*.25
		var radius:=.063+sin(PI*t)*(.67+.54*t)
		var rise:=t*(.627-.385*t)
		var centre:=root+size*(along*t+out*rise)
		for k in 4:
			var w:=k*(2./3.)-1.
			var fold:float=radius*w
			var point:=centre+size*(half_width*fold*across+out*.091*fold*fold)
			var normal:Vector3=(out-(.627-.77*t)*along-across*.43*fold).normalized()
			petals.set_normal(normal)
			petals.set_color(Color(.48+.484*t-.097*absf(w),.0,.0))
			petals.set_uv(Vector2(.5+.5*w,-float(kind)-t*.22))
			petals.add_vertex(point)
			if k!=0 and j!=0:
				var a:=count-5
				for vertex in [a,a+1,a+4,a+1,a+5,a+4]:
					petals.add_index(vertex)
			count+=1

func bud(root:Vector3,axis:Vector3,scale:float,colour:int,angle:float) -> void:
	var normal:=axis.normalized()
	var up:=Vector3.UP.slide(normal).normalized()
	var leaves:=3 if colour==ROSE else 2
	for i in leaves:
		var direction:=up.rotated(normal,angle+.4+i*TAU/leaves)
		petal(root-normal*.0021,direction,normal,scale*1.44,LEAF)
	for i in 7:
		var direction:=up.rotated(normal,angle+i*TAU/7.)
		petal(root,direction,normal,scale*(1.+.11*sin(i*7.72)),colour)
	for i in 5:
		var direction:=up.rotated(normal,angle+.227+i*TAU/5.)
		petal(root+normal*(scale*.23),direction,normal,scale*.607,colour)
	for i in 3:
		petal(root+normal*(scale*.39),up.rotated(normal,angle+i*TAU/3.),normal,scale*.28,GOLD)

func pin(head:MeshInstance3D) -> void:
	petals.begin(Mesh.PRIMITIVE_TRIANGLES)
	bud(Vector3(-.081,.105,.011),Vector3(-1.,.16,.55),.0145,ROSE,.42)
	bud(Vector3(-.079,.12,-.001),Vector3(-1.,.38,.21),.0093,JASMINE,1.78)
	bud(Vector3(-.083,.094,-.003),Vector3(-1.,-.27,.36),.0086,JASMINE,.71)
	bud(Vector3(-.079,.103,-.018),Vector3(-1.,.17,-.26),.0074,JASMINE,.014)
	bud(Vector3(.083,.096,.002),Vector3(1.,.21,.23),.0102,JASMINE,1.04)
	bud(Vector3(.079,.107,-.013),Vector3(1.,.29,-.14),.0078,JASMINE,.27)
	var comb:=MeshInstance3D.new()
	comb.name="Jasmine"
	comb.mesh=petals.commit()
	comb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pigment:=ShaderMaterial.new()
	pigment.shader=preload("res://mithila/space/road_portrait.gdshader")
	pigment.set_shader_parameter("set_stones",true)
	pigment.set_shader_parameter("plait_flowers",true)
	comb.material_override=pigment
	head.add_child(comb)
