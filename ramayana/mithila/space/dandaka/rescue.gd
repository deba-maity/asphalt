extends RefCounted
# Venu waits in the fork of a fig. Cast the line over a higher fork,
# then WALK the rope in to lower him. The same movement controls that
# turn the player on the ground now guide a person down from above it.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const BRANCH:=Vector3(-.517,5.433,-5.812)
const LEDGE:=Vector3(.714,2.651,-5.84)
const DRY:=Vector3(-1.67,.0,-5.23)
const START:=Vector3(.831,.0,2.67)
const REEL:=4.188
const TIP:=.594
const HOLD:=1.603
var tree:Node3D
var person
var throw_at:=Vector3(-1.969,3.336,-5.812)
var hoop:Node3D
var cable:MeshInstance3D
var tube:ImmediateMesh
var loop_start:=Vector3.ZERO
var thrown:=.0
var elapsed:=.0
var state:="sight"
var height:=.0
var traverse:=.0
var anchor:=.0
var speed:=.0
var cleared:=false
var strength:=.0
var step:=.0
var swaying:=.0
var latched:=false

static func branch(p) -> void:
	var b:=preload("res://mithila/space/dandaka/limb.gd").new()
	var oak:=Color("64503d")
	var trunk:=Vector3(2.687,.0,-6.213)
	var end:=BRANCH+Vector3(-1.774,.333,-.014)
	b.limb([trunk+Vector3.UP*4.19,trunk+Vector3(-.287,4.59,.11),
		Vector3(2.046,4.931,-5.914),Vector3(1.13,5.112,-5.713),Vector3(.573,5.371,-5.683),
		BRANCH+Vector3(.496,.011,.018),BRANCH-Vector3.UP*.094,
		BRANCH+Vector3(-.411,.0,-.061),BRANCH+Vector3(-1.021,.047,-.173),end],
		[.536,.467,.376,.282,.214,.173,.148,.162,.11,.047],oak,24)
	b.limb([trunk+Vector3.UP*1.251,trunk+Vector3(-.167,1.711,.167),Vector3(2.13,2.013,-5.986),
		Vector3(1.6,2.203,-5.912),Vector3(1.217,2.388,-5.843),LEDGE-Vector3.UP*.212,
		LEDGE+Vector3(-.426,-.188,.0),LEDGE+Vector3(-.687,.136,-.071),LEDGE+Vector3(-.791,.426,-.15)],
		[.581,.521,.361,.331,.263,.217,.19,.146,.054],Color("564231"),26)
	for s in [-1.,1.]:
		var tip:=BRANCH+Vector3(.497*s,.524,.037*s)
		b.limb([BRANCH+Vector3(.268*s,-.117,.0),BRANCH+Vector3(.341*s,.111,.0),tip,
			tip+Vector3(s*.347,.199,.137)], [.127,.095,.047,.019],oak)
		b.leaves(tip,14,.922)
		b.leaves(tip+Vector3(s*.347,.199,.137),17,.673)
		var outer:=end+Vector3(-.61,.697*s,-.13)
		b.limb([end+Vector3(.324,-.16,.0),end,end+Vector3(-.417,.21*s,-.043),outer],
			[.074,.061,.043,.008],Color("543521"),11)
		b.leaves(outer,17,1.142)
		b.leaves(outer+Vector3.RIGHT*.37,13,.876)
	b.leaves(LEDGE+Vector3(-.791,.426,-.15),17,.842)
	b.leaves(LEDGE+Vector3(-.683,.091,-.161),14,.67)
	b.tendrils(end,1.167,4)
	b.tendrils(LEDGE+Vector3(.631,-.339,-.033),1.721,6)
	b.tendrils(BRANCH+Vector3(2.621,-.63,.0),1.42,6)
	b.finish(p.root,Vector3(-36.,.0,19.))
	var band:=FORM.new()
	for j in 6:
		var tip:=BRANCH+Vector3(.531+.045*j,.015,.013)
		band.rod(tip,tip+Vector3.RIGHT*.032,.194,.196,Color("eabd5c") if j%2 else Color("b97830"),18)
	band.finish(p.root,Vector3(-36.,.0,19.))

func setup(a) -> void:
	var w=a.w
	person=w.view.actors.pilot
	tree=w.props.bundle(w.district.root,a.base)
	w.acting.showing("pilot",true)
	for id in ["pilot","rama","lakshmana","sita","potter"]:
		var actor=w.view.actors[id]
		actor.stop()
		actor.walk_clearance=null
	var g:=FORM.new()
	for j in 40:
		var r:=j*TAU/40.
		var s:=(j+1)*TAU/40.
		g.rod(Vector3(cos(r),sin(r),.0)*.413,Vector3(cos(s),sin(s),.0)*.413,.028,.027,Color("e6bc74") if j%2 else Color("ad7d41"),6)
	hoop=g.finish(tree)
	cable=MeshInstance3D.new()
	cable.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tube=ImmediateMesh.new()
	cable.mesh=tube
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	cable.material_override=mat
	tree.add_child(cable)
	w.view.actors.sita.position=a.base+Vector3(-3.97,.0,-4.024)
	w.view.actors.potter.position=a.base+Vector3(-3.132,.0,-4.14)
	w.view.actors.lakshmana.position=a.base+Vector3(-2.13,.0,-4.71)
	a.w.hero.position=a.base+START
	person.position=a.base+LEDGE
	a.saved.pilot=[Transform3D(Basis.IDENTITY,a.base+DRY),true]
	person.rotation.y=-.241
	height=LEDGE.y
	render(a,.0,true)

