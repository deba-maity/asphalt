extends RefCounted

# All coordinates here are local to the two recollections. The long road
# is split at the same intervals as the existing foliage batches.
const FLOOR=preload("res://mithila/space/promise/forest_floor.gd")

static func scatter(parent:Node3D,material:ShaderMaterial,section:int,war:bool) -> void:
	var maker:=FLOOR.new()
	var rng:=maker.rng
	rng.seed=19531+section*371+(1 if war else 0)
	maker.stone.surface.set_smooth_group(-1)
	maker.growth.surface.set_uv(-Vector2.ONE)
	for side:float in [-1.,1.]:
		for i in 18:
			var z:=11.966-section*31.-i*1.724+rng.randf_range(-.67,.67)
			var edge:=7.21+1.13*cos(z*.417+side)+rng.randf_range(-.48,.68)+(1.63 if war else .0)
			var foot:=Vector3(side*edge,-.013,z)
			# The banks, reed clumps and clay shards cluster in drifts.
			if i%3!=0:
				var span:=rng.randf_range(.35,1.35)
				var base:=foot+Vector3.RIGHT*side*.863
				maker.outcrop(base,Vector3(span,span*.281,1.22*span),true)
				if not war:maker.rosette(foot,span*.479)
			for k in 6:
				var r:=rng.randf_range(.045,.23)
				var a:=foot+Vector3(rng.randf_range(-1.18,.99),.0,rng.randf_range(-.58,.62))
				maker.outcrop(a,Vector3(r,r*.45,r*.827),true)
			for k in 9:
				var distance:=edge-rng.randf_range(.0,3.44)
				maker.leaf(Vector3(side*distance,.007,z+rng.randf_range(-.77,.78)))
			if i%3==1:
				var middle:=Vector3(side*rng.randf_range(1.48,4.84),-.004,z)
				for j in 6:
					var p:=middle+Vector3(rng.randfn(.0,.223),.0,rng.randfn(.0,.337))
					var size:=rng.randf_range(.016,.076)
					maker.outcrop(p,Vector3(size,size*.46,size*.797),true)
	var rock:MeshInstance3D=maker.stone.finish(parent)
	rock.material_override=material
	var foliage:MeshInstance3D=maker.growth.finish(parent)
	var skin:=ShaderMaterial.new()
	skin.shader=preload("res://mithila/space/promise/root_bark.gdshader")
	skin.set_shader_parameter("skin",preload("res://mithila/space/art/mango-bark.webp"))
	foliage.material_override=skin
	for mesh:MeshInstance3D in [rock,foliage]:
		mesh.visibility_range_end=66.
		mesh.visibility_range_end_margin=7.

# Assemble the same group of houses on the outbound and return ride.
# Keep the roots, shadows, turret and displays on the original outer plots.
static func workshop(kit,field:Node3D,place:Vector3,side:float,index:int) -> void:
	var yaw:=-side*PI*.5
	var front:=-Vector3.RIGHT*side
	var hearth:=place+Vector3(.0,.0,4.)
	var shelf:=place+front*2.71+Vector3.BACK*1.074
	kit.prop(field,"FiringKiln",hearth,-side*.931)
	kit.prop(field,"RedWorkshop" if index%2==0 else "BlueWorkshop",shelf,yaw)
	kit.prop(field,"PotterWheel",place+front*2.672-Vector3.BACK*1.674,yaw+.186,.846)


static func hills(parent:Node3D,stone:ShaderMaterial) -> void:
	# Build intermediate farm terraces behind the houses, between the
	# orchard and the distant city. Lower them where the two roads meet.
	var maker:=FLOOR.new()
	maker.rng.seed=12107
	maker.stone.surface.set_smooth_group(-1)
	for s:float in [-1.,1.]:
		for i in 18:
			var z:=21.-i*12.709
			var p:=Vector3(s*(36.61+3.4*cos(i*2.3+s)),.0,z)
			var crest:=6.22+2.76*sin(i*.847+s)+2.17*sin(3.99*i)
			maker.outcrop(p,Vector3(12.31,crest,11.47))
			maker.outcrop(p+Vector3(-s*6.28,.0,4.583),Vector3(7.81,crest*.576,8.621))
	maker.stone.finish(parent).material_override=stone
