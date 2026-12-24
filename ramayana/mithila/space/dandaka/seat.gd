extends RefCounted
# The low seat from Lakshmana's cottage appears again when the family
# returns. The two brothers share a rigid load, then the same piece of
# furniture supports all three during the quiet closing conversation.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const DOOR:=Vector3(-9.231,.0,-12.773)
const HEARTH:=Vector3(-6.031,.0,-9.894)
const FLAME:=Vector3(-6.,.0,-12.89)
const WIDTH:=1.313
const SURFACE:=.462
const CANE:=Color("b87c46")
const LIGHT:=Color("eab872")
const TEAK:=Color("724121")
const WINE:=Color("943427")
const MOSS:=Color("184f4f")
const POSITIONS:=["rama","sita","lakshmana"]
var w
var home:Node3D
var table:Node3D
var linen:Node3D
var hanging:Node3D
var state:="lift"
var timer:=.0
var raised:=.0
var planting:=.0
var bend:=.0
var tilt:=.0
var turn:=.0
var motion:=Vector3.ZERO
var grip:=[.0,.0,.0,.0]
var root:=DOOR
var route:=""

func paint(g,at:Vector3,parent:Node3D) -> MeshInstance3D:
	var mesh:MeshInstance3D=g.finish(parent,at)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://mithila/space/dandaka/emboss.gdshader")
	mat.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	mat.set_shader_parameter("dusk",w.view.pigments.sunset)
	mesh.material_override=mat
	return mesh

func weave(g,half:Vector2,level:float,threads:int) -> void:
	var top:=Vector3.UP*level
	var dx:=2.*half.x/threads
	for j in threads:
		var x:=-half.x+j*dx
		var a:=top+Vector3(x,.0,-half.y)
		var c:=a+Vector3.RIGHT*dx
		var cloth:=CANE if j%2 else LIGHT
		var edge:=mini(j,threads-1-j)
		if edge<4:cloth=MOSS if edge==2 else WINE
		elif edge%12 in [4,6]:cloth=MOSS
		elif edge%12==5:cloth=WINE
		for k in 12:
			var h:=Vector3.BACK*half.y*k/6.
			var l:=Vector3.BACK*half.y*(k+1)/6.
			var tint:=cloth
			var diamond:=absf(k-5.5)+absf(j%12-5.5)*.643
			if diamond<3.81:tint=WINE if diamond>2.51 else MOSS if diamond>1.14 else LIGHT
			g.section(a+h,c+h,c+l,a+l,tint.lightened(.06) if (j+k)%2 else tint,tint.darkened(.137))

func build(walk) -> void:
	w=walk
	home=w.props.bundle(w.props.root,Vector3.ZERO)
	table=w.props.bundle(home,DOOR)
	table.name="TheSeatAtTheDoor"
	var frame:=FORM.new()
	for side in [-1.,1.]:
		var end:=Vector3(WIDTH*side,SURFACE-.042,.0)
		frame.rod(end+Vector3.FORWARD*.356,end+Vector3.BACK*.356,.027,.027,LIGHT,12)
		var support:=Vector3(.0,SURFACE-.079,side*.267)
		frame.rod(support+Vector3.LEFT*WIDTH,support+Vector3.RIGHT*WIDTH,.065,.065,TEAK,12)
		var rail:=Vector3(.0,SURFACE-.039,.316*side)
		frame.rod(rail+Vector3.LEFT*1.101,rail+Vector3.RIGHT*1.101,.039,.039,CANE,12)
		for i in 4:
			var band:=end+Vector3.BACK*((i-1.5)*.198)
			frame.rod(band,band+Vector3.BACK*.026,.032,.032,WINE if i%3 else MOSS)
		for sign_x in [-1.,1.]:
			var p:=Vector3(1.016*sign_x,.0,side*.247)
			frame.rod(p,p+Vector3.UP*.044,.083,.073,TEAK)
			frame.rod(p+Vector3.UP*.042,p+Vector3.UP*.223,.06,.044,CANE)
			frame.oval(p+Vector3.UP*.231,Vector3(.066,.073,.066),TEAK,7)
			frame.rod(p+Vector3.UP*.264,p+Vector3.UP*SURFACE,.041,.056,TEAK)
			for j in 5:
				var c:=p+Vector3.UP*(.072+j*.024)
				frame.rod(c,c+Vector3.UP*.021,.067-j*.002,.064-j*.002,LIGHT if j%2 else WINE)
	paint(frame,Vector3.ZERO,table)
	var surface:=FORM.new()
	weave(surface,Vector2(1.112,.311),SURFACE,57)
	paint(surface,Vector3.ZERO,table)
	if w.chosen.has("thread"):
		preload("res://mithila/space/dandaka/silk.gd").border(table,clampi(int(w.chosen.thread),0,2))
	if w.area!="homefire":return
	var mat:=FORM.new()
	weave(mat,Vector2(1.451,.516),.019,69)
	linen=paint(mat,HEARTH,home)
	linen.hide()
	hanging=w.props.bundle(home,Vector3(-6.571,1.241,-13.781))
	hanging.name="BowsAtTheDoor"
	var pegs:=FORM.new()
	for j in 2:
		var p:=Vector3(j*.448-.184,.39,.16)
		pegs.rod(p+Vector3.FORWARD*.21,p,.028,.035,CANE)
		var wood:=MeshInstance3D.new()
		var carried=w.props.armoury.carried[j]
		wood.mesh=w.props.heirloom.shapes.Vishnu if j==0 else carried.mesh
		wood.material_override=w.props.heirloom.metal if j==0 else carried.material_override
		wood.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hanging.add_child(wood)
		wood.rotation=Vector3(.026,PI*.5,.083-.053*j)
		wood.position=p-Vector3.UP*.345
	paint(pegs,Vector3.ZERO,hanging)
	hanging.hide()