func near_fork() -> bool:return throw_at.distance_to(BRANCH)<TIP

func safe() -> bool:return absf(traverse+.98)<.38
func open() -> bool:
	return state=="sight" and near_fork() or state=="lower" and safe() and height<.56

func prompt() -> String:
	if state=="lower":return "Set down" if open() else "Steady"
	return "Cast rope" if state=="sight" else "Haul"

func help(touch:bool) -> String:
	if state=="sight":
		if open():return "The fork will hold. Throw the loop over it."
		return "Slide the loop over the fork with the stick or tap the fork." if touch else "Use the movement keys or click the fork above Venu."
	if state=="flight":return "Keep the line steady as Venu takes hold."
	if state=="lower":
		if open():return "Set him down beside Lakshmana."
		if height<1.06 and not safe():return "Steer left to Lakshmana." if traverse>-.98 else "Ease right towards Lakshmana."
		return "Walk forward to lower him. Steer towards Lakshmana."
	return "Safe on the ground."

func sample(data:Dictionary) -> void:
	data.rope={"state":state,"height":height,"offset":traverse,"aim":[throw_at.x,throw_at.y],"gap":throw_at.distance_to(BRANCH),
		"ready":open(),"clear":cleared,"range":[BRANCH.x,BRANCH.y]}

func act(a) -> void:
	if state=="sight":
		if not near_fork():
			a.note("Aim for the fork beside the gold bindings.",.89)
			return
		state="flight"
		thrown=.0
		loop_start=hoop.position
		a.w.impact("swing",-12.,1.13)
		a.count=1
		a.show_for=.0
	elif state=="lower":
		if open():
			state="landing"
			a.count=2
			elapsed=.0
		else:
			swaying=.0
			speed=move_toward(speed,.0,.497)
			strength=.87
			a.show_for=.0

func point(a,p:Vector2) -> void:
	if state!="sight":return
	var w=a.w
	var camera:Camera3D=w.view.camera
	var screen:Vector2=p*Vector2(w.view.viewport.size)/w.size
	var ray:=camera.project_ray_normal(screen)
	if ray.z>=-.02:return
	var eye:=camera.position
	var local:Vector3=eye+ray*((a.base.z+BRANCH.z-eye.z)/ray.z)-a.base
	throw_at=local.clamp(Vector3(-2.26,2.11,BRANCH.z),Vector3(1.87,5.716,BRANCH.z))
	if near_fork():a.show_for=.0

func tick(a,dt:float) -> void:
	var v:Vector2=a.input
	elapsed+=dt
	if state=="sight":
		throw_at.x=clampf(throw_at.x+v.x*dt*2.657,-2.26,1.87)
		throw_at.y=clampf(throw_at.y-v.y*dt*2.657,2.11,5.716)
	elif state=="flight":
		thrown+=dt
		if thrown>.776 and not latched:
			latched=true
			a.w.foley.play("timber",-16.)
		if thrown>1.96:
			state="lower"
			elapsed=.0
			a.w.foley.play("breath",-17.)
	elif state=="lower":
		strength=maxf(.0,strength-dt)
		var steer:=v.x*.916
		speed=move_toward(speed,-v.y*.967,dt*2.411)
		traverse=clampf(traverse+steer*dt,-1.797,.43)
		swaying=lerpf(swaying,steer*.21*(1.-strength),1.-exp(-dt*3.))
		var prior:=anchor
		anchor=clampf(anchor+speed*dt,.0,REEL)
		height=maxf(.31,LEDGE.y-anchor*.707)
		if not safe() and height<1.027:
			anchor=2.581
			height=1.027
		step+=absf(anchor-prior)
		if step>.584:
			a.w.director.audio.effect("leaf-step",-14.,1.113)
			step=.0
	elif state=="landing":
		if elapsed>1.09:
			cleared=true
			a.finish()
			return
	render(a,dt)

func strand(p:Vector3,q:Vector3,color:Color,width:=.027) -> void:
	if p.distance_to(q)<.0001:return
	var z:=(q-p).normalized()
	var x:=z.cross(Vector3.FORWARD if absf(z.z)<.83 else Vector3.UP).normalized()
	var y:=z.cross(x)
	for j in 6:
		var start:=TAU*j/6.
		var end:=start+PI/3.
		var u:=(x*cos(start)+y*sin(start))*width
		var v:=(x*cos(end)+y*sin(end))*width
		tube.surface_set_color(color.lightened(.08*j))
		for point:Vector3 in [p+u,q+u,q+v,p+u,q+v,p+v]:tube.surface_add_vertex(point)

