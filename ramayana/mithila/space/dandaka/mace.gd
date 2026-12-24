extends RefCounted
# A thrown weapon has a single travelling head. Its haft and collar come
# away where the arrows hit. Six bronze plates retain the head's rotation
# until the final flight reaches them.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const GOLD:=Color("e5b04a")
const DARK:=Color("a45e23")
const WOOD:=Color("632a16")
const SILVER:=Color("cee1e2")
const GREEN:=Color("184746")
const LENGTH:=[4.031,2.749,2.513]
const RELEASE:=.458
const OPEN:=[.536,.377,.391]
const RADIUS:=.361
var w
var base:=Vector3.ZERO
var khara
var head:Node3D
var handle:Node3D
var lock:Node3D
var plates:Array[Node3D]=[]
var material:ShaderMaterial
var start:=Transform3D.IDENTITY
var drop:=Vector3.ZERO
var release:=Transform3D.IDENTITY
var hammer:=Transform3D.IDENTITY
var danger:=Vector3.ZERO
var incoming:=false
var phase:="windup"
var step:=0
var hits:=0
var attempts:=0
var time:=.0
var attack:=.0
var grounded:=[.0,.0]
var tumble:Array[Transform3D]=[]
var sparks:=preload("res://mithila/space/dandaka/impact.gd").new()
var flight:MultiMeshInstance3D
var quiver:MultiMesh
var origin:=Vector3.ZERO
var exploded:=false

func fixture(g,parent:Node3D) -> Node3D:
	var mesh:MeshInstance3D=g.finish(parent)
	mesh.material_override=material
	return mesh

func cast_head(a) -> void:
	head=w.props.bundle(a.enemy.stage,Vector3.ZERO)
	head.name="KharaMace"
	material=ShaderMaterial.new()
	material.shader=preload("res://mithila/space/dandaka/emboss.gdshader")
	material.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	material.set_shader_parameter("dusk",w.view.pigments.sunset)
	# The pivot sits in the head. The polished shaft extends downwards.
	var h:=FORM.new()
	h.rod(Vector3.DOWN*1.913,Vector3.DOWN*.441,.048,.064,WOOD,14)
	h.oval(Vector3.DOWN*1.928,Vector3(.081,.107,.081),DARK,9)
	for j in 23:
		var p:=Vector3.DOWN*(1.793-.059*j)
		var r:=.067 if j%5 else .079
		h.rod(p,p+Vector3.UP*.049,r,r,GOLD if j%5==0 else DARK if j%2 else GREEN,12)
	handle=fixture(h,head)
	var hub:=FORM.new()
	hub.rod(Vector3.DOWN*.537,Vector3.DOWN*.204,.089,.162,DARK,14)
	for j in 6:
		var p:=Vector3.DOWN*(.532-.044*j)
		var r:=.117+.017*j
		hub.rod(p,p+Vector3.UP*.031,r,r,GOLD if j%2 else GREEN,14)
	hub.rod(Vector3.DOWN*.403+Vector3.LEFT*.193,Vector3.DOWN*.403+Vector3.RIGHT*.193,.033,.033,SILVER,9)
	lock=fixture(hub,head)
	for j in 6:
		var g:=FORM.new()
		var angle:=j*TAU/6.
		var axis:=Vector3(cos(angle),.0,sin(angle))
		var side:=axis.cross(Vector3.UP)
		for k in 10:
			var theta:=PI*(k/10.-.5)
			var phi:=PI*((k+1)/10.-.5)
			var p:=Vector3.UP*.382*sin(theta)
			var q:=Vector3.UP*.382*sin(phi)
			for m in 5:
				var one:=angle+(m/5.-.5)*1.047
				var two:=angle+((m+1)/5.-.5)*1.047
				var r:=Vector3(cos(one),.0,sin(one))*RADIUS
				var s:=Vector3(cos(two),.0,sin(two))*RADIUS
				var pigment:=DARK if k in [2,7] else GREEN if m==4 else GOLD
				g.section(p+r*cos(theta),q+r*cos(phi),q+s*cos(phi),p+s*cos(theta),pigment,pigment.lightened(.137))
		g.rod(axis*.32,axis*.538,.098,.002,SILVER,9)
		for sign_y:float in [-1.,1.]:
			var p:=axis*.277+Vector3.UP*.208*sign_y
			g.oval(p,Vector3(.086,.067,.086),GOLD,6)
			g.rod(p,p+axis*.128+Vector3.UP*.089*sign_y,.061,.001,SILVER,7)
		for sign_x:float in [-1.,1.]:
			var p:=axis*.328+side*sign_x*.123
			g.oval(p,Vector3.ONE*.023,GOLD,5)
		plates.append(fixture(g,head))

