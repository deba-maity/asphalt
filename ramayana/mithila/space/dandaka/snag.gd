extends RefCounted
# A backed-up channel below the crossing. Two outside coils hold the roots
# clear of the current. Free each end before taking the stone by the bank.
const TREE=preload("res://mithila/space/dandaka/limb.gd")
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const BIRD=preload("res://mithila/space/dandaka/kingfisher.gd")
const RAIN=preload("res://mithila/space/dandaka/rainroad.gd")
const CENTRE:=Vector3(-.281,.526,-24.)
const KNOTS:=[Vector3(-3.811,.22,.1),Vector3(3.747,.091,-.10),Vector3(-.183,-.031,.132)]
const RADII:=[.568,.339,.467]
const POSTS:=[Vector3(-3.961,1.531,.028),Vector3(2.318,1.747,.196),Vector3(-.181,1.221,.851)]
const SPAN:=2.56
var w
var root:Node3D
var pool:MeshInstance3D
var waves:ShaderMaterial
var tree:Node3D
var wing:=BIRD.new()
var ties:Array[MeshInstance3D]=[]
var ends:Array[MeshInstance3D]=[]
var rocks:Array[Node3D]=[]
var wash:MultiMesh
var cut:=0
var timed:=.0
var age:=.0
var flight:=-1.
var ready:=false
var origin:=Vector3.ZERO
var angle:=.0
var turn:=.0
var drenched:=false
var clicked:=false
var released:=false
var fork:MeshInstance3D
var lifted:=.0

func bank() -> void:
	w.district.scenery.prop(root,"SnagBank",Vector3.ZERO)
	var water:=SurfaceTool.new()
	water.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 39:
		for k in 13:
			for off:Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ONE,Vector2.DOWN,Vector2.ZERO]:
				var sx:=(j+off.x)/39.
				var sz:=(k+off.y)/13.
				var wide:=smoothstep(.0,.273,sx)*(1.-smoothstep(.643,1.,sx))
				var x:=lerpf(-14.72,14.21,sx)
				var z:=(sz-.5)*(.16+(6.471+.45*sin(1.516*x))*wide)-24.274+.42*sin(.348*x)
				var y:=.057-.15*(1.-smoothstep(.0,.13,minf(sz,1.-sz)))
				water.add_vertex(Vector3(x,y,z))
	water.index()
	water.generate_normals()
	pool=MeshInstance3D.new()
	root.add_child(pool)
	pool.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.mesh=water.commit()
	waves=w.district.water.duplicate()
	waves.shader=preload("res://mithila/space/kosala/river.gdshader")
	waves.set_shader_parameter("banks",Vector2(-27.6,-20.861))
	waves.set_shader_parameter("wilderness",true)
	waves.set_shader_parameter("cover_map",w.district.ground.get_shader_parameter("shade"))
	waves.set_shader_parameter("hills",w.district.HILLS)
	waves.set_shader_parameter("heavens",w.district.heavens)
	waves.set_shader_parameter("cloud_depth",w.district.cloud_depth)
	waves.set_shader_parameter("swell",preload("res://mithila/space/art/kosala-water-normal.webp"))
	waves.set_shader_parameter("dusk",w.view.pigments.sunset)
	waves.set_shader_parameter("flow",-1.73)
	pool.material_override=waves
	for i in 3:
		var at:Vector3=[Vector3(.496,-.187,-21.613),Vector3(-.291,-.144,-20.68),Vector3(1.042,-.189,-20.351)][i]
		var rock:MeshInstance3D=w.district.object("Rock",at)
		rock.scale=Vector3(1.221,.36,.933)
		rock.rotation.y=.487+i*1.634
		rocks.append(rock)
	var material:=FORM.new()
	for j in 5:
		var p:=Vector3(.21*j-.24,.0,.172*sin(2.381*j))
		material.oval(p,Vector3(.161+j*.013,.011,.023),Color("95b0a9"),4)
	var mesh:=material.finish(root)
	var foam:=MultiMeshInstance3D.new()
	root.add_child(foam)
	foam.material_override=mesh.material_override
	foam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	foam.custom_aabb=AABB(Vector3(-13.,.0,-29.),Vector3(26.,2.,9.))
	wash=MultiMesh.new()
	wash.mesh=mesh.mesh
	wash.transform_format=MultiMesh.TRANSFORM_3D
	wash.instance_count=31
	foam.multimesh=wash
	mesh.queue_free()

