extends "res://mithila/space/borrowed/hunt_field.gd"
# A repeated call, an undisturbed reflection, then a trail too regular
# to have been left by a turning animal. All audible cues have a visible tell.
const POOL=preload("res://mithila/space/borrowed/hunt_pool.gdshader")
var real:=1
var echo:=0
var cycle_id:=-1
var beat_cue:=.0
var hoof_time:=-1.
var call_time:=-1.
var pool_time:=-1.
var surface:Array[ShaderMaterial]=[]
var tracks:=TRACKS.new()
var maricha
var clue:=""
var brief:=""
var taken:=[]
var bounds:=Rect2()
var onward:=Vector3.ZERO
var distance:=.0

func setup() -> void:
	bounds=Rect2(base.x-5.44,base.z-7.35,10.88,8.02)
	match mode:
		"hunt_listen":
			change("listen",true)
			real=0 if w.chosen.get("iv_stag_disturbed",false) else 1
			echo=1-real
			brief="Follow the hoofbeats. The high call is an echo."
			clue="The lower sound. A hoof has broken the soil."
			for i in 2:
				choices.append(base+Vector3((2.*i-1.)*2.56,.0,-5.39))
				bank(choices[i],Vector2(2.98,3.83))
				if i==real:impressions(choices[i],i,true)
		"hunt_ripple":
			change("ripple",true)
			real=2 if w.chosen.get("iv_ford","log" if int(w.chosen.get("iv_reeds",1))==0 else "reeds")=="log" else 0
			echo=1
			brief="Watch for ripples. Which pool did he cross?"
			if w.chosen.get("iv_quiet",false):say("Rama","He crossed while I was still in the shade. Look how the water moves.",3.11)
			clue="The rings are spreading from his hooves."
			for i in 3:
				choices.append(base+Vector3((i-1.)*3.244,.0,-4.76-.56*(i%2)))
				pool(i)
		"hunt_prints":
			change("prints",true)
			real=1 if int(w.chosen.get("iv_pool",0))==0 else 2
			brief="Look for a skid where he turned. Choose a trail."
			clue="He planted both hind feet here and doubled back."
			bank(base+Vector3.FORWARD*2.68,Vector2(5.58,4.27))
			for i in 3:
				choices.append(base+Vector3((i-1.)*.972,.0,-2.71))
				impressions(choices[i],i,false)
	selected=1 if mode=="hunt_ripple" else 0
	held=false
	for i in choices.size():taken.append(false)
	onward=base+Vector3(-3.46 if real==0 else 3.76,.0,-11.49)
	maricha=stag(choices[real]+Vector3.FORWARD*1.1,PI)
	if state=="ripple" and w.chosen.get("iv_quiet",false):
		maricha.deer.position=choices[real]
	else:maricha.deer.hide()

func bank(at:Vector3,size:Vector2) -> void:
	var mud:=MeshInstance3D.new()
	var ground:=PlaneMesh.new()
	ground.size=size
	mud.mesh=ground
	mud.material_override=tracks.muddy(false)
	mud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(mud)
	mud.position=at+Vector3.UP*.014

func impressions(at:Vector3,index:int,long_stride:bool) -> void:
	var marks:=FORM.new()
	var sign_x:=float(index-1)
	var stride:=1.56 if long_stride else 1.
	for j in 4:
		var x:float=.073 if j%2 else -.073
		var z:float=.619-.404*j
		var yaw:=sign_x*.109
		if real==index and not long_stride:
			if j==2:
				z=-.034
				x=-.072
			if j==3:
				z=-.413
				x=.249
				yaw=-.838
			if j==1 or j==2:
				for n in 5:
					var drag:=at+Vector3(x+.018*n,.029,z+.053*n)
					tracks.patch(marks,drag,Vector2(.093,.141),.213,tracks.MARK,tracks.RIM,.008)
		var p:=at+Vector3(x*stride,.043,z*stride)
		tracks.hoof(marks,p,1.53*stride,yaw)
	var signs:=marks.finish(stage)
	signs.material_override=tracks.muddy(true)

func pool(i:int) -> void:
	var scenery=w.district.scenery
	var angle:float=[-.227,.0,PI+.168][i]
	scenery.prop(stage,"HollowRim",choices[i],angle)
	scenery.prop(stage,"HollowLeaves",choices[i],angle).material_override=w.props.leaves_in_view()
	var pond:MeshInstance3D=scenery.prop(stage,"HollowWater",choices[i],angle)
	var dye:=ShaderMaterial.new()
	dye.shader=POOL
	dye.set_shader_parameter("water",preload("res://mithila/space/art/kosala-water-normal.webp"))
	dye.set_shader_parameter("touched",i==real)
	dye.set_shader_parameter("image",i==echo)
	pond.material_override=dye
	surface.append(dye)

func intent() -> bool:return state in ["listen","ripple"]

func prompt() -> String:
	if state=="prints":return "Follow"
	if intent():return "Read sign" if distance<1.93 else "Move closer"
	return ""

func advice() -> String:
	if state=="bound":return ""
	return brief

func point(p:Vector2) -> void:
	if state=="bound":return
	selected=nearest(p)
	if state=="prints":act()
	elif w.hero.position.distance_to(choices[selected])<1.93:act()
	else:moving_to=choices[selected]