func setup(a) -> void:
	w=a.w
	base=a.base
	khara=a.enemy.enemy
	cast_head(a)
	sparks.build(a.enemy.stage,47)
	flight=MultiMeshInstance3D.new()
	a.enemy.stage.add_child(flight)
	flight.name="Counterflight"
	flight.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flight.material_override=w.props.shafts
	quiver=MultiMesh.new()
	quiver.mesh=a.enemy.shots[0].get_child(0).mesh
	quiver.transform_format=MultiMesh.TRANSFORM_3D
	quiver.instance_count=34
	flight.multimesh=quiver
	flight.custom_aabb=AABB(Vector3(-12.,-2.,-16.),Vector3(24.,11.,23.))

func reset(a) -> void:
	khara.position=base+Vector3(-1.89,.0,-10.161)
	khara.rotation=Vector3.ZERO
	for p in plates+[handle,lock]:
		p.transform=Transform3D.IDENTITY
		p.show()
	flight.hide()
	sparks.reset()
	if a.count==0:
		tumble.clear()
		grounded=[.0,.0]
	hits=a.count
	exploded=false
	wind(a)
	pose(a,.0,true)

func wind(a) -> void:
	phase="windup"
	attempts=a.attempts
	step=a.count
	time=.0
	attack=.0
	incoming=false
	start=khara.global_transform
	danger=w.hero.position+Vector3.UP*1.119
	a.pinned_aim=false
	a.cycle=.0

func input_target() -> Vector2:
	if step>0 or phase!="windup":return Vector2.ZERO
	return Vector2.RIGHT*clampf(base.x+2.374-w.hero.position.x,-1.,1.)

func close_enough() -> bool:
	return step>0 or w.hero.position.x-base.x>.963 or w.hero.position.x-base.x< -1.391

func opening() -> bool:
	if phase not in ["windup","open"]:return false
	if phase=="windup" and not incoming:return false
	var when:float=OPEN[step] if phase=="open" else OPEN[0]
	return close_enough() and attack>=maxf(.23,when-.037*attempts) and attack<.896

func prompt() -> String:
	return ["Split haft","Break pin","Shatter"][mini(2,step)]

func advice(a) -> String:
	if phase=="burst":return ""
	if phase=="recover":return "Khara has caught the weapon again. Be ready."
	if not close_enough():return "Move to either side. Get a clear shot at the shaft."
	if opening():return ["Split the wooden haft in flight.","Now take the bronze collar.","Loose a flight through the seam!"][step]
	if attack>.853:return "Roll away!"
	if not incoming:return "Keep your eye on his throwing hand."
	return "Watch how it turns. Aim for the next seam."

func act(a) -> void:
	if not opening():
		if phase in ["windup","open"]:a.note("Wait for a clear shot.",.284)
		return
	a.shoot()

func hit(a) -> void:
	a.count+=1
	a.hit_count+=1
	hits+=1
	a.cycle=.0
	a.show_for=.0
	time=.0
	attack=.0
	hammer=head.global_transform
	origin=a.flight_from
	if step==2:
		phase="burst"
		w.impact("shafts",-8.,1.47)
		flight.show()
		return
	w.impact("splinter" if step==0 else "iron",-7.,1.164 if step==0 else .814)
	sparks.strike(a.focus,Vector3(1.,.673,.189),.892)
	tumble.append(hammer)
	step=a.count
	incoming=true
	phase="open"
	danger=w.hero.position+Vector3.UP*1.231
	release=head.global_transform
	a.pinned_aim=false

