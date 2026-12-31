extends RefCounted

# All coordinates here are local to the two recollections. The long road
# is split at the same intervals as the existing foliage batches.
const FLOOR=preload("res://mithila/space/promise/forest_floor.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const UP:=Vector3.UP
const WOOD:=Color("6e432a")
const GOLD:=Color("e1a657")
const POTS:=[Color("b6613e"),Color("a34c33"),Color("c5804f"),Color("794736")]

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

static func urn(g,p:Vector3,r:float,colour:Color) -> void:
	# Wheel thrown clay, including a recessed mouth and slip decoration.
	var shape:=[Vector2(.0,.57),Vector2(.44,.955),Vector2(.86,1.),Vector2(1.26,.83),
		Vector2(1.49,.476),Vector2(1.73,.431),Vector2(1.842,.56),Vector2(1.93,.544)]
	for j in range(1,shape.size()):
		var a:Vector2=shape[j-1]
		var b:Vector2=shape[j]
		var glaze:=GOLD if j==7 else colour.darkened(.236) if j==5 else colour
		g.rod(p+UP*a.x*r,p+UP*b.x*r,r*a.y,r*b.y,glaze,9)
	g.rod(p+UP*1.919*r,p+UP*1.691*r,r*.511,.0,WOOD.darkened(.572),9)
	g.rod(p+UP*1.064*r,p+UP*1.124*r,r*.932,r*.92,GOLD,9)

static func workshop(g,p:Vector3,side:float,index:int) -> void:
	var rail:=Vector3.BACK
	var offset:=Vector3.RIGHT*side
	var foot:=p-offset*2.22+rail*1.443
	var top:=foot+UP*2.11
	var colour:=Color("ad492b") if index%2==0 else Color("766137")
	for s:float in [-1.,1.]:
		var post:=foot+rail*s*1.373
		g.rod(post,post+UP*2.338,.051,.038,WOOD,6)
		g.rod(post+UP*2.06,post+UP*2.167,.063,.063,GOLD,6)
		g.rod(post+UP*.43,post+UP*.476,.056,.057,GOLD,6)
	g.rod(top-rail*1.57,top+rail*1.57,.067,.061,WOOD,7)
	for i in 10:
		var left:=top+rail*(i-5)*.284
		var right:=left+rail*.284
		var rise:=UP*.477+offset*1.441
		var fabric:=colour if i%2 else Color("d7a965")
		g.section(left,right,right+rise,left+rise,fabric,fabric.darkened(.53))
		g.section(left,right,(left+right)*.5-UP*.227,left-UP*.135,fabric.darkened(.16),fabric)
	for h:float in [.344,.75]:
		var ledge:=foot+UP*h+offset*.23
		for i in 5:
			var beam:=ledge+offset*(i-2)*.112
			g.rod(beam-rail*1.301,beam+rail*1.301,.071,.071,WOOD,6)
		for j in 6:
			var r:=.129+.026*sin(index*5.33+j*1.933+h)
			urn(g,ledge+UP*.063+rail*(j-2.5)*.396,r,POTS[(index+j)%4])
	for s:float in [-1.,1.]:
		var post:=foot+offset*.43+rail*1.111*s
		g.rod(post,post+UP*.727,.049,.052,WOOD,6)
	for i in 3:
		var jar:=foot-rail*(1.73+i*.557)+offset*(.18+.31*cos(i*2.14))
		urn(g,jar,.226+.051*cos(i*3.31+index),POTS[(index+i)%4])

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
