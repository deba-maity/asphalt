extends MeshInstance3D

const MOTION:=preload("res://scripts/ceremonial_bow.gd")

func support(tool: SurfaceTool,at: Vector3,profile: Array) -> void:
	for ring in range(profile.size()-1):
		for facet in 16:
			var a:=TAU*facet/16.
			var b:=TAU*(facet+1)/16.
			for corner in [[ring,a],[ring+1,b],[ring,b],[ring,a],[ring+1,a],[ring+1,b]]:
				var row: Vector2=profile[corner[0]]
				var angle: float=corner[1]
				var outward:=Vector3(cos(angle),0,sin(angle))
				tool.set_normal((outward+Vector3.UP*.10).normalized())
				tool.set_uv(Vector2(angle/TAU,row.y*2.))
				tool.add_vertex(at+outward*row.x+Vector3.UP*row.y)

func build(stave,rig: Skeleton3D) -> void:
	var cedar:=StandardMaterial3D.new()
	cedar.albedo_color=Color("945035")
	cedar.albedo_texture=preload("res://actors/bow-grip.webp")
	cedar.roughness=.69
	var inlay:=StandardMaterial3D.new()
	inlay.albedo_color=Color("e8ad50")
	inlay.metallic=.51
	inlay.roughness=.43
	var wood:=SurfaceTool.new()
	var gold:=SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	gold.begin(Mesh.PRIMITIVE_TRIANGLES)
	wood.set_material(cedar)
	gold.set_material(inlay)
	for sign_y in [1.,-1.]:
		var notch:=to_local(rig.to_global(MOTION.REST+MOTION.orientation(0.)*stave.curve(.53,sign_y,0.)))
		var h:=notch.y-.020
		var base:=Vector3(notch.x,0.,notch.z)
		support(wood,base,[Vector2(.127,.002),Vector2(.133,.027),Vector2(.089,.061),Vector2(.063,.090),
			Vector2(.046,.120),Vector2(.032,h-.105),Vector2(.058,h-.072),Vector2(.073,h-.055),Vector2(.040,h-.011),Vector2(.001,h)])
		support(gold,base,[Vector2(.133,.017),Vector2(.135,.024),Vector2(.13,.030)])
		support(gold,base,[Vector2(.045,h-.088),Vector2(.059,h-.076),Vector2(.059,h-.07)])
		for side in [-1.,1.]:
			var arm:=base+Vector3(0,h-.056,side*.040)
			support(gold,arm,[Vector2(.021,0),Vector2(.019,.040),Vector2(.015,.069),Vector2(.002,.075)])
	wood.index()
	gold.index()
	var result:=wood.commit()
	gold.commit(result)
	mesh=result
	name="CarvedBowRest"
