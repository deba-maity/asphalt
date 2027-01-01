extends "res://mithila/space/borrowed/sequence.gd"

# The same five-lane measures as the main work face. Workers, cargo and
# implements are children of the ocean stage, in metres above its surface.
const DECK=preload("res://mithila/space/borrowed/setu.gd")
const G=preload("res://mithila/space/dandaka/carving.gd")
const TIES=preload("res://mithila/space/kosala/grip.gd")
const HIGH:=DECK.HIGH
const TAN:=DECK.HEART
const CORD:=DECK.CORD
const BRICK:=DECK.RED
const GREEN:=DECK.AQUA
const AXES:=[-1.,1.]
var deck:=DECK.new()
var hands:=TIES.new()
var state:=""
var clock:=.0
var speech:=.0
var effort:=.0
var lock_time:=.0
var active:=false
var position:=Vector3.ZERO
var focus:=Vector3.ZERO
var aim:=Vector3.ZERO
var arrival:=false
var destination:=Vector3.INF
var safe:=Vector3.ZERO
var step_sound:=.0
var held:=.0
var guide:=false
var reset_count:=0
var way:=0
var turn:=.0
var choice:=0
var height:=DECK.HEIGHT
var work_day:=1
var roster:=[]
var lead
var direction:=Vector3.FORWARD
var foley:=.0
var elapsed_in_work:=.0

func build(plan:Array,day:int,rough:=false) -> void:
	work_day=day
	deck.build(w,plan,day,rough,true)

func site(x:int,row:int) -> Vector3:return deck.at(Vector2i(x,row))

func add(id:String,where:Vector3,yaw:=PI):
	var agent=deck.cast_member(id,where,yaw)
	roster.append(agent)
	if not lead:lead=agent
	return agent

func stick(a:Vector3,b:Vector3,r:float,tone:Color=CORD) -> MeshInstance3D:
	var g:=G.new()
	g.rod(Vector3.DOWN,Vector3.UP,1.,1.,tone,6)
	var item:=g.finish(deck.root)
	connect_points(item,a,b,r)
	return item

func connect_points(item:Node3D,a:Vector3,b:Vector3,r:float) -> void:
	var v:=b-a
	item.position=(a+b)*.5
	if v.length_squared()>.0001:item.quaternion=Quaternion(Vector3.UP,v.normalized())
	item.scale=Vector3(r,maxf(.01,v.length()*.5),r)

func band(g,p:Vector3,hue:Color,radius:=.47) -> void:
	for j in 19:
		var a:=j*TAU/19.
		var b:=(j+1)*TAU/19.
		g.rod(p+Vector3(sin(a),.0,cos(a))*radius,p+Vector3(sin(b),.0,cos(b))*radius,.032,.031,hue,4)

func stamp(p:Vector3,hue:Color,radius:=.47) -> Node3D:
	var g:=G.new()
	band(g,Vector3.ZERO,hue,radius)
	return g.finish(deck.root,p+Vector3.UP*.064)

func heading(axis:Vector2) -> Vector3:return Vector3(axis.x,.0,axis.y).limit_length(1.)

func body(agent,p:Vector3,dt:float,look:Vector3,stretch:=.0,action:="idle") -> void:
	var previous:Vector3=agent.position
	agent.position=p
	var delta:=p-previous
	var movement:=delta.slide(Vector3.UP)
	var rate:=movement.length()/maxf(.0001,dt)
	var walking:=dt>.0001 and rate>.092 and rate<22.
	agent.face_direction(movement if walking else look-p,dt,8.931)
	agent.play(elapsed,dt,"run" if walking else action,HIGH+look,clampf(rate/4.541,.21,1.) if walking else stretch if stretch>.0 else 1.)

func look(dt:float,centre:Vector3,offset:=Vector3(.0,6.37,6.811),fov:=51.,towards:=Vector3(.0,.826,-1.24)) -> void:
	if cut:deck.first=true
	deck.frame(dt,centre+offset,centre+towards,fov)

func start(next:String,cut_here:=false) -> void:
	state=next
	clock=.0
	active=false
	guide=false
	held=.0
	effort=.0
	cut=cut_here
	arrival=false
	destination=Vector3.INF
	if next=="done":
		finish()
	else:enter(next)

func enter(_which:String) -> void:pass

func explain(who:String,line:String,span:=3.7) -> void:
	actor=who
	words=line
	speech=span

func pose(dt:float,axis:Vector2) -> void:
	clock+=dt
	speech-=dt
	held-=dt
	lock_time-=dt
	step_sound-=dt
	foley-=dt
	hands.restore()
	if speech<=.0:words=""
	deck.tick(dt)
	if active:elapsed_in_work+=dt
	if axis.length()>.13:
		guide=false
		destination=Vector3.INF
	update(dt,axis)

func update(_dt:float,_axis:Vector2) -> void:pass

func meter(g,amount:float,ready:=false,label:="") -> void:
	var box:=Rect2(38.,149.,267.,11.)
	g.draw_rect(box.grow(3.),g.INK)
	g.draw_rect(Rect2(box.position,Vector2(box.size.x*clampf(amount,.0,1.),box.size.y)),g.MINT if ready else g.GOLD)
	if not label.is_empty():g.text_ink(label,Vector2(176.,193.),20,g.CREAM,301.,true,true)

func sound(step:="stone-step",level:=-22.) -> void:
	if step_sound<=.0:
		w.director.audio.effect(step,level,1.027)
		step_sound=.357

func draw(g) -> void:
	if words!="":g.speech(actor,words)
	overlay(g)

func overlay(_g) -> void:pass
func in_play() -> bool:return active

func sample(data:Dictionary) -> void:
	data.state=state
	data.day=work_day
	data.steps=way
	data.arrived=arrival
	data.working=active
	data.reset=reset_count
	data.look=[aim.x-position.x,aim.z-position.z]
	data.observation=observe()

func observe() -> Dictionary:return {}

func end() -> void:
	hands.restore()
	deck.end_stage()
