extends RefCounted
# Lakshmana picks the ridge and two level forks before the pair carry
# them home. Keep the chosen pieces on their shoulders across a reload.
const FORM=preload("res://mithila/space/dandaka/carving.gd")
const DRY:=Color("a06940")
const SAP:=Color("d89444")
const CUT:=Color("e4bb77")
const RIDGE:=4
const HEIGHTS:=[2.37,1.79,2.611,2.37,3.344]
const FORKS:=[true,true,false,true,false]
const KIN:=["rama","lakshmana"]
const LEDGER:=2.37
var w
var groups:Array[Node3D]=[]
var racks:Array[Node3D]=[]
var anchors:Array[Vector3]=[]
var pile:Node3D
var texture:ShaderMaterial
var visible:=false
var chosen:=[false,false,false,false,false]
var first:=-1
var cursor:=2
var count:=0
var wait:=.0
var pose:=.0
var pin:=.0
var complete:=.0
var height:=.0
var error:=.0
var base:=Vector3.ZERO

func paint(world) -> void:
	w=world
	texture=ShaderMaterial.new()
	texture.shader=preload("res://mithila/space/dandaka/emboss.gdshader")
	texture.set_shader_parameter("patina",preload("res://mithila/space/art/mango-bark.webp"))
	texture.set_shader_parameter("dusk",w.view.pigments.sunset)

func cut(g,centre:Vector3,normal:Vector3,radius:float) -> void:
	var p:=centre
	var r:=radius
	var grain:=[.876,.824,.633,.599,.224,.189,.0]
	for j in grain.size():
		var u:=p+normal*.00057
		var ring:float=radius*grain[j]
		g.rod(p,u,r,ring,Color("79401b") if j==0 else Color("b8854a") if j%2 else CUT,18)
		p=u
		r=ring

# Shared horizontal rings follow the crooked shaft. Each joint closes on
# the next ring and both cut faces use the same eighteen points.
func shaft(g,base_point:Vector3,tip:Vector3,j:int) -> void:
	var bottom:=.0949 if j==0 else .095-.004*j
	var upper:=.071 if j==6 else .095-.004*(j+1)
	var ink:=DRY.lightened(.013*j)
	for k in 18:
		var a:=TAU*k/18.
		var b:=TAU*((k+1)%18)/18.
		var p:=Vector3(sin(a),.0,-cos(a))
		var q:=Vector3(sin(b),.0,-cos(b))
		g.section(base_point+p*bottom,base_point+q*bottom,tip+q*upper,tip+p*upper,ink.darkened(.1),ink)

func pole(parent:Node3D,index:int) -> Node3D:
	var timber:=FORM.new()
	var fork:bool=FORKS[index]
	var length:float=HEIGHTS[index]
	var root:=Vector3.ZERO
	cut(timber,root,Vector3.DOWN,.0949)
	for j in 7:
		var top:=Vector3(sin(j*2.841+index)*.022,(j+1)*length/7.,sin(j*1.922+index)*.017)
		shaft(timber,root,top,j)
		var twig:=Vector3(-1. if j%2 else 1.,.37,sin(j*3.881))*.136
		var tip:=top.lerp(root,.39)
		if (j+index)%3==1:
			timber.rod(tip,tip+twig,.039,.028,SAP,8)
			cut(timber,tip+twig,twig.normalized(),.028)
		root=top
	if fork:
		for side in [-1.,1.]:
			var point:=root+Vector3(side*.167,.16,.0)
			timber.rod(root-Vector3.UP*.048,point,.081,.051,DRY,12)
			var u:=Vector3(side*.219,.333,.0)
			timber.rod(point,root+u,.053,.041,SAP,11)
			cut(timber,root+u,(root+u-point).normalized(),.041)
	else:cut(timber,root,Vector3.UP,.071)
	var tie:=Vector3.UP*.571
	for j in 5:
		var start:=tie+Vector3.UP*j*.028
		timber.rod(start,start+Vector3.UP*.022,.111,.109,Color("d5a456") if j%2 else Color("b68839"),9)
	var piece:=timber.finish(parent)
	piece.material_override=texture
	return piece

func carry(world) -> void:
	paint(world)
	for j in 2:
		var holder:Node3D=w.props.bundle(w.district.root,Vector3.ZERO)
		groups.append(holder)
		var first_log:=0 if j==1 else RIDGE
		var piece:=pole(holder,first_log)
		piece.rotation.x=PI*.5
		piece.position.z=-HEIGHTS[first_log]*(.463 if j==1 else .329)
		if j>0:
			piece.position.x=-.093
			var second:=pole(holder,3)
			second.position=Vector3(.093,.0,-HEIGHTS[3]*.447)
			second.rotation.x=1.558
		holder.hide()