func wood() -> void:
	var bark:=TREE.new()
	var elm:=Color("66422b")
	var dry:=Color("735536")
	bark.limb([Vector3(-5.671,.143,.276),Vector3(-4.772,.28,.232),KNOTS[0],
		Vector3(-2.22,.174,.176),KNOTS[2],Vector3(1.571,.028,.014),KNOTS[1],
		Vector3(4.617,.253,-.29),Vector3(5.317,.146,-.34),Vector3(6.81,.07,-.181)],
		[.033,.584,.518,.471,.443,.397,.299,.204,.086,.024],elm,28)
	for i in 12:
		var a:=float(i)*TAU/12.
		var p:=Vector3(-4.771,.26,.214)
		var ray:=Vector3(.0,cos(a),sin(a))
		var end:=p+ray*(1.051+.331*sin(i*1.816))+Vector3.LEFT*(1.412+.29*cos(i))
		bark.limb([p,p+ray*.461+Vector3.LEFT*.226,p+ray*.917+Vector3.LEFT*.652,end,
			end+Vector3.LEFT*.368+ray*.041],[.26,.23,.136,.053,.011],dry,11)
	for i in 3:
		var tip:Vector3=POSTS[i]-Vector3.UP*.024
		var start:=Vector3(1.411,.0,.0) if i==2 else Vector3(-4.575,.157,.081) if i==0 else Vector3(3.641,.126,-.3)
		var fork:=start.lerp(tip,.61)-Vector3.RIGHT*.463
		bark.limb([start,start.lerp(fork,.5),fork,tip-Vector3(.267,.041,.0),tip,tip+Vector3(.427,-.029,.061)],
			[.251,.181,.106,.057,.041,.027],elm,14)
		var cane:=fork+Vector3(-.527,.486,-.463)
		bark.limb([fork,cane,cane+Vector3(.248,.209,.0)],[.043,.027,.009],dry,8)
		bark.leaves(cane,13,.941)
		bark.leaves(tip+Vector3(.517,-.021,.061),11,.743)
		bark.tendrils(cane,.839,3)
	for i in 4:
		var p:=Vector3(4.851+i*.434,.211,-.26)
		var q:=p+Vector3(.627,.527,.672*cos(i*.89))
		bark.limb([p,p.lerp(q,.416),q],[.084,.052,.017],elm,11)
		bark.leaves(q,21,.833)
	bark.finish(tree,Vector3.ZERO)

func bind_vine(j:int) -> void:
	var g:=FORM.new()
	var tip:=FORM.new()
	var radius:float=RADII[j]
	var color:=Color("b87e38")
	for i in 56:
		var f:=i/56.
		var angle:=f*TAU*3.
		var ray:=Vector3(.0,cos(angle),sin(angle))
		var next:=angle+3.*TAU/56.
		var p:=ray*radius+Vector3.RIGHT*(f-.5)*.251
		var q:=Vector3(.0,cos(next),sin(next))*radius+Vector3.RIGHT*(f+1./56.-.5)*.251
		g.rod(p,q,.038,.034,color if i%2 else Color("e3aa54"),8)
	var front:=Vector3(.0,.0,radius)
	g.rod(front+Vector3.LEFT*.17,front+Vector3.RIGHT*.188,.052,.057,Color("e0ba62"),8)
	for i in 5:
		var x:=(i-2)*.046
		g.rod(front+Vector3(x,-.091,-.013),front+Vector3(x,.091,.031),.033,.029,Color("dbae55") if i%2 else color)
	for side in [-1.,1.]:
		var p:=front+Vector3(.033*side,.04,.012)
		for knot in 17:
			var u:=(knot+1.)/17.
			var next:=front+Vector3(side*(.31*u+.18*sin(6.671*u)),-.859*u,u*.581)
			tip.rod(p,next,.032-u*.012,.028-u*.012,Color("805931") if knot%2 else Color("9d7138"))
			p=next
	ties.append(g.finish(tree,KNOTS[j]))
	ends.append(tip.finish(tree,KNOTS[j]))

func build(walk) -> void:
	w=walk
	root=w.props.bundle(w.props.root,Vector3.ZERO)
	tree=w.props.bundle(root,CENTRE)
	bank()
	wood()
	for j in 3:bind_vine(j)
	wing.build(w,root)
	wing.root.position=CENTRE+POSTS[1]
	wing.root.rotation.y=-.974
	fork=RAIN.landing(w,root)
	if w.leg>4:
		lifted=1.6
		fork.basis=RAIN.lifted(lifted)

func update_leg() -> void:
	tree.visible=w.leg<=3
	wing.root.visible=w.leg<=4
	if w.leg<=4:
		lifted=.0
		fork.basis=Basis.IDENTITY
	if w.leg==4:
		wing.root.position=Vector3(-25.191,1.144,-57.06)
		wing.root.rotation.y=-.571
	if w.leg>3:pool.position.y=-.071

