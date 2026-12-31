extends RefCounted
# Build two fixed surfaces with the existing ford materials. No new textures,
# physics shapes, per-frame scatter, or changes to the encounter's random stream.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const ROOTS=preload("res://mithila/space/promise/woodland_roots.gd")
const UP:=Vector3.UP
var stone:=FORM.new()
var growth:=FORM.new()
var rng:=RandomNumberGenerator.new()

func build(district,field) -> void:
	rng.seed=47031
	stone.surface.set_smooth_group(-1)
	growth.surface.set_uv(-Vector2.ONE)
	# Recess the high ground beyond the camera's orbit. Leave a view to
	# the bright, misty far bank between the two sides of the broken ridge.
	for side:float in [-1.,1.]:
		for i in 10:
			var z:=48.+i*3.93+side*1.3
			var crest:=2.6+1.52*sin(i*1.13+side)+rng.randf()
			var p:=Vector3(side*(16.5+1.3*cos(i*1.36)),.0,z)
			outcrop(p,Vector3(2.86,crest,3.17))
			outcrop(p+Vector3(-side*2.1,.0,1.08),Vector3(1.36,crest*.46,2.04))
		for i in 4:
			var p:=Vector3(1.6+side*(5.7+i*4.06),.0,44.+i*1.07+side)
			var h:=1.33+sin(i*.78)*3.91+(1.-side)*.81
			outcrop(p,Vector3(2.9,h,3.28))
			outcrop(p+Vector3(-1.43,.0,3.12),Vector3(2.03,h*.52,1.71))
		# Fallen scree breaks up the junction of the high scarp and the ford.
		for i in 17:
			var x:=side*(2.4+.76*i)+1.62
			var z:=47.14+side+sin(i*.77)+i*.262
			var size:=rng.randf_range(.28,1.03)
			var base:=Vector3(x,.0,z)
			outcrop(base,Vector3(size,size*rng.randf_range(.31,1.18),size*.87),true)
			rosette(base+Vector3(.27,.0,size*.77),size*.89)
			rosette(base+Vector3(-.36,.0,size),size*.65)
		for i in 25:
			var at:=Vector3(side*rng.randf_range(7.95,10.7),-.012,rng.randf_range(50.,81.))
			rosette(at,rng.randf_range(.44,1.14))
	# The snapped trunk hangs to the left of the gap, behind the playable
	# clearing. Rope roots straighten under gravity once clear of the limb.
	var trunk:=[Vector3(-12.,-.45,48.8),Vector3(-10.4,3.72,48.),
		Vector3(-8.73,5.34,47.2),Vector3(-6.41,5.13,47.49),
		Vector3(-3.34,4.14,47.1),Vector3(.59,4.01,46.2)]
	ROOTS.bent(growth,trunk,.94,.13,ROOTS.OLD)
	ROOTS.bent(growth,[trunk[4],Vector3(-1.68,4.73,46.87),Vector3(-.97,5.11,46.36),
		Vector3(1.23,5.36,46.77)],.31,.046,ROOTS.OLD)
	for i in 15:
		var a:Vector3=trunk[3+i%2]
		var b:Vector3=trunk[4+i%2]
		var p:=a.lerp(b,rng.randf())
		var drop:=rng.randf_range(.74,2.31)
		var slack:=rng.randf_range(-.39,.42)
		var end:=p+Vector3(slack,-drop,.12)
		var bend:=p+Vector3(-slack,-.65,.24)
		ROOTS.bent(growth,[p,bend,end],.05,.008,ROOTS.OLD)
		for j in 10:
			var t:=j*.1
			var stem:=p.lerp(bend,t).lerp(bend.lerp(end,t),t)
			var edge:=Vector3(.19 if j%2 else -.19,-.074,.084)
			var shade:=Color("49522b").lerp(Color("99a44a"),rng.randf())
			growth.section(stem,stem+edge*.46+UP*.061,stem+edge-UP*.145,stem+edge*.34-UP*.148,shade.darkened(.39),shade)
		rosette(p+UP*.11,.61)
	for p:Vector2 in [field.FORK,field.SUPPORTS[0],field.SUPPORTS[1],field.LOG.get_center()]:
		for i in 7:
			var radial:=Vector3(cos(i*2.4),0.,sin(i*2.4))
			var pos:=Vector3(p.x,-.012,p.y)+radial*rng.randf_range(.28,.68)
			if not field.BOUGH.has_point(Vector2(pos.x,pos.z)):
				rosette(pos,rng.randf_range(.19,.46))
	# Ground litter survives the two breakable trees being knocked down.
	for i in 122:
		var z:=rng.randf_range(54.,80.)
		var x:=rng.randf_range(1.21,7.84)*(-1. if i%2 else 1.)
		var pos:=Vector3(x,.0,z)
		if absf(x)>4.6 and i%3==0:rosette(pos,rng.randf_range(.17,.46))
		for j in 5:
			var p:=pos+Vector3(rng.randfn(.0,.48),.0,rng.randfn(.0,.42))
			if j==0:
				var r:=rng.randf_range(.035,.167)
				outcrop(p,Vector3(r,r*.42,r*.7),true)
			else:leaf(p)
	stone.finish(district.root).material_override=district.stone
	var bark:=ShaderMaterial.new()
	bark.shader=preload("res://mithila/space/promise/root_bark.gdshader")
	bark.set_shader_parameter("skin",preload("res://mithila/space/art/mango-bark.webp"))
	growth.finish(district.root).material_override=bark