func update_leg() -> void:
	if w.area=="panchavati":table.visible=w.leg>=4 or w.target.task=="build" and w.phase=="scene"
	if w.area=="homefire":
		hanging.visible=w.leg==2
		linen.visible=w.leg==2

func staged() -> void:
	table.show()

func hearth_turn() -> float:return -.218 if route=="Banyan stair" else .218

func setup(a) -> void:
	w=a.w
	home=w.props.bench.home
	table=w.props.bench.table
	linen=w.props.bench.linen
	route=w.chosen.get("water","Banyan stair")
	linen.rotation.y=hearth_turn()
	for id in POSITIONS:
		w.acting.showing(id,true)
		var actor=w.view.actors[id]
		actor.stop()
		actor.walk_clearance=null
	w.view.actors.sita.position=HEARTH+Vector3(2.614,.0,-1.89)
	render(a,.0,true)

func near() -> bool:return root.distance_to(HEARTH)<.533
func open() -> bool:
	return state=="lift" or state=="carry" and near() or state=="turn" and absf(tilt-hearth_turn())<.044

func prompt() -> String:
	match state:
		"lift":return "Lift"
		"carry":return "Turn" if near() else "Carry"
		"turn":return "Set down"
	return "Together"

func help(touch:bool) -> String:
	if state=="lift":return "Take one handle. Lakshmana has the other."
	if state=="carry":
		if near():return "You’re over the mat. Turn the seat."
		return "Carry the seat to the woven mat by the fire."
	if state=="turn":
		if open():return "The feet are square on the mat. Set it down."
		if tilt>hearth_turn():return "Turn left until the edges line up." if touch else "Hold %s to line up the seat with the mat."%w.key_label(KEY_A)
		return "Turn right until the edges line up." if touch else "Hold %s to line up the seat with the mat."%w.key_label(KEY_D)
	return "Let your brother take his share of the weight."

func point(_a,_p:Vector2) -> void:pass

func sample(event:Dictionary) -> void:
	var to:=HEARTH-root
	event.seat={"state":state,"seek":[to.x,to.z],"angle":hearth_turn()-tilt,
		"grip":grip,"latch":raised,"height":table.position.y,"water":route}

func act(a) -> void:
	if not open():return
	timer=.0
	a.count+=1
	if state=="lift":
		w.foley.play("timber",-15.)
		state="raise"
	elif state=="carry":
		w.foley.play("leaves",-16.)
		state="turn"
	elif state=="turn":
		state="lower"
		a.cooldown=.33

func tick(a,dt:float) -> void:
	timer+=dt
	var old:=root
	if state=="raise":
		raised=smoothstep(.0,1.12,timer)
		if raised>=1.:state="carry"
	elif state=="carry":
		var step:=Vector3(a.input.x,.0,a.input.y)
		var pos:=root+step*dt*.946
		# Behind the embers the firewood and posts leave little room to
		# manoeuvre. Both ends must come clear before turning toward the mat.
		pos.z=clampf(pos.z,DOOR.z,HEARTH.z+.61)
		var edge:=smoothstep(DOOR.z,DOOR.z+1.791,pos.z)
		pos.x=clampf(pos.x,DOOR.x-.17,lerpf(DOOR.x+.41,HEARTH.x+.314,edge))
		if step.length()>.27 and pos.distance_to(root)<dt*.114:a.note("Bring both ends away from the fire first.",.576)
		root=pos
	elif state=="turn":
		root=root.move_toward(HEARTH,dt*.682)
		tilt=clampf(tilt+a.input.x*dt*.273,-.319,.319)
	elif state=="lower":
		tilt=move_toward(tilt,hearth_turn(),dt*.177)
		root=root.move_toward(HEARTH,dt*.819)
		raised=1.-smoothstep(.0,1.02,timer)
		if timer>1. and planting==.0:
			w.foley.play("timber",-9.)
			planting=1.
		if timer>1.381:
			a.finish()
			return
	var shift:=root.distance_to(old)
	if shift>.0:
		motion=(root-old).normalized()
		var taps:=floori(turn*2.)
		turn+=shift/1.019
		if taps!=floori(turn*2.):w.director.audio.effect("leaf-step",-16.,.842)
	bend=move_toward(bend,minf(1.,shift/maxf(dt,.001)),dt*4.95)
	render(a,dt)