func ripples(dt:float) -> void:
	age+=dt
	waves.set_shader_parameter("clock",age)
	for j in wash.instance_count:
		var x:=9.-fposmod(j*1.321+age*(1.884+.413*cos(j)),18.)
		var z:=-24.241+1.806*sin(j*1.643)+.376*sin(.412*x)
		var place:=Vector3(x,.069+.007*cos(age*2.7+j)+pool.position.y,z)
		wash.set_instance_transform(j,Transform3D(Basis(Vector3.UP,.161*cos(1.4*age+j)),place))

func lens(f:float) -> Array:
	var at:=wing.face.global_position-Vector3.UP*.064
	return [at+Vector3(-.465+f*.379,.075,.896+f*.087),at,32.,0]

func mark(index:int) -> Vector3:
	var i:=mini(index,2)
	return tree.to_global(KNOTS[i]+Vector3.BACK*RADII[i])

func perched() -> bool:return cut==2 and not clicked

func opening() -> bool:
	if perched():return false
	if cut==0:return true
	if cut==1:return timed>.874
	return ready

func tap(a) -> void:
	if not perched():return
	clicked=true
	origin=wing.root.position
	flight=.0
	w.foley.play("timber",-11.)
	w.director.audio.effect("promise-chirp2",-12.,1.074)
	a.pinned_aim=false
	a.note("She’s moving off the line.",.843)

func sever(i:int) -> void:
	cut=i+1
	timed=.0
	angle=tree.rotation.y
	turn=tree.rotation.z
	ties[i].hide()
	w.impact("splinter",-13.,1.67-.123*i)
	w.foley.play("wade",-14.)
	if i==0:
		flight=.0
		origin=wing.root.position
		w.director.audio.effect("promise-chirp0",-13.,.96)
	if i==2:released=true

func move_bird(dt:float) -> void:
	var perch:int=1 if cut==0 else 2 if not clicked else 0
	var goal:=tree.to_global(POSTS[perch])
	var flap:=.0
	if flight>=.0:
		flight+=dt
		var progress:=minf(1.,flight/(1.339 if clicked else 1.213))
		var h:=smoothstep(.0,1.,progress)
		var arc:=Vector3(.0,1.03+progress*.287,.819)
		wing.root.position=origin.lerp(goal,h)+arc*sin(progress*PI)
		wing.root.rotation.y=rotate_toward(wing.root.rotation.y,-1.42,dt*4.041)
		flap=smoothstep(.0,.109,progress)*(1.-smoothstep(.786,1.,progress))
		if progress>=1.:
			flight=-1.
			if clicked:ready=true
	else:
		wing.root.position=goal
		wing.root.rotation.y=rotate_toward(wing.root.rotation.y,.911 if perch==0 else -.854,dt*2.23)
	wing.pose(dt,flap)

func tick(dt:float) -> void:
	ripples(dt)
	if w.leg>4 and lifted<1.6:
		lifted=minf(1.6,lifted+dt)
		fork.basis=RAIN.lifted(lifted)
	if not tree.visible:
		if wing.root.visible:wing.pose(dt,.0)
		return
	if released:return
	timed+=dt
	var shift:=smoothstep(.0,1.563,timed)
	var next_angle:float=[.0,-.217,.293][cut]
	var next_turn:float=[.0,.063,-.096][cut]
	tree.rotation.y=lerpf(angle,next_angle,shift)+.016*sin(age*2.397)
	tree.rotation.z=lerpf(turn,next_turn,shift)+.008*sin(age*1.704)
	tree.position.y=CENTRE.y+.041*cos(2.118*age)
	for i in cut:ends[i].rotation.x=1.388*smoothstep(.0,.421,timed) if i==cut-1 else 1.388
	move_bird(dt)

func release(dt:float,f:float) -> void:
	var swing:=smoothstep(.0,.78,f)
	var bank:=pow(f,1.75)
	tree.rotation=Vector3(.537*swing,lerpf(angle,-.623,swing),lerpf(turn,.014,swing))
	tree.position=CENTRE+Vector3(-6.911*bank,-.177*swing,-.423*swing)
	tree.position.y+=.04*sin(10.*f)
	move_bird(dt)
	var ring:=tree.to_global(KNOTS[2])
	waves.set_shader_parameter("rings",Vector4(ring.x,ring.z,.821,.0))
	pool.position.y=-.075*smoothstep(.536,1.,f)
	if f>.297 and not drenched:
		drenched=true
		w.foley.play("eddy",-6.)
	ends[2].rotation.x=1.388*smoothstep(.0,.189,f)
	var at:Vector3=wing.root.position+Vector3.UP*.086
	var eye:=at+Vector3(1.771-.795*swing,.511,4.461-1.791*swing)
	w.view.frame(eye,at,38.,dt,false)