func lower() -> void:
	if not visible:return
	visible=false
	for item in groups:item.hide()
	for id in KIN:
		if w.view.actors[id].has_meta("carrying_timber"):w.view.actors[id].remove_meta("carrying_timber")
	w.props.hands.restore()

func update() -> void:
	if w.phase not in ["roam","load"] or w.target.task!="build":
		lower()
		return
	visible=true
	for bow in w.props.armoury.carried:bow.hide()
	for j in 2:
		var who=w.view.actors[KIN[j]]
		who.set_meta("carrying_timber",true)
		var left:=j==0
		var shoulder:int=who.rig.find_bone("upperarm_l" if left else "upperarm_r")
		var joint:Vector3=who.rig.to_global(who.rig.get_bone_global_pose(shoulder).origin)
		var out:Vector3=who.global_basis.x.normalized()*(1. if left else -1.)
		var along:Vector3=who.global_basis.z.normalized()
		var centre:=joint+Vector3.UP*.124+out*(.077 if left else .13)
		var up:=Vector3.UP
		var other=w.view.actors[KIN[1-j]]
		var gap_side:Vector3=(who.position-other.position).slide(up)
		var turn:=1.-smoothstep(2.1,3.981,gap_side.length())
		if turn>.0 and not gap_side.is_zero_approx():
			var rail:=gap_side.cross(up).normalized()
			if rail.dot(along)<.0:rail=-rail
			along=along.slerp(rail,turn)
			centre+=gap_side.normalized()*.067*turn
		along=(along-up*(.084+.035*sin(w.clock*4.71+j))).normalized()
		groups[j].global_transform=Transform3D(Basis.looking_at(along,up,true),centre)
		groups[j].visible=who.visible
		var gap:float=w.props.hands.touch(who,left,centre+along*.316,out,along,1.,.783)
		error=maxf(error,gap)

func setup(a) -> void:
	paint(a.w)
	base=a.base
	pile=w.props.bundle(w.district.root,base)
	preload("res://mithila/space/dandaka/timbercamp.gd").guides(w.district.scenery,pile)
	for j in HEIGHTS.size():
		var root:=pole(pile,j)
		root.position=Vector3((j-2)*1.067,.031,-1.521)
		racks.append(root)
		anchors.append(root.position)
	var rack:MeshInstance3D=w.props.part("cut_pole",pile,Vector3(.0,.672,-1.718),PI*.5,false)
	rack.scale.z=1.919
	for side in [-1.,1.]:
		var brace:MeshInstance3D=w.props.part("trestle",pile,Vector3(-2.043*side,.0,-1.762),PI*.5,false)
		brace.scale=Vector3.ONE*.811
	for id in KIN+["sita"]:w.view.actors[id].stop()
	w.hero.position=base+Vector3(-2.965,.0,.161)
	w.view.actors.rama.position=base+Vector3(3.091,.0,-.16)
	w.view.actors.sita.position=base+Vector3(-3.84,.0,-2.31)
	render(a,.0,true)

func move(step:int) -> void:
	if step==0:return
	cursor=posmod(cursor+step,HEIGHTS.size())
	w.director.audio.effect("leaf-step",-21.,1.17)
	pin=.0

func target(j:int) -> Vector3:return base+anchors[j]+Vector3.UP*(HEIGHTS[j]+(.323 if FORKS[j] else .0))

func open() -> bool:
	if chosen[cursor]:return false
	if count==0:return cursor==RIDGE
	if count==1:return FORKS[cursor]
	if count==2:return FORKS[cursor] and first>=0 and is_equal_approx(HEIGHTS[cursor],HEIGHTS[first])
	return false

func prompt() -> String:
	if count==3:return "Carry"
	if count==0:return "Set aside"
	if chosen[cursor]:return "Put back"
	return "Take post"

func help(touch:bool) -> String:
	if count==3:return "A level pair and a ridge. Bring them to the cottage."
	if chosen[cursor]:return "Choose another piece or put this one back."
	if count==0:return "Tap the longest straight pole for the ridge." if touch else "%s to compare. Save the longest straight pole."%w.steer_keys()
	if count==1:return "Select a post with a fork to hold the lintel."
	return "Find a second fork that holds the beam level."

func sample(data:Dictionary) -> void:
	var pins:=[]
	for i in anchors.size():
		var point:Vector2=w.view.camera.unproject_position(target(i))/Vector2(w.view.viewport.size)
		pins.append([point.x,point.y])
	data.posts={"chosen":chosen,"slot":cursor,"aim":open(),"first":first,"total":count,"level":height,
		"points":pins}