func act() -> void:
	if state=="bound":return
	if intent() and w.hero.position.distance_to(choices[selected])>=1.93:
		moving_to=choices[selected]
		return
	if selected!=real:
		mistakes+=1
		taken[selected]=true
		var words:="The call repeats, but the soil is smooth."
		if state=="ripple":
			words="Gold in the water. No ripples." if selected==echo else "The surface is still."
		elif state=="prints":words="Four equal steps. There’s no sign of a turn."
		say("Rama",words,2.07)
		w.foley.play("leaves",-21.)
		return
	match state:
		"listen":w.chosen.iv_reeds=real
		"ripple":w.chosen.iv_pool=real
		"prints":w.chosen.iv_turned=true
	change("bound",state=="prints")
	say("Rama",clue,2.09)
	w.hero.stop()
	maricha.deer.position=choices[real]+Vector3.FORWARD*1.1
	maricha.deer.show()
	w.foley.play("leaves",-14.)

func audible(dt:float) -> void:
	hoof_time-=dt
	call_time-=dt
	pool_time-=dt
	var sequence:=int(time/2.64)
	if sequence!=cycle_id:
		beat_cue=.0
		cycle_id=sequence
	var beat:=fposmod(time,2.64)
	if state=="listen":
		if beat_cue==.0:
			beat_cue=1.
			w.director.audio.effect("promise-chirp1",-15.,.93)
			call_time=.82
		if beat_cue==1. and beat>.862:
			beat_cue=2.
			w.director.audio.effect("promise-chirp1",-15.,.93)
			call_time=.82
		if beat_cue==2. and beat>1.575 or beat_cue==3. and beat>2.04:
			beat_cue+=1.
			w.foley.play("hoof-earth",-10.)
			hoof_time=.562
	elif state=="ripple":
		if beat_cue==.0:
			beat_cue=1.
			pool_time=1.831
			w.foley.play("wade",-16.)
		for water in surface:
			water.set_shader_parameter("clock",time)
			water.set_shader_parameter("phase",beat)

func update(dt:float,axis:Vector2) -> void:
	var at:Vector3=w.hero.position
	if state=="bound":
		var focus:Vector3=maricha.centre()
		var speed:float=maricha.advance(onward,4.67,dt)
		maricha.pose(dt,speed,.0,.82,at)
		listen(w.hero,dt,focus)
		lens(at+Vector3(.77,2.122,2.614),focus.lerp(at+Vector3.UP*1.19,.277),46.,dt)
		if time>2.09:w.tasks.complete()
		return
	if state=="prints":
		cycle(axis,3,dt)
		listen(w.hero,dt,choices[selected])
		var centre:=base+Vector3(.0,.026,-2.71)
		lens(centre+Vector3(.0,2.521,.952),centre,47.6,dt)
		return
	audible(dt)
	if state=="ripple" and maricha.deer.visible:
		var stride:float=maricha.advance(onward,4.918,dt)
		maricha.pose(dt,stride,.0,.82,at)
		if time>1.018:maricha.deer.hide()
	walk(axis,dt,3.54,bounds)
	at=w.hero.position
	distance=INF
	for i in choices.size():
		var d:=at.distance_to(choices[i])
		if d<distance:
			distance=d
			selected=i
	var view_x:float=clampf(at.x-base.x,-2.4,2.4)
	var forward:float=clampf(base.z-at.z,.0,5.42)
	var eye:=base+Vector3(view_x*.64,4.93,2.68-.398*forward)
	var toward:=base+Vector3(view_x*.42,.192,-3.52-.347*forward)
	lens(eye,toward,55.8,dt)

func pulse(g,mark:Vector3,u:float,gold:bool) -> void:
	var p:Vector2=g.projected(mark)
	var radius:float=g.size.y*(.021+.049*(1.-u))
	var c:Color=g.GOLD if gold else g.CREAM
	g.draw_arc(p,radius,.0,TAU,40,Color(g.INK,u),5.28,true)
	g.draw_arc(p,radius,.0,TAU,40,Color(c,u),2.62,true)

func overlay(g) -> void:
	if state=="bound":return
	if state=="prints":
		for i in choices.size():
			var p:Vector2=g.projected(choices[i])
			var r:=Rect2(p-Vector2(g.size.y*.09,g.size.y*.151),Vector2(g.size.y*.18,g.size.y*.302))
			if selected==i:
				g.draw_rect(r,g.INK,false,5.3)
				g.draw_rect(r,g.GOLD,false,2.45)
			elif taken[i]:g.draw_line(r.position,r.end,Color(g.CREAM,.64),2.2)
		return
	for i in choices.size():
		var p:Vector2=g.projected(choices[i]+Vector3.FORWARD*1.3)
		g.diamond(p,13. if selected==i else 8.,g.GOLD if selected==i else g.CREAM,not taken[i])
		if taken[i]:g.draw_line(p-Vector2.ONE*12.,p+Vector2.ONE*12.,g.CREAM,2.8)
	if state=="listen":
		if call_time>.0:pulse(g,choices[echo]+Vector3.UP*1.06,call_time/.82,false)
		if hoof_time>.0:pulse(g,choices[real],hoof_time/.562,true)

func report(data:Dictionary) -> void:
	data.correct=real
	data.distance=distance
	var q:Vector3=choices[real]-w.hero.position
	data.seek=[q.x,q.z]
