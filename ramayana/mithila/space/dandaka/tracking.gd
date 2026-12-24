extends RefCounted
# Three patches of wet ground. A trail can be followed only after comparing
# the tracks at a fork. There is no penalty for stopping to read both.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const SPOTS:=[Vector3(.0,.0,-1.),Vector3(-8.137,.0,5.372),Vector3(-16.62,.0,-1.423)]
const KIND:=[["pair","sandal"],["paw","pair"],["pair","single"]]
const DESCRIBE:={"pair":"Two sizes of split hoof. The little steps stay close.",
	"sandal":"A heel, then five toes. Someone passed this way.",
	"paw":"Four round pads with a broad print behind them.",
	"single":"One set of hoof marks here, all of them large."}
const MUD:=Color("775338")
const RIM:=Color("926639")
const MARK:=Color("241913")
var w
var base:=Vector3.ZERO
var site:Node3D
var spots:Array[Node3D]=[]
var trails:Array[Node3D]=[]
var state:="compare"
var index:=0
var selected:=1
var walking:=.0
var first:=true
var reading:=.0
var choices:=0
var wrong:=0

func muddy(detail:bool) -> ShaderMaterial:
	var dye:=ShaderMaterial.new()
	dye.shader=preload("res://mithila/space/dandaka/wetearth.gdshader")
	dye.set_shader_parameter("earth",preload("res://mithila/space/art/earth.webp"))
	dye.set_shader_parameter("soil",preload("res://mithila/space/art/road-forest-floor.webp"))
	dye.set_shader_parameter("print_only",detail)
	if detail:dye.render_priority=1
	return dye

func bank(j:int) -> void:
	var p:=MeshInstance3D.new()
	var ground:=PlaneMesh.new()
	ground.size=Vector2(3.276,2.622)
	p.mesh=ground
	p.material_override=muddy(false)
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	site.add_child(p)
	p.position=SPOTS[j]+Vector3.UP*.016

func patch(g,o:Vector3,size:Vector2,orientation:float,centre:Color,edge:Color,deep:=.0) -> void:
	# Broken lips settle into the wet bank. A shallow ring of scattered
	# silt fades onto the actual grass around each impression.
	var q:=Basis(Vector3.UP,orientation)
	var sides:=22 if deep>.006 else 8
	var seed:=o.x*174.91+o.z*263.28
	var path:=PackedVector3Array()
	for i in sides:
		var a:=float(i)/sides*TAU
		var jitter:=.087*cos(3.*a+seed)+.047*sin(7.*a+.629*seed)+.038*sin(9.*a)
		var x:=sin(a)*size.x*(1.+jitter)*(.933+.153*cos(a))
		var z:=cos(a)*size.y*(.984+.749*jitter)
		path.append(q*Vector3(x,.0,z))
	for i in sides:
		var va:=path[i]
		var vb:=path[(i+1)%sides]
		var light:=.079+.674*smoothstep(-.69,.936,va.normalized().dot(Vector3(.872,.0,.451)))
		var rise:=Vector3.UP*deep
		var colour:=centre.lerp(edge,light)
		var tint:=Color(colour,.663)
		var feather:=Color(edge,.0)
		var r:float=1.46+.247*sin(i*2.381+seed)
		g.section(o+va*.739,o+vb*.739,o+vb+rise,o+va+rise,centre,tint)
		g.section(o,o+va*.741,o+vb*.741,o,centre,centre.lightened(.033))
		g.section(o+va+rise,o+vb+rise,o+vb*r,o+va*r,tint,feather)

func hoof(g,p:Vector3,scale:float,angle:float) -> void:
	for s in [-1.,1.]:
		var off:=Basis(Vector3.UP,angle)*Vector3(s*.027*scale,.0,.0)
		patch(g,p+off,Vector2(.022,.056)*scale,angle-.131*s,MARK,RIM,.012*scale)

func paw(g,p:Vector3) -> void:
	patch(g,p+Vector3.BACK*.039,Vector2(.063,.046),.0,MARK,RIM,.011)
	for j in 4:
		var x:float=.044*(j-1.5)
		var toe:=p+Vector3(x,.0,-.043+pow(x*2.493,2.))
		patch(g,toe,Vector2(.019,.031),-x*3.,MARK,RIM,.009)