func pose(actor,at:Vector3,toward:Vector3,clip:String,dt:float,w) -> void:
	actor.position=at
	actor.rotation.y=atan2(toward.x-at.x,toward.z-at.z)
	actor.acting(clip if actor.player.has_animation(clip) else actor.rest_clip,dt,w.clock*.73,w.clock,{},.0,"resolve",toward,true)

func render(a,dt:float,instant:=false) -> void:
	var w=a.w
	var base:Vector3=a.base
	var hero=w.hero
	var launch:=smoothstep(.0,.746,thrown)
	var ready:=smoothstep(.716,1.91,thrown)
	var down:=smoothstep(.0,.64,elapsed) if state=="landing" else .0
	var descend:=clampf(1.-height/LEDGE.y,.0,1.)
	var start:=base+START+Vector3(traverse*.581,.0,-anchor)
	var clip:String=hero.pace_clip if state=="lower" and absf(speed)>.231 else "promise/Protect"
	pose(hero,start,base+BRANCH,clip,dt,w)
	var place:=BRANCH+Vector3(traverse+swaying,.0,.623)
	place.y=height
	place=LEDGE.lerp(place,ready).lerp(DRY,down)
	pose(person,base+place,hero.eye_position(),"promise/HearCall",dt,w)
	var high:Vector3=hero.position+Vector3(-.283,1.383+.217*launch,-.42)
	high=w.props.hands.balance(hero,high,.129)
	w.props.hands.carry(hero,high,.129,1.-down,.94)
	var grip:Vector3=person.position+Vector3(.0,HOLD,.289)
	grip=w.props.hands.balance(person,grip,.132)
	w.props.hands.carry(person,grip,.132,ready*(1.-down),.937)
	for id in ["lakshmana","potter","sita"]:
		var actor=w.view.actors[id]
		pose(actor,actor.position,person.eye_position(),"promise/Protect" if id=="lakshmana" else "promise/HearCall",dt,w)
		w.view.sync_shadow(id)
	w.view.sync_shadow("pilot")
	hoop.position=(high-base).lerp(BRANCH,launch)+Vector3.UP*sin(PI*launch)*2.016
	hoop.rotation=Vector3(1.173+PI*.141*launch,.174*sin(PI*launch),.0)
	hoop.scale=Vector3.ONE*(.887-.331*launch)
	tube.clear_surfaces()
	tube.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var ends:=hoop.position+Vector3(.0,-.17*(1.-launch),.0)
	var slack:=.595*(1.-ready)*launch
	var prev:=high-base
	for j in range(1,14):
		var f:=j/13.
		var p:Vector3=(high-base).lerp(ends,f)-Vector3.UP*sin(f*PI)*slack
		strand(prev,p,Color("c98e48") if j%2==0 else Color("ba8448"))
		prev=p
	var tip:=ends.lerp(grip-base,smoothstep(.67,1.17,thrown))
	if thrown>.67:strand(ends,tip,Color("b68651"))
	if ready>.0:
		strand(tip,place+Vector3(.136,.797,.0),Color("af7443"))
		strand(tip,place+Vector3(-.136,.797,.0),Color("b9925d"))
	tube.surface_end()
	var eye:=base+Vector3(3.247-descend*2.916,3.632+ready*.521,7.767-ready*1.531)
	var look:=base+Vector3(-.117-.71*descend,2.934-1.41*descend,-3.831)
	w.view.frame(eye,look,48.,dt,instant)
	a.focus=base+BRANCH if state=="sight" else person.eye_position()

func overlay(g,a) -> void:
	if state=="sight":
		var point:Vector2=g.projected(a.base+BRANCH)
		var pin:Vector2=g.projected(a.base+throw_at)
		var shade:Color=g.MINT if near_fork() else g.GOLD
		g.draw_arc(point,39.,.0,TAU,48,g.INK,5.,true)
		g.draw_arc(point,39.,.0,TAU,48,shade,2.3,true)
		g.diamond(pin,13.,shade,near_fork())
	elif state=="lower":
		var safe_spot:Vector2=g.projected(a.base+DRY+Vector3.UP*.11)
		g.diamond(safe_spot,15.,g.MINT if safe() else g.GOLD,safe())
		var at:=Vector2(g.size.x*.5,g.size.y-76.)
		g.draw_line(at-Vector2.RIGHT*134.,at+Vector2.RIGHT*134.,g.INK,12.)
		g.draw_line(at-Vector2.RIGHT*134.,at+Vector2.RIGHT*134.,g.GOLD,3.)
		g.draw_line(at-Vector2.RIGHT*71.,at+Vector2.RIGHT*8.,g.MINT,7.)
		g.diamond(at+Vector2.RIGHT*(traverse+.69)*111.,9.,g.MINT if safe() else g.GOLD,true)
	if a.w.touch:g.piloting()

func clear(w) -> void:
	w.props.hands.restore()
	tree.queue_free()