func support(actor,side:float,dt:float,slot:int) -> void:
	var out:=table.basis.x*side
	var handle:Vector3=table.position+out*WIDTH+Vector3.UP*(SURFACE-.042)
	actor.position=root+out*(WIDTH+.433)
	actor.rotation.y=atan2(-out.x,-out.z)
	actor.acting(actor.rest_clip,dt,w.clock,w.clock,{},.0,"resolve",table.position+Vector3.UP*.976,true)
	var form=w.props.family.body(actor)
	form.lower(1.-raised,.495,false,false,.036)
	form.bow(.16*raised)
	if bend>.001 and raised>.999:
		for i in 2:
			var t:=fposmod(turn+i*.5+.323*slot,1.)
			var sweep:=.5-t/.62 if t<.62 else smoothstep(.62,1.,t)-.5
			var height:=.012+maxf(.0,sin(PI*(t-.62)/.38))*.122 if t>.62 else .012
			var heel:Vector3=actor.position+actor.basis.x*(.126 if i==0 else -.126)
			heel+=motion*.662*sweep*bend+Vector3.UP*height
			form.plant(actor,i,heel,.0)
	# Move the shoulder within its stance so both palms stay on the same
	# rung while the weight settles onto the ground.
	var palm:Vector3=w.props.hands.balance(actor,handle,.191)
	actor.position+=handle-palm
	var across:Vector3=actor.basis.x
	for j in 2:
		var sign_x:=1. if j==0 else -1.
		var point:Vector3=handle+across*sign_x*.191
		grip[slot*2+j]=w.props.hands.touch(actor,j==0,point,(-across*sign_x+Vector3.UP*.21-out*.12).normalized(),-out+Vector3.UP*.24,1.,.779)

func render(a,dt:float,instant:=false) -> void:
	w.props.hands.restore()
	w.props.family.restore()
	table.position=root+Vector3.UP*(raised*.482+sin(turn*TAU)*.018*bend)
	table.rotation.y=tilt
	support(w.hero,-1.,dt,0)
	support(w.view.actors.lakshmana,1.,dt,1)
	w.view.sync_shadow("lakshmana")
	var sister=w.view.actors.sita
	var gaze:Vector3=table.position-sister.position
	sister.rotation.y=atan2(gaze.x,gaze.z)
	sister.acting(sister.rest_clip,dt,w.clock,w.clock,{},.0,"tender",table.position+Vector3.UP*.82,true)
	w.view.sync_shadow("sita")
	a.focus=HEARTH+Vector3.UP*.061
	var aim:Vector3=root.lerp(HEARTH,.349)+Vector3.UP*.749
	var high:=smoothstep(.0,.672,timer) if state=="turn" else 1. if state=="lower" else .0
	w.view.frame(aim+Vector3(.582,3.471+high*2.443,6.673-high*1.989),aim,44.,dt,instant)

func overlay(g,a) -> void:
	if state in ["carry","turn"]:
		var spot:Vector2=g.projected(a.focus)
		if not near():
			g.diamond(spot,18.,g.GOLD,false)
			var step:=HEARTH-root
			g.arrow(Vector2(step.x,step.z),37.,Vector2(79.,201.),g.GOLD)
		elif state=="turn":
			var centre:=Vector2(g.size.x*.5,g.size.y-89.)
			g.draw_line(centre+Vector2.LEFT*187.,centre+Vector2.RIGHT*187.,g.INK,6.)
			g.diamond(centre,12.,g.GOLD,false)
			g.diamond(centre+Vector2.RIGHT*(tilt-hearth_turn())*286.,8.,g.MINT if open() else g.CREAM,true)
		if w.touch:g.piloting()

func clear(world) -> void:
	world.props.hands.restore()
	world.props.family.restore()

func seated() -> void:
	var bench:=table.global_transform
	for j in 3:
		var who=w.view.actors[POSITIONS[j]]
		who.position=bench*Vector3((j-1)*.729,.0,-.076)
		who.rotation.y=PI+table.rotation.y+(j-1)*.213
		w.props.family.body(who).lower(1.,.048+.069*j,false,true,.021)
		w.view.sync_shadow(POSITIONS[j])

func lens(idx:int,t:float) -> Array:
	var aim:Vector3=table.position+Vector3.UP*1.021
	var slide:=table.basis.x
	var normal:=table.basis.z
	if idx==0:
		var side:=aim+slide*(2.181-.412*t)-normal*2.33
		return [side+Vector3.UP*.297,aim+slide*.342,34.,0]
	if idx==1:
		var side:=aim-slide*1.896-normal*1.833
		return [side+Vector3.UP*.137,aim-slide*.416,33.,0]
	return [aim-normal*(3.083+.926*t)+slide*(.814-t)+Vector3.UP*(.319+.329*t),aim-Vector3.UP*.212,42.,0]