func sandal(g,p:Vector3) -> void:
	patch(g,p+Vector3.BACK*.081,Vector2(.048,.05),.0,MARK,RIM,.009)
	patch(g,p+Vector3(.012,.0,.019),Vector2(.027,.036),.0,MARK,RIM,.009)
	patch(g,p+Vector3.FORWARD*.041,Vector2(.064,.047),.0,MARK,RIM,.009)
	for i in 5:
		var toe:=p+Vector3((i-2)*.022,.0,-.108+.009*i)
		patch(g,toe,Vector2(.012,.018),.0,MARK,RIM,.007)

func comparison(j:int) -> Node3D:
	bank(j)
	var g:=FORM.new()
	for lane in 2:
		var side:float=-1. if lane==0 else 1.
		var kind:String=KIND[j][lane]
		for k in 3:
			var pos:=Vector3(side*.536+.084*sin(1.79*(j+k)),.029,.361-.403*k+.053*sin(j*6.617+lane*2.+k))
			var at:=pos+Vector3.UP*.011+Vector3.RIGHT*(.075 if k%2 else -.075)
			match kind:
				"paw":paw(g,at)
				"sandal":sandal(g,at)
				_:
					hoof(g,at,1.28,.091*side)
					if kind=="pair":hoof(g,at-Vector3.RIGHT*side*.203+Vector3.BACK*.053,.792,.21)
			for h in 11:
				var angle:=h*2.399+k*1.562+j*.413
				var stone:=at+Vector3(cos(angle)*(.091+.075*cos(.981*h)),.001,sin(angle)*.141)
				var scale:=.0031+.003*absf(cos(angle*6.472))
				patch(g,stone,Vector2(scale,1.39*scale),angle,MUD,RIM,.003)
	var piece:=g.finish(site,SPOTS[j])
	piece.material_override=muddy(true)
	piece.name="WetEarth"+str(j)
	return piece

func trail(j:int) -> Node3D:
	var g:=FORM.new()
	var p:Vector3=SPOTS[j]
	var q:Vector3=SPOTS[j+1]
	var x:Vector3=(q-p).normalized()
	var z:Vector3=Vector3.UP.cross(x).normalized()
	for i in range(3,19):
		var t:=float(i)/21.
		var step:Vector3=p.lerp(q,t)+z*(sin(2.42*t)*.77+.079*sin(1.479*i))
		var facing:=atan2(x.x,x.z)
		patch(g,step+Vector3.UP*.026,Vector2(.086,.122),facing,Color(MUD,.27),Color(MUD,.08),.003)
		hoof(g,step+Vector3.UP*.034,1.279,facing)
		if i%2:hoof(g,step+z*.234+Vector3.UP*.037,.799,facing)
	var marks:=g.finish(site)
	marks.material_override=muddy(true)
	return marks

func setup(a) -> void:
	w=a.w
	base=a.base
	site=w.props.bundle(w.district.root,base)
	for i in 3:
		spots.append(comparison(i))
		if i<2:
			trails.append(trail(i))
			trails[i].hide()
	w.hero.position=base+Vector3.BACK*.768
	for id in ["lakshmana","sita"]:
		var who=w.view.actors[id]
		who.position=base+Vector3(-1.716 if id=="lakshmana" else 1.641,.0,1.18)
		who.rotation.y=PI
		calm(who,.0,.0)
	calm(w.hero,.0,.0)
	select(a,selected)
	render(a,.0,true)

func goal() -> Vector3:return base+SPOTS[index]
func focused(j:int) -> Vector3:
	var side:=float(j*2-1)
	var half:=.101*side if KIND[index][j]=="pair" else .0
	var x:=side*.536+.084*sin(1.79*(index+1))+.075-half
	var z:=-.042+.053*sin(index*6.617+j*2.+1)
	return goal()+Vector3(x,.067,z)
func toward() -> Vector2:
	var step:Vector3=goal()-w.hero.position
	return Vector2(step.x,step.z)

func select(a,j:int) -> void:
	if j==selected and choices>0:return
	selected=j
	choices+=1
	a.show_for=.0
	w.foley.play("leaves",-22.)

func point(a,p:Vector2) -> void:
	if state=="compare":select(a,0 if p.x<w.size.x*.5 else 1)

func prompt() -> String:
	if state=="compare":return "Follow"
	if state=="lead":return "Find tracks"
	return "Look closer"

