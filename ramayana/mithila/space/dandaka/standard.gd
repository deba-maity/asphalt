extends RefCounted
# A guide to the three divisions. The pole, cloth and golden finial share
# one pivot at the foot so the standard falls with its bearer.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const DYE:=[Vector3(.827,.19,.089),Vector3(.083,.45,.509),Vector3(.504,.182,.509)]
const COPPER:=Color("cf893c")
const GOLD:=Color("f5c96e")
const POLE:=Color("683819")
const BIND:=Vector3(.0,3.18,.0)

static func make(w,parent:Node3D,j:int) -> Node3D:
	var pivot:=Node3D.new()
	parent.add_child(pivot)
	pivot.name="Standard"+str(j+1)
	var g:=FORM.new()
	g.rod(Vector3.ZERO,Vector3.UP*3.69,.048,.031,POLE,8)
	for y in [1.327,1.43,2.563,2.651,3.583,3.631]:
		g.rod(Vector3.UP*y,Vector3.UP*(y+.041),.057,.057,GOLD,9)
	g.oval(Vector3.UP*3.747,Vector3(.106,.148,.106),COPPER,7)
	g.rod(Vector3.UP*3.838,Vector3.UP*4.133,.074,.001,GOLD,9)
	var pole:=g.finish(pivot)
	var edge:=ShaderMaterial.new()
	edge.shader=preload("res://mithila/space/dandaka/emboss.gdshader")
	edge.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	edge.set_shader_parameter("dusk",w.view.pigments.sunset)
	pole.material_override=edge
	var sheet:=SurfaceTool.new()
	sheet.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in 19:
		for y in 8:
			for step:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
				var uv:=(Vector2(x,y)+step)/Vector2(19.,8.)
				var tail:=minf(1.,(1.-absf(uv.y*2.-1.))*1.06)*smoothstep(.69,1.,uv.x)
				sheet.set_uv(uv)
				sheet.add_vertex(BIND+Vector3(.02+uv.x*1.781-tail*.452,(.5-uv.y)*.918,.0))
	sheet.generate_normals()
	sheet.index()
	var pennon:=MeshInstance3D.new()
	pennon.mesh=sheet.commit()
	var fabric:=ShaderMaterial.new()
	fabric.shader=preload("res://mithila/space/dandaka/pennon.gdshader")
	fabric.set_shader_parameter("silk",DYE[j%3])
	fabric.set_shader_parameter("offset",j*2.479)
	fabric.set_shader_parameter("dusk",w.view.pigments.sunset)
	pennon.material_override=fabric
	pennon.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(pennon)
	return pivot