func outcrop(p:Vector3,span:Vector3,pebble:=false) -> void:
	var n:=5 if pebble else 9
	var last:=PackedVector3Array()
	var angle:=rng.randf_range(.0,TAU)
	var slant:=rng.randf_range(-.17,.17)
	var foot:=Color(.2,.37,.62)
	var lip:=Color(.66,.9,.13)
	var seam:=rng.randf_range(.24,.59)
	var rings:=[Vector2(-.25,1.),Vector2(.7,.84),Vector2(1.,.37)] if pebble else [
		Vector2(-.11,1.),Vector2(seam-.11,.96),Vector2(seam,.83),Vector2(seam+.066,.9),
		Vector2(.84,.83),Vector2(.97,.66),Vector2(1.,.51)]
	for k in rings.size():
		var ring:=PackedVector3Array()
		var profile:Vector2=rings[k]
		for i in n:
			var a:=angle+TAU*i/n
			var r:=profile.y*(1.+.13*sin(i*3.19+angle)+rng.randf_range(-.063,.063))
			var y:=profile.x*(1.+slant*cos(a)+.083*sin(a*3.+angle)+.02*cos(i+k))
			ring.append(p+span*Vector3(cos(a)*r+slant*y,y,sin(a)*r))
		if k>0:
			for i in n:
				var j:=(i+1)%n
				var tone:=lip.darkened(rng.randf_range(.0,.16))
				var top:=foot if k==2 and not pebble else tone
				stone.section(last[i],last[j],ring[j],ring[i],foot if k==1 or k==3 else tone,top)
		last=ring
	for i in n:
		stone.surface.set_color(lip)
		stone.surface.add_vertex(last[i])
		stone.surface.add_vertex(last[(i+1)%n])
		stone.surface.add_vertex(p+UP*span.y)

# Each spear has a raised central rib, a bent tip and a shaded underside.
func rosette(p:Vector3,size:float) -> void:
	var phase:=rng.randf_range(.0,TAU)
	for i in 11:
		var a:=phase+i*2.4
		var axis:=Vector3(cos(a),.0,sin(a))
		var length:=size*rng.randf_range(.68,1.15)
		var spread:=.34+.054*i
		var tip:=p+length*(axis*spread+UP*(1.02-.082*i))
		var mid:=p.lerp(tip,.54)+UP*(length*.28)
		var half:=axis.cross(UP)*length*.083
		var spine:=mid+UP*.038*length
		var green:=Color("49642e").lerp(Color("91a13a"),rng.randf()*.81)
		var dark:=green.darkened(.51)
		for side:float in [-1.,1.]:
			var edge:=mid+half*side
			var tint:=green.darkened(.14 if side>0 else .0)
			growth.section(p,p.lerp(edge,.41)+half*side*.23,edge,spine,dark,tint)
			growth.section(spine,edge,tip.lerp(edge,.29)+half*side*.27,tip,tint,green.lightened(.095))

func leaf(p:Vector3) -> void:
	var a:=rng.randf_range(.0,TAU)
	var axis:=Vector3(cos(a),.0,sin(a))*rng.randf_range(.05,.143)
	var fold:=axis.cross(UP)*.39
	var tint:=Color("c59943").lerp(Color("95421e"),rng.randf())
	var mid:=p+UP*.026
	growth.section(p-axis,mid,p+axis+UP*.013,p-fold+UP*.009,tint,tint.darkened(.26))
	growth.section(p-axis,p+fold+UP*.018,p+axis+UP*.013,mid,tint,tint.lightened(.09))