func point(a,p:Vector2) -> void:
	var best:=INF
	for i in racks.size():
		var top:Vector2=w.view.camera.unproject_position(target(i))/Vector2(w.view.viewport.size)*w.size
		var foot:Vector2=w.view.camera.unproject_position(base+anchors[i])/Vector2(w.view.viewport.size)*w.size
		var distance:=p.distance_to(Geometry2D.get_closest_point_to_segment(p,top,foot))
		if distance<best:
			best=distance
			cursor=i
	pin=.0

func act(a) -> void:
	if complete>.0 or a.cooldown>.0:return
	a.cooldown=.166
	a.show_for=.0
	if chosen[cursor]:
		if cursor==RIDGE:
			chosen.fill(false)
			first=-1
			count=0
		else:
			first=-1
			count=1
			chosen[cursor]=false
		a.count=count
		w.foley.play("timber",-17.)
		move(1)
		return
	if not open():
		if count==0:a.note("The ridge needs the longest pole without a fork.",1.26)
		elif not FORKS[cursor]:a.note("A straight post won’t hold the beam.",1.06)
		else:
			a.note("Uneven. Keep the taller fork and try the other side.",1.16)
			if HEIGHTS[cursor]>HEIGHTS[first]:
				chosen[first]=false
				chosen[cursor]=true
				first=cursor
			pin=.0
		return
	chosen[cursor]=true
	if count==1:first=cursor
	count+=1
	a.count=count
	w.foley.play("timber",-12.)
	if count==3:complete=.001
	else:move(1)

func tick(a,dt:float) -> void:
	if complete>.0:
		complete+=dt
		if complete>.817:
			a.finish()
			return
	else:
		wait-=dt
		if absf(a.input.x)<.186:wait=.0
		elif absf(a.input.x)>.42 and wait<=.0:
			move(1 if a.input.x>.0 else -1)
			wait=.247
			a.show_for=.0
	render(a,dt)

func render(a,dt:float,instant:=false) -> void:
	pose+=dt
	pin+=dt
	for i in racks.size():
		var selected:bool=i==cursor and count<3
		var lift:float=.414 if chosen[i] else .17 if selected else .0
		racks[i].position.z=move_toward(racks[i].position.z,anchors[i].z+lift,dt*1.71)
		racks[i].rotation.x=-.037 if chosen[i] else .051+.035*(i%3)
	a.focus=target(cursor)
	height=HEIGHTS[cursor]-(HEIGHTS[first] if first>=0 else LEDGER)
	for id in KIN+["sita"]:
		var actor=w.view.actors[id]
		var direction:Vector3=a.focus-actor.position
		var yaw:=atan2(direction.x,direction.z)
		actor.rotation.y=yaw if instant else rotate_toward(actor.rotation.y,yaw,dt*2.16)
		var reach:bool=id=="lakshmana" and pin<1.77
		var clip:String="promise/Indicate" if reach else "promise/HearCall"
		actor.acting(clip,dt,pin if reach else pose,w.clock,{},.0,"warm",a.focus,true)
		w.view.sync_shadow(id)
	var eye:=base+Vector3(.187,2.087,5.67)
	w.view.frame(eye,base+Vector3(.0,1.62,-1.46),42.,dt,instant)

func overlay(g,a) -> void:
	var origin:=base+Vector3(.0,.0,-1.233)
	for j in racks.size():
		var position:Vector2=g.projected(target(j)+Vector3.UP*.171)
		if chosen[j]:g.diamond(position,10.,g.MINT,true)
		if j==cursor and count<3:
			g.draw_arc(position,24.,.0,TAU,44,g.INK,6.,true)
			g.draw_arc(position,24.,.0,TAU,44,g.GOLD,2.4,true)
			var bottom:Vector2=g.projected(origin+Vector3.RIGHT*anchors[j].x+Vector3.UP*.04)
			g.diamond(bottom,11.,g.GOLD,true)
	if first>=0:
		var beam:Vector3=origin+Vector3.UP*HEIGHTS[first]
		var p:Vector2=g.projected(beam+Vector3.LEFT*2.54)
		var q:Vector2=g.projected(beam+Vector3.RIGHT*2.54)
		g.draw_dashed_line(p,q,g.MINT,2.17,13.,true,true)
	if not a.w.touch:
		var mid:=Vector2(g.size.x*.5,g.size.y-67.)
		g.strip(Rect2(mid-Vector2(123.,27.),Vector2(246.,51.)))
		g.text_ink("%s    Compare"%w.steer_keys(),mid+Vector2(.0,6.),17,g.CREAM,229.,true)

func clear(_w) -> void:
	pile.queue_free()
