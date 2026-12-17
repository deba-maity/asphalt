extends RefCounted

# The stair offsets match the three stone blocks and the bronze support
# in SacredFireCourt. Each moulding wraps all four sides in a single mesh.
const STONE:=0
const TRIM:=1
const RECESS:=2
const LEAVES:=3
const HEARTS:=4
const BEADS:=5
const BRONZE:=6

func course(tool:SurfaceTool,strip:Array,marks:float) -> void:
	for k in range(1,strip.size()):
		var a:Vector3=strip[k-1]
		var b:Vector3=strip[k]
		var material:=b.z
		var direction:=Vector3(.0,a.x-b.x,b.y-a.y).normalized()
		for side in 4:
			var turn:=Basis(Vector3.UP,side*PI*.5)
			for i in [0,1,2,2,1,3]:
				var step:=a if i<2 else b
				var u:=float(i%2)
				var local:=Vector3((2.*u-1.)*step.x,step.y,step.x)
				tool.set_normal(turn*direction)
				tool.set_uv(Vector2(u*marks,.0 if i<2 else 1.))
				tool.set_uv2(Vector2(material,step.y))
				tool.add_vertex(turn*local)

func build(root:Node3D,bark:Texture2D,centre:Vector3) -> void:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	course(tool,[
		Vector3(.558,.006,STONE),Vector3(.558,.027,RECESS),
		Vector3(.551,.034,TRIM),Vector3(.544,.037,STONE),
		Vector3(.544,.113,LEAVES),Vector3(.550,.118,RECESS),
		Vector3(.554,.122,TRIM),Vector3(.554,.139,BEADS),
		Vector3(.547,.151,TRIM),Vector3(.543,.154,STONE),
		Vector3(.462,.154,STONE)],13.)
	course(tool,[
		Vector3(.477,.154,STONE),Vector3(.477,.166,RECESS),
		Vector3(.473,.170,TRIM),Vector3(.464,.172,STONE),
		Vector3(.464,.258,HEARTS),Vector3(.469,.259,RECESS),
		Vector3(.473,.266,TRIM),Vector3(.473,.274,STONE),
		Vector3(.468,.285,TRIM),Vector3(.464,.293,BRONZE),
		Vector3(.412,.293,STONE)],9.)
	course(tool,[
		Vector3(.424,.293,STONE),Vector3(.424,.305,RECESS),
		Vector3(.416,.312,TRIM),Vector3(.415,.349,LEAVES),
		Vector3(.422,.354,RECESS),Vector3(.421,.367,BRONZE),
		Vector3(.416,.373,TRIM),Vector3(.342,.373,STONE)],17.)
	course(tool,[
		Vector3(.362,.373,BRONZE),Vector3(.362,.386,RECESS),
		Vector3(.354,.393,BRONZE),Vector3(.354,.411,BEADS),
		Vector3(.351,.418,TRIM),Vector3(.328,.418,BRONZE)],11.)
	tool.index()
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://mithila/space/promise/altar.gdshader")
	ink.set_shader_parameter("grain",bark)
	var base:=MeshInstance3D.new()
	base.mesh=tool.commit()
	base.position=centre
	base.material_override=ink
	base.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(base)