func pieces(dt:float) -> void:
	for i in tumble.size():
		grounded[i]+=dt
		var f:=clampf(grounded[i]/.917,.0,1.)
		var bit:Node3D=handle if i==0 else lock
		var side:=1. if i else -1.
		var pivot:=Vector3.DOWN*(1.137 if i==0 else .369)
		var spin:=Basis(Vector3.RIGHT,f*2.85)*Basis(Vector3.BACK,side*f*1.89)*tumble[i].basis
		var end:=Basis(Vector3.FORWARD,.5*PI)*Basis(Vector3.UP,1.916)
		var turn:=spin.slerp(end,smoothstep(.516,1.,f))
		var p:Vector3=tumble[i]*pivot
		p+=Vector3(side*2.378*f,.816*sin(PI*f),1.491*f)
		p.y=lerpf(p.y,.117,f*f)
		bit.global_transform=Transform3D(turn,p-turn*pivot)

func cast(dt:float,a) -> void:
	var h:=smoothstep(.0,.354,attack)
	var push:=smoothstep(.354,.53,attack)
	var body:Vector3=khara.global_position
	var out:Vector3=khara.global_basis.z.normalized()
	var side:Vector3=khara.global_basis.x.normalized()
	var grip:Vector3=body+Vector3.UP*(1.12+.919*h-.71*push)-side*.326+out*(.39-.691*h+.91*push)
	var up:Vector3=Vector3.UP.rotated(side,.617-1.511*h+1.873*push).normalized()
	var hand=w.props.hands.slot(khara,false)
	grip+=hand.correction(grip,-side,up)
	w.props.hands.touch(khara,false,grip,-side,up,1.-smoothstep(.431,.492,attack),.769)
	if not incoming:
		head.global_basis=Basis(Quaternion(Vector3.UP,up))
		head.global_position=grip+up*(1.294 if step==0 else .488)
		if attack>=RELEASE:
			incoming=true
			release=head.global_transform
			danger=w.hero.position+Vector3.UP*1.231
			w.impact("swing",-6.,.61)

func in_air(progress:float) -> Transform3D:
	var height:=1.769 if phase=="windup" else .858
	var u:=clampf((progress-RELEASE)/(.951-RELEASE),.0,1.) if phase=="windup" else clampf(progress/.963,.0,1.)
	var lift:=Vector3.UP*(4.*u*(1.-u)*height)
	var sweep:=Vector3.RIGHT*(1.21 if step%2 else -.776)*sin(u*PI)
	var spin:=Basis(Vector3.RIGHT,u*3.139)*Basis(Vector3.BACK,u*4.71)
	return Transform3D(spin*release.basis,release.origin.lerp(danger,u)+lift+sweep)

func contact() -> Vector3:
	return Vector3.DOWN*([1.061,.419,.0][step])

func intercept(a,seconds:float) -> Vector3:
	var span:float=LENGTH[step] if phase=="open" else LENGTH[0]
	var projected:float=(time+a.warning(seconds,attack))/(span+minf(1.463,attempts*.397))
	return in_air(projected)*contact()

func pose(a,dt:float,instant:=false) -> void:
	var point:Vector3=start.origin.lerp(base+Vector3(.047,.0,-9.128),smoothstep(.0,1.461,time)) if phase=="windup" else khara.global_position
	if phase=="recover":
		var at:=drop-Vector3.BACK*.769
		at.y=.0
		point=start.origin.lerp(at,smoothstep(.0,1.343,time))
	if phase in ["windup","recover"]:
		a.enemy.opponent(khara,point-base,dt,a.age,attack,phase=="recover" or attack<.183)
	if phase=="windup":cast(dt,a)
	if incoming and phase in ["windup","open"]:
		head.global_transform=in_air(attack)
	elif phase=="recover":
		head.global_position=drop.lerp(Vector3(drop.x,.447,drop.z),smoothstep(.0,.48,time))
	pieces(dt)
	a.focus=head.to_global(contact())
	a.frame(dt,instant)