func open() -> bool:return state=="compare" and KIND[index][selected]=="pair"

func help(touch:bool) -> String:
	if state=="compare":return "Tap to compare. Follow the pair." if touch else "%s to compare. Follow the pair of deer."%w.steer_keys()
	if state=="lead":return "Follow their trail. Look down for the next tracks."
	return "Two animals passed this way."

func sample(data:Dictionary) -> void:
	var seek:=toward()
	data.tracks={"state":state,"index":index,"pick":selected,"seek":[seek.x,seek.y],"pair":open(),"misses":wrong,"release":first}

func act(a) -> void:
	if state=="lead":
		a.note("Look for hoof prints in the wet ground.",.64)
		return
	if state!="compare":return
	if not open():
		wrong+=1
		a.note("Look for two different sizes of split hoof.",1.26)
		return
	w.director.audio.effect("promise-arrival",-16.,1.071)
	a.show_for=.0
	a.count+=1
	reading=.0
	state="lift"
	if index<2:trails[index].show()

func calm(who,dt:float,amount:float) -> void:
	who.acting(who.rest_clip,dt,w.clock,w.clock,{},.0,"tender",goal(),true)
	if amount>.0:w.props.family.body(who).lower(amount,.421,false,false)

func tick(a,dt:float) -> void:
	w.props.family.restore()
	if state=="compare":
		var x:float=a.input.x
		if absf(x)<.14:first=false
		if not first and absf(x)>.32:select(a,0 if x<.0 else 1)
		reading+=dt
		calm(w.hero,dt,smoothstep(.0,.497,reading))
	elif state=="lift":
		reading+=dt
		calm(w.hero,dt,1.-smoothstep(.0,.52,reading))
		if reading>.544:
			if index==2:
				a.finish()
				return
			index+=1
			state="lead"
			walking=.0
	elif state=="lead":
		var wish:=Vector3(a.input.x,.0,a.input.y)*3.181
		var floor_box:=Rect2(base.x-19.2,base.z-4.2,21.9,12.7)
		w.hero.walk(wish,dt,floor_box,w.clock)
		w.acting.update(dt)
		walking+=dt
		if toward().length()<1.528:
			w.hero.stop()
			first=true
			reading=.0
			state="compare"
			select(a,0 if index==1 else 1)
			w.foley.play("leaves",-15.)
	render(a,dt,first and state=="compare")

func render(a,dt:float,instant:=false) -> void:
	var heel:Vector3=w.hero.position
	if state in ["compare","lift"]:
		a.focus=focused(selected)
		var centre:=goal()+Vector3.UP*.017
		var eye:=centre+Vector3(.0,1.691,.948)
		w.view.frame(eye,centre,46.,dt,instant)
		return
	var seek:=toward().limit_length(1.)
	var n:=Vector3(seek.x,.0,seek.y)
	a.focus=goal()+Vector3.UP*.109
	var anchor:=heel+Vector3.UP*.578+n*.827
	w.view.frame(heel+Vector3(.321,3.82,4.607),anchor,51.,dt,instant)

func overlay(g,a) -> void:
	if state=="compare":
		for j in 2:
			var point:Vector2=g.projected(focused(j))
			var tint:Color=g.GOLD if j==selected else g.CREAM
			var radius:float=g.size.y*(.117 if KIND[index][j]=="pair" else .091)
			g.draw_arc(point,radius if j==selected else radius*.946,.0,TAU,41,g.INK,4.84,true)
			g.draw_arc(point,radius if j==selected else radius*.946,.0,TAU,41,tint,2.091,true)
		var centre:=Vector2(g.size.x*.481,g.size.y-76.)
		g.strip(Rect2(centre-Vector2(266.,33.),Vector2(532.,66.)))
		g.text_ink(DESCRIBE[KIND[index][selected]],centre+Vector2.DOWN*6.,17,g.CREAM,518.,true)
	elif state=="lead":
		var seek:=toward()
		var limit:=Rect2(81.,172.,g.size.x-189.,g.size.y-291.)
		var at:Vector2=g.projected(a.focus)
		var where:=at.clamp(limit.position,limit.end)
		if not limit.has_point(at):g.arrow(seek,32.,where,g.GOLD)
		else:g.diamond(where,13.,g.GOLD,false)
		if w.touch:g.piloting()

func clear(world) -> void:
	world.props.family.restore()
	site.queue_free()