func burst(a,dt:float) -> void:
	var p:=hammer.origin
	var f:=clampf((time-.241)/1.16,.0,1.)
	if time>=.241 and not exploded:
		exploded=true
		w.impact("iron",-4.,.511)
		sparks.strike(p,Vector3(1.,.719,.261),1.984,.827,1.151)
	for j in quiver.instance_count:
		var u:=clampf((time-.0031*j)/.291,.0,1.)
		var angle:=j*2.391
		var tail:=Vector3(.327*cos(angle),.234*sin(angle),.0)
		var point:=origin.lerp(p+tail,u)+Vector3.UP*.166*sin(PI*u)
		var axis:=origin.direction_to(p+tail)
		if u>=1.:point.y=-6.
		var aim:=Basis.looking_at(axis,Vector3.UP,true).scaled_local(Vector3(2.611,2.611,1.128))
		quiver.set_instance_transform(j,Transform3D(aim,point-axis*.739-base))
	for j in plates.size():
		var angle:=j*TAU/6.
		var radial:=Vector3(cos(angle),.0,sin(angle))
		var side:=radial.rotated(Vector3.UP,.31*j)
		var axis:=Basis(side,f*(4.721+.37*j))
		var path:=p+radial*f*(2.16+.196*j)
		path.y=lerpf(p.y,.367,f*f)+sin(f*PI)*(.681+.29*sin(2.361*j))
		plates[j].global_transform=Transform3D(axis*hammer.basis,path)
	pieces(dt)
	var camera:=p+Vector3(1.893,.674,3.64+f*.76)
	var focus:=p-Vector3.UP*f*f*.874
	w.view.frame(camera,focus,42.,dt,false)
	if time>1.611:
		phase="finish"
		a.finish()

func tick(a,dt:float) -> void:
	time+=a.warning(dt,attack) if phase in ["windup","open"] else dt
	sparks.tick(dt)
	if phase=="burst":
		burst(a,dt)
		return
	a.motion(dt)
	if phase=="recover":
		if time>1.591:wind(a)
	else:
		var span:float=LENGTH[step] if phase=="open" else LENGTH[0]
		attack=clampf(time/(span+minf(1.463,attempts*.397)),.0,1.)
		a.cycle=attack
	pose(a,dt)
	a.tick_arrow(dt)
	if phase in ["windup","open"] and attack>=.955 and not (a.arrow and a.hits):
		drop=head.global_position
		if not w.hero.rolling and w.hero.position.distance_to(danger-Vector3.UP*1.231)<1.311:a.hurt()
		else:a.note("Clear. Watch where the mace lands.",.583)
		phase="recover"
		time=.0
		attack=.0
		start=khara.global_transform

func overlay(g,a) -> void:
	if phase in ["recover","burst"]:return
	var spot:Vector2=a.cursor()*g.size
	var ready:bool=opening() and a.ready()
	var dye:Color=g.MINT if ready else g.GOLD
	var radius:=32. if ready else 41.
	g.draw_arc(spot,radius,.0,TAU,43,g.INK,6.,true)
	g.draw_arc(spot,radius,.0,TAU,43,dye,2.4,true)
	g.diamond(spot,7.26,dye,ready)
	g.draw_arc(spot,radius+7.,-.5*PI,-.5*PI+TAU*attack,41,Color("f29766"),3.38,true)
	if not close_enough():
		for side in [-1.,1.]:
			var home:=base+Vector3(side*2.31,.064,.0)
			g.diamond(g.projected(home),14.,g.GOLD,false)
	if incoming:
		var floor_mark:=danger-Vector3.UP*1.13
		g.draw_line(g.projected(floor_mark-Vector3.RIGHT*1.31),g.projected(floor_mark+Vector3.RIGHT*1.31),Color("ee8e5e"),3.67,true)
	if w.touch:g.piloting()
